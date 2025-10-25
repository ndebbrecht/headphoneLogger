#!/usr/bin/env bash

set -euo pipefail

: "${MQTT_HOST:=homeassistant.local}"     # <- Standard: dein HA-Host
: "${MQTT_PORT:=1883}"
: "${MQTT_USER:=username}"                  # <- Standard: MQTT-User
: "${MQTT_PASS:=passwort}"                        #    (Passwort optional hier oder via Passwort-Manager)
: "${BASE_TOPIC:=home/niklas/headphones}" # ohne Slash am Ende
: "${BT_MAC:=MAC-ADRESSE}"          # MAC-Adresse deiner Kopfhörer (mit : oder -)
: "${INTERVAL:=5}"                        # Poll-Intervall in Sekunden
: "${DISCOVERY_ID:=niklas_headphones}"    # eindeutige ID für HA Discovery

# ===== Ab hier nichts mehr anfassen =====
require_cmd() { command -v "$1" >/dev/null 2>&1 || { echo "Fehlt: $1"; exit 1; }; }
require_cmd blueutil
require_cmd mosquitto_pub
require_cmd jq

HOSTNAME="$(scutil --get ComputerName 2>/dev/null || hostname)"
STATE_TOPIC="${BASE_TOPIC}/connected"
ATTR_TOPIC="${BASE_TOPIC}/attributes"
AVAIL_TOPIC="${BASE_TOPIC}/availability"
DISCOVERY_TOPIC="homeassistant/binary_sensor/${DISCOVERY_ID}/config"

# MQTT publish helper
mqtt_pub() {
  local topic="$1"; local payload="$2"; local retain="${3:-true}"
  local args=(-h "$MQTT_HOST" -p "$MQTT_PORT" -t "$topic" -m "$payload")
  [[ -n "${MQTT_USER:-}" ]] && args+=(-u "$MQTT_USER")
  [[ -n "${MQTT_PASS:-}" ]] && args+=(-P "$MQTT_PASS")
  [[ "$retain" == "true" ]] && args+=(-r)
  mosquitto_pub "${args[@]}"
}

# MAC normalisieren (blueutil akzeptiert '-' Format am zuverlässigsten)
norm_mac() {
  echo "$1" | tr '[:lower:]' '[:upper:]' | sed 's/:/-/g'
}
BT_MAC_NORM="$(norm_mac "$BT_MAC")"

is_bt_connected() {
  [[ "$(blueutil --is-connected "$BT_MAC_NORM" 2>/dev/null || echo 0)" == "1" ]]
}

publish_discovery() {
  local payload
  payload="$(jq -n \
    --arg name "Headphones Connected" \
    --arg uniq "$DISCOVERY_ID" \
    --arg stat_t "$STATE_TOPIC" \
    --arg json_attr_t "$ATTR_TOPIC" \
    --arg avty_t "$AVAIL_TOPIC" \
    --arg id "${DISCOVERY_ID}_${HOSTNAME}" \
    --arg mdl "Bose QuietComfort 35 II" \
    --arg mf "Bose" \
    '{
      name: $name,
      uniq_id: $uniq,
      stat_t: $stat_t,
      json_attr_t: $json_attr_t,
      avty_t: $avty_t,
      pl_on: "ON",
      pl_off: "OFF",
      dev: {
        ids: [$id],
        name: "Mac Headphones Monitor",
        mf: $mf,
        mdl: $mdl,
        sw: "1.0"
      },
      dev_cla: "connectivity"
    }')"
  mqtt_pub "$DISCOVERY_TOPIC" "$payload" true
}

publish_availability() {
  mqtt_pub "$AVAIL_TOPIC" "$1" true
}

publish_state_and_attrs() {
  local state="$1"; local bt_ok="$2"
  mqtt_pub "$STATE_TOPIC" "$state" true
  local attrs
  attrs="$(jq -n \
    --arg ts "$(date -Iseconds)" \
    --argjson bt "$bt_ok" \
    --arg host "$HOSTNAME" \
    --arg mac "$BT_MAC_NORM" \
    --arg model "Bose QuietComfort 35 II" \
    '{
      timestamp: $ts,
      bt_connected: $bt,
      host: $host,
      bt_mac: $mac,
      model: $model
    }')"
  mqtt_pub "$ATTR_TOPIC" "$attrs" true
}

cleanup() { publish_availability "offline" || true; }
trap cleanup EXIT

# Start
publish_availability "online"
publish_discovery

last_state=""

while true; do
  bt_ok=false
  if is_bt_connected; then bt_ok=true; fi

  if $bt_ok; then
    state="ON"
  else
    state="OFF"
  fi

  if [[ "$state" != "$last_state" ]]; then
    publish_state_and_attrs "$state" "$bt_ok"
    last_state="$state"
  fi

  sleep "$INTERVAL"
done

