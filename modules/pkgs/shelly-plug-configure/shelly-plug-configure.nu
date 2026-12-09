def rpc [host: string, method: string, params: record] {
    let request = {id: 1, method: $method, params: $params}
    http post --content-type application/json $"http://($host)/rpc" $request | get result
}

def main [host: string] {
    let settings = open $settings_path
    for component in ($settings | columns) {
        let params = $settings | get $component
        rpc $host $"($component).SetConfig" $params
        let actual = rpc $host $"($component).GetConfig" ($params | reject config)
        if ($actual | merge deep $params.config) != $actual {
            let wanted = $params.config | to json --raw
            error make {
                msg: $"($component) is ($actual | to json --raw), wanted ($wanted)"
            }
        }
    }
}
