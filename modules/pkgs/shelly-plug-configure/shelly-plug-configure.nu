def rpc [host: string, method: string, params: record] {
    http post --content-type application/json $"http://($host)/rpc" {id: 1, method: $method, params: $params}
    | get result
}

def main [host: string] {
    let settings = open --raw $settings_path | from json
    for component in ($settings | columns) {
        let params = $settings | get $component
        rpc $host $"($component).SetConfig" $params
        let actual = rpc $host $"($component).GetConfig" ($params | reject config)
        if ($actual | merge deep $params.config) != $actual {
            error make {
                msg: $"($component) is ($actual | to json --raw), wanted ($params.config | to json --raw)"
            }
        }
    }
}
