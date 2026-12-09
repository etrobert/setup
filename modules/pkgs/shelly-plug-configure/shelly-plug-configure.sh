host=$1

rpc() {
  curl --silent --show-error --fail --max-time 10 \
    --data "$(jq --null-input --compact-output --arg method "$1" --argjson params "$2" '{id: 1, $method, $params}')" \
    "http://$host/rpc" |
    jq --exit-status '.result'
}

# Power returns after an outage, so the machine behind it can boot
rpc Switch.SetConfig '{"id": 0, "config": {"initial_state": "on"}}'
# A bump on the button must not cut power
rpc PLUGS_UI.SetConfig '{"config": {"controls": {"switch:0": {"in_mode": "detached"}}}}'
rpc Matter.SetConfig '{"config": {"enable": false}}'

rpc Switch.GetConfig '{"id": 0}' | jq --exit-status '.initial_state == "on"'
rpc PLUGS_UI.GetConfig '{}' | jq --exit-status '.controls."switch:0".in_mode == "detached"'
rpc Matter.GetConfig '{}' | jq --exit-status '.enable == false'
