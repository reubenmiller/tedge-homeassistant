#!/bin/sh
# shellcheck shell=sh
set -e
CONFIG_PATH=/data/options.json

bashio::config() {
    jq -r '."'"$1"'"' "$CONFIG_PATH"
}

TEDGE_C8Y_URL=${TEDGE_C8Y_URL:-}
TEDGE_DEVICE_ID=${TEDGE_DEVICE_ID:-}

if [ -f "$CONFIG_PATH" ]; then
    TEDGE_C8Y_URL=$(bashio::config 'c8y.url')
    TEDGE_DEVICE_ID=$(bashio::config 'device.id')

    export TEDGE_C8Y_URL
    export TEDGE_DEVICE_ID
fi

echo "Hello world!"

echo "TEDGE_C8Y_URL: $TEDGE_C8Y_URL"
echo "TEDGE_DEVICE_ID: $TEDGE_DEVICE_ID"

exec /init
