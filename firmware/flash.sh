#!/usr/bin/env bash
set -euo pipefail
PORT="${1:-/dev/ttyUSB0}"
BIN="${2:-$HOME/.cache/arduino/sketches/D03107A1B86A162D9FD57968209AE9DA/smartplug_esp8266.ino.bin}"
ESPTOOL="${ESPTOOL:-/tmp/espvenv/bin/python -m esptool}"
# Never erase-flash on these 1MB modules — it wipes RF cal and SoftAP dies.
echo "Hold FLASH, tap RST, keep holding FLASH until write finishes..."
$ESPTOOL --port "$PORT" --baud 115200 --after hard-reset \
  write-flash -fm dout -fs 1MB 0x0 "$BIN"
echo "FLASH_OK — release FLASH, tap RST once, wait for SmartPlug-XXXX SoftAP"
