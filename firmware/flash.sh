#!/usr/bin/env bash
set -euo pipefail
PORT="${1:-/dev/ttyUSB0}"
BIN="${2:-$(cd "$(dirname "$0")" && pwd)/build/smartplug_esp8266.ino.bin}"
ESPTOOL="${ESPTOOL:-/tmp/espvenv/bin/python -m esptool}"

# Never erase-flash on these 1MB modules — it wipes RF cal and SoftAP dies.
# Always restore SDK init data + blank system params with the sketch (1MB map).
SDK_BIN_DIR="${SDK_BIN_DIR:-$HOME/.arduino15/packages/esp8266/hardware/esp8266/3.1.2/tools/esptool/test/images/esp8266_sdk}"
INIT_DATA="${INIT_DATA:-$SDK_BIN_DIR/esp_init_data_default.bin}"
BLANK="${BLANK:-$SDK_BIN_DIR/blank.bin}"

if [[ ! -f "$BIN" ]]; then
  echo "Missing firmware bin: $BIN" >&2
  exit 1
fi
if [[ ! -f "$INIT_DATA" || ! -f "$BLANK" ]]; then
  echo "Missing RF init bins under $SDK_BIN_DIR" >&2
  exit 1
fi

echo "Hold FLASH, tap RST, keep holding FLASH until write finishes..."
# esptool 4.x uses underscores (write_flash / hard_reset / --flash_mode).
$ESPTOOL --port "$PORT" --baud 115200 --after hard_reset \
  write_flash --flash_mode dout --flash_size 1MB \
  0x0 "$BIN" \
  0xFC000 "$INIT_DATA" \
  0xFE000 "$BLANK"
echo "FLASH_OK — release FLASH, tap RST once, wait ~15s for SmartPlug-XXXX SoftAP"
