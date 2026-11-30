# How one user runs several plugs — with and without internet

## Short answer

| Situation | What to do |
|-----------|------------|
| At home, internet OK | App uses **LAN** or **Cloud** automatically |
| At home, internet down | Stay on home Wi‑Fi → app uses **LAN HTTP** to each plug’s IP |
| No router / first setup | Join plug SoftAP (`SmartPlug-xxxx`) → **SoftAP** control + Wi‑Fi setup |
| Away from home | Need internet → **Cloud** only |
| Family member needs access | **Share** device or whole **household** by their phone number |

You never install Mosquitto. Seller cloud owns MQTT.

## Many devices
1. Login once (phone OTP).
2. Create households as sections: Home / Shop / …  
3. For each new plug: **Add device** → SoftAP Wi‑Fi setup → claim → link to a household.
4. Home screen lists all devices; filter by household.

Each plug has its own serial, LAN IP, and local token (cached on phone for offline).

## Sharing / adding a person
1. Open a device → Share, **or** share the whole household (section).
2. Enter their phone (E.164) + permission: view / control / admin.
3. They install the app, login with that phone, open **Incoming shares**, Accept.
4. Their Home shows those devices. Revoke anytime.

## Offline checklist for buyers
- Phone and plugs on same 2.4 GHz Wi‑Fi for LAN.
- SoftAP only works when phone is connected to the plug’s AP.
- Without any Wi‑Fi and without internet: cannot control (expected).
