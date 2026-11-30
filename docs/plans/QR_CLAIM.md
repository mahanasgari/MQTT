# QR / deep-link claim

## Format

```
smartplug://claim?serial=<DEVICE_SERIAL_1>&token=ABCDEF
```

## App

- Android intent-filter: scheme `smartplug`, host `claim`
- Route `/claim` redirects to `/provision/claim?…`
- Claim screen shows QR when serial+token filled; copy link button

## Packaging

Print QR on box/card encoding the deep link (or serial-only and generate token in app).
