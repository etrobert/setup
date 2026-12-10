direction=${1:?usage: brightness-step up|down}

output=$(niri msg --json focused-output)
name=$(jq --raw-output .name <<<"$output")
model=$(jq --raw-output .model <<<"$output")
serial=$(jq --raw-output '.serial // empty' <<<"$output")

noctalia msg "brightness-$direction" "$name"

# noctalia applies the change asynchronously.
sleep 1

shopt -s nullglob
backlights=(/sys/class/drm/card*-"$name"/*/max_brightness)
if ((${#backlights[@]})); then
  directory=$(dirname "${backlights[0]}")
  value=$(cat "$directory/brightness")
  max=$(cat "$directory/max_brightness")
else
  read -r _ _ _ value max < <(ddcutil --sn "$serial" --skip-ddc-checks getvcp 10 --terse)
fi

# iwgetid fails when no Wi-Fi is connected.
wifi=$(iwgetid --raw || true)

logger --journald <<EOF
SYSLOG_IDENTIFIER=brightness
MESSAGE=$name $model: $((value * 100 / max))%
BRIGHTNESS=$value
MAX_BRIGHTNESS=$max
OUTPUT=$name
MODEL=$model
SERIAL=$serial
WIFI=$wifi
EOF
