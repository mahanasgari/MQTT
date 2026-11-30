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
