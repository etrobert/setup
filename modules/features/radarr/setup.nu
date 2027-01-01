def api [method: string, path: string, body?: record] {
    let url = $"($env.RADARR_URL)/api/v3/($path)"
    let headers = {X-Api-Key: $env.RADARR_KEY}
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
        api post $path $body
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

# Poll until the closure returns a value: Radarr listens before the unit counts as started.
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
    ntfy_password: path
    jellyfin_key: path
    recyclarr_config: path
] {
    $env.RADARR_URL = $url
    $env.RADARR_KEY = wait-for "radarr" {
        http get $"($url)/initialize.json" | get apiKey
    }

    # A client Radarr may not remove from makes it copy, so the torrent keeps seeding.
    provider downloadclient {
        name: torrents
        implementation: Transmission
        configContract: TransmissionSettings
        enable: true
        priority: 1
        removeCompletedDownloads: false
        fields: [
            {name: host, value: torrents}
            {name: port, value: 80}
        ]
    }

    # c411 files films under 2030, animation under 2060, documentaries under 2070.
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
                value: [2030 2060 2070]
            }
            {
                name: multiLanguages
                value: [-2 2]
            }
        ]
    }

    mkdir /storage/data/media/movies
    ensure rootfolder path {path: /storage/data/media/movies}

    ^recyclarr sync --config $recyclarr_config

    # Only the synced profiles left, so adding a movie offers no other.
    let stock = api get qualityprofile | where name !~ "^Original audio"
    for profile in $stock {
        api delete $"qualityprofile/($profile.id)"
    }

    # The tags field: omitted, Radarr leaves it null and the sender crashes on it.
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
            {name: userName, value: soft}
            {
                name: password
                value: (open --raw $ntfy_password)
            }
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

    # Jellyfin sees no file changes on its network mount, so an import has to announce itself.
    # Untested: Jellyfin being down must not fail the setup.
    provider --no-test notification {
        name: jellyfin
        implementation: MediaBrowser
        configContract: MediaBrowserSettings
        onDownload: true
        onUpgrade: true
        fields: [
            {name: host, value: watch.etiennerobert.com}
            {name: port, value: 443}
            {name: useSsl, value: true}
            {
                name: apiKey
                value: (open --raw $jellyfin_key)
            }
        ]
    }
}
