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
| `-DBOARD_AALE` (production plug, 1 MB) | GPIO3 (RX), active-high | GPIO0: tap = on/off, hold 5 s = reset Wi‑Fi | GPIO1 (TX), active-high (`-DLED_ACTIVE_LOW=1` to flip) | GPIO2: 1 = OK, 0 = fault. Must be 1 at power-up or the chip will not boot |
| `-DBOARD_ESP01S` | GPIO0, active-low | none (power-cycle 3× to reset) | GPIO2 | none |
| none (NodeMCU/Wemos) | GPIO5 | GPIO0 (FLASH) | GPIO2 | none |

`-DBOARD_AALE` uses the serial pins as I/O, so it prints no serial log.
Override the relay polarity with `-DRELAY_ACTIVE_HIGH=0` if it switches inverted.

### Fault lock (firmware 2.2.0)

| Phase | `"fault"` in state | Relay | Key / app / hotspot page | LED |
|---|---|---|---|---|
| Normal | `ok` | as the user set it | work | off, one short blink every 5 s |
| Fault (GPIO2 = 0 for 0.3 s) | `error` | forced **off** | ignored (tap and 5 s hold) | 3 blinks every 5 s |
| Recovering (GPIO2 back to 1) | `recovering` | still off | ignored | very fast flicker |
| After 20 s without a fault | `ok` | back to its state before the fault | work | normal |

If the fault returns during the 20 s wait the plug goes straight back to the
fault phase. Events on `tele/{serial}/event`: `fault`, `fault_recovering`,
`fault_cleared` (each with `resume_power` and `recover_s`), plus
`power_off` with `"src":"fault"` when the fault switched the relay off and
`power_on` with `"src":"fault_recovered"` when it came back. While locked,
`cmnd/{serial}/power` only answers with a state message (`"src":"fault_locked"`),
`POST /v1/power` returns `409 {"error":"fault"}`, and the server refuses app
commands with 409. Three quick power cycles still reset Wi‑Fi during a fault.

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
