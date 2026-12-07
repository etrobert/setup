def api [method: string, path: string, body?: record] {
    let url = $"($env.SONARR_URL)/api/v3/($path)"
    let headers = {X-Api-Key: $env.SONARR_KEY}
    match $method {
        get => (http get --headers $headers $url)
        post => (http post --headers $headers --content-type application/json $url $body)
        put => (http put --headers $headers --content-type application/json $url $body)
        delete => (http delete --headers $headers $url)
    }
}

# Create the resource, or replace the one that shares its name.
def provider [path: string, body: record, --no-test] {
    let query = if $no_test { "?forceSave=true" } else { "" }
    let existing = api get $path | where name == $body.name
    if ($existing | is-empty) {
        api post $"($path)($query)" $body
    } else {
        (api
            put
            $"($path)/($existing.0.id)($query)"
            ($body | insert id $existing.0.id)
        )
    } | ignore
}

# Create the resource unless one with the same key field exists.
def ensure [path: string, field: string, body: record] {
    let existing = api get $path | where {|row| ($row | get $field) == ($body | get $field) }
    if ($existing | is-empty) {
        api post $path $body | ignore
    }
}

# Poll until the closure returns a value: Sonarr listens before the unit counts as started.
def wait-for [what: string, probe: closure] {
    for _ in 1..120 {
        let value = try { do $probe }
        if $value != null { return $value }
        sleep 1sec
    }
    error make --unspanned {msg: $"timed out waiting for ($what)"}
}

def main [
    url: string
    c411_key: path
    ntfy_url: string
    transmission_port: int
    recyclarr_config: path
] {
    $env.SONARR_URL = $url
    $env.SONARR_KEY = wait-for "sonarr" {
        http get $"($url)/initialize.json" | get apiKey
    }

    # A client Sonarr may not remove from makes it copy, so the torrent keeps seeding.
    provider downloadclient {
        name: torrents
        implementation: Transmission
        configContract: TransmissionSettings
        enable: true
        priority: 1
        removeCompletedDownloads: false
        fields: [
            {name: host, value: 127.0.0.1}
            {name: port, value: $transmission_port}
        ]
    }

    (ensure remotepathmapping host {
        host: 127.0.0.1
        remotePath: /storage/downloads/
        localPath: /mnt/downloads/
    })

    # c411 files series under 5000 and animated series under 5070.
    # A French tracker's MULTi is the French dub plus the original audio: -2 Original, 2 French.
    provider indexer {
        name: c411
        implementation: Torznab
        configContract: TorznabSettings
        enableRss: true
        enableAutomaticSearch: true
        enableInteractiveSearch: true
        priority: 25
        fields: [
            {name: baseUrl, value: "https://c411.org"}
            {name: apiPath, value: /api/torznab}
            {
                name: apiKey
                value: (open --raw $c411_key | str trim)
            }
            {
                name: categories
                value: [5000 5070]
            }
            {
                name: multiLanguages
                value: [-2 2]
            }
        ]
    }

    mkdir /tank/media/tv
    ensure rootfolder path {path: /tank/media/tv}

    ^recyclarr sync --config $recyclarr_config

    # One profile left, so adding a series leaves nothing to choose.
    let profile = api get qualityprofile | where name == "Original audio" | first
    # A profile still in use cannot be deleted.
    (api put series/editor {
        seriesIds: (api get series | get id)
        qualityProfileId: $profile.id
    }) | ignore
    for other in (api get qualityprofile | where id != $profile.id) {
        api delete $"qualityprofile/($other.id)"
    }

    # The tags field: omitted, Sonarr leaves it null and the sender crashes on it.
    # Untested: a tested save sends a message on every run.
    provider --no-test notification {
        name: ntfy
        implementation: Ntfy
        configContract: NtfySettings
        onDownload: true
        onUpgrade: true
        # A stuck import waits for a person and stays unnoticed without it.
        onManualInteractionRequired: true
        fields: [
            {name: serverUrl, value: $ntfy_url}
            {
                name: topics
                value: [home]
            }
            {
                name: tags
                value: []
            }
        ]
    }
}
