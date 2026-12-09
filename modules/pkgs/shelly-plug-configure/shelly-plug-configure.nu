def rpc [host: string, method: string, params: record = {}] {
    http post --content-type application/json $"http://($host)/rpc" {id: 1, method: $method, params: $params}
    | get result
}

def expect [setting: string, actual, expected] {
    if $actual != $expected {
        error make {msg: $"($setting) is ($actual), expected ($expected)"}
    }
}

def main [host: string] {

    # Power returns after an outage, so the machine behind it can boot
    rpc $host Switch.SetConfig {
        id: 0
        config: {initial_state: "on"}
    }
    # A bump on the button must not cut power
    rpc $host PLUGS_UI.SetConfig {
        config: {
            controls: {
                "switch:0": {in_mode: "detached"}
            }
        }
    }
    rpc $host Matter.SetConfig {
        config: {enable: false}
    }

    (expect
        initial_state
        (rpc $host Switch.GetConfig {id: 0}).initial_state
        "on"
    )
    (expect
        in_mode
        (rpc $host PLUGS_UI.GetConfig).controls."switch:0".in_mode
        "detached"
    )
    expect matter (rpc $host Matter.GetConfig).enable false
}
