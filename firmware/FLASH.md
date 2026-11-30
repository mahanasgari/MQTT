# Flash SmartPlug firmware

## Already built

Binary path (after `arduino-cli compile`):

```text
~/.cache/arduino/sketches/D03107A1B86A162D9FD57968209AE9DA/smartplug_esp8266.ino.bin
```

## Enter program mode

1. Hold **FLASH**
2. Tap **RST**
3. Keep holding **FLASH**

## Flash (while holding FLASH)

```bash
# one-time: dialout group + re-login
sudo usermod -aG dialout $USER

/tmp/espvenv/bin/python -m esptool --port /dev/ttyUSB0 --baud 115200 \
  write-flash -fm dout -fs 1MB 0x0 \
  "$HOME/.cache/arduino/sketches/D03107A1B86A162D9FD57968209AE9DA/smartplug_esp8266.ino.bin"
```

Or: `./firmware/flash.sh`

Success looks like `Hash of data verified` / `FLASH_OK`.

## After flash — SoftAP test

1. Join Wi‑Fi `SmartPlug-XXXX`
2. `curl http://192.168.4.1/v1/info`
3. `curl -X POST http://192.168.4.1/v1/power -H 'Content-Type: application/json' -d '{"power":"on"}'`
  (onboard LED should toggle)
