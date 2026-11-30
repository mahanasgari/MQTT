# Backend smoke (manual)

```bash
BASE=http://localhost:8000
curl -s $BASE/health

# OTP (dev)
PHONE='09xxxxxxxxx'
curl -s -X POST $BASE/v1/auth/send-otp -H 'Content-Type: application/json' \
  -d "{\"phone\":\"$PHONE\"}"
# Read OTP from API logs, then:
# curl -s -X POST $BASE/v1/auth/verify-otp -H 'Content-Type: application/json' \
#   -d "{\"phone\":\"$PHONE\",\"code\":\"XXXXXX\"}"
# TOKEN=...

# Households
# curl -s $BASE/v1/households -H "Authorization: Bearer $TOKEN"
# curl -s -X POST $BASE/v1/households -H "Authorization: Bearer $TOKEN" \
#   -H 'Content-Type: application/json' -d '{"name":"Home","timezone":"Asia/Tehran"}'

# Devices (owned + shared + provisioned unlinked)
# curl -s $BASE/v1/devices -H "Authorization: Bearer $TOKEN"

# Share
# curl -s -X POST $BASE/v1/shares -H "Authorization: Bearer $TOKEN" \
#   -H 'Content-Type: application/json' \
#   -d '{"target_phone":"+98912...","scope":"household","scope_id":"UUID","permission":"control"}'
```

Expect: health ok; list devices includes household devices; sharee after accept sees devices; view cannot PATCH control.
