# SmartPlug ESP8266 firmware

Implements the commercial control model:

| Path | How |
|------|-----|
| SoftAP HTTP | Phone joins `SmartPlug-XXXX` → `http://192.168.4.1/v1/*` |
| LAN HTTP | Same home Wi‑Fi → `http://{lan_ip}/v1/*` |
| Cloud MQTT | Device is MQTT **client** to **seller** broker only |

Customers never install Mosquitto.

## Flash (Arduino IDE)

1. Board: **NodeMCU 1.0** (or your ESP8266)
2. Libraries: `PubSubClient`, `ArduinoJson` (v6)
3. Set `RELAY_PIN` for your hardware
4. Open `smartplug_esp8266/smartplug_esp8266.ino` and upload via CH340 USB-serial

## Boards

Pick the board with a build flag (`compiler.cpp.extra_flags`):

| Flag | Relay | Key | LED | Fault input |
|------|-------|-----|-----|-------------|
| `-DBOARD_AALE` (production plug, 1 MB) | GPIO3 (RX), active-high | GPIO0: tap = on/off, hold 5 s = reset Wi‑Fi | GPIO1 (TX), active-low (`-DLED_ACTIVE_LOW=0` to flip) | GPIO2: 1 = OK, 0 = fault. Must be 1 at power-up or the chip will not boot |
| `-DBOARD_ESP01S` | GPIO0, active-low | none (power-cycle 3× to reset) | GPIO2 | none |
| none (NodeMCU/Wemos) | GPIO5 | GPIO0 (FLASH) | GPIO2 | none |

`-DBOARD_AALE` uses the serial pins as I/O, so it prints no serial log.
Override the relay polarity with `-DRELAY_ACTIVE_HIGH=0` if it switches inverted.

The fault input is sent in every `tele/{serial}/state` as `"fault":"ok"|"error"`,
and each change publishes a `tele/{serial}/event` of type `fault` or
`fault_cleared`. While a fault is active the LED blinks slowly (0.6 s on / 0.9 s off).

Offline reasons (`tele/{serial}/online`, firmware 2.1.1+):

| Payload | Meaning |
|---------|---------|
| `{"status":"offline","reason":"lost"}` | Broker last-will: power or Wi‑Fi cut (seen within ~25 s, keep-alive 15 s) |
| `{"status":"offline","reason":"reset"}` | Plug was reset (key held 5 s, power-cycled 3×, or app reset) |
| `{"status":"online",...,"reset_reason":"power_on"}` | Back after a power cut. Also `reconnect` (Wi‑Fi/internet drop), `crash`, `restart`, `reset_pin` |

The server also marks a plug offline with reason `timeout` after 3 minutes of silence.

```bash
arduino-cli compile --fqbn "esp8266:esp8266:generic:eesz=1M64,xtal=80,FlashMode=dout,FlashFreq=40" \
  --build-property "compiler.cpp.extra_flags=-DBOARD_AALE" --build-path build-aale smartplug_esp8266
```

## Quick SoftAP test (no app)

1. Join Wi‑Fi `SmartPlug-XXXX`
2. Browser or curl:

```bash
curl http://192.168.4.1/v1/info
curl -X POST http://192.168.4.1/v1/power -H 'Content-Type: application/json' -d '{"power":"on"}'
```

## Setup (Wi‑Fi + seller MQTT)

```bash
curl -X POST http://192.168.4.1/v1/setup \
  -H 'Content-Type: application/json' \
  -d '{"ssid":"HomeWifi","password":"secret","serial":"SP123","pairing_token":"...","mqtt_host":"YOUR_VPS","mqtt_port":1883}'
```

Device reboots, joins STA, connects MQTT, keeps HTTP on LAN IP.
