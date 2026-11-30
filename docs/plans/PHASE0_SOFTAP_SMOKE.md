# Phase 0 — SoftAP → LAN → cloud smoke

Do this on the phone with the lab plug. Backend prep is done: Lab Home shared with `09xxxxxxxxx` (admin).

## Prep
1. Phone on USB (optional): `adb install -r /home/mahan/builds/app-debug.apk`
2. Login: `09xxxxxxxxx` (no OTP in development)
3. Confirm **Lab Plug** (`<DEVICE_SERIAL_1>`) appears on home

## SoftAP path (if plug in setup / re-provision)
1. Stay on home Wi‑Fi or mobile data
2. Add device → Wi‑Fi setup → enter serial **while online**
3. Join `SmartPlug-XXXX` → send home 2.4 GHz Wi‑Fi
4. Leave SoftAP → wait for cloud register → link household
5. Toggle; path chip should show SoftAP while on plug Wi‑Fi

## LAN path
1. Phone + plug on same home Wi‑Fi
2. Toggle; prefer **Local network** chip when `lan_ip` known

## Cloud path
1. Phone on mobile data (leave home Wi‑Fi)
2. Toggle; chip **Internet**

## Pass criteria
- [ ] Device visible after login
- [ ] SoftAP setup or SoftAP toggle works
- [ ] LAN toggle works on home Wi‑Fi
- [ ] Cloud toggle works off home Wi‑Fi

Cloud control from API was verified for this share during Wave 3 setup.
