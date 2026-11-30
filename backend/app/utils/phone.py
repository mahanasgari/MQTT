import re

E164_PATTERN = re.compile(r"^\+[1-9]\d{6,14}$")


def validate_phone(phone: str) -> bool:
    return bool(E164_PATTERN.match(phone))


def normalize_to_e164(phone: str) -> str | None:
    """Normalize Iran-centric inputs (09… / 98… / +98…) to E.164, else None."""
    p = (phone or "").strip().replace(" ", "").replace("-", "")
    if not p:
        return None
    if p.startswith("00"):
        p = "+" + p[2:]
    if p.startswith("+"):
        return p if validate_phone(p) else None
    if p.startswith("09") and len(p) == 11:
        cand = "+98" + p[1:]
        return cand if validate_phone(cand) else None
    if p.startswith("9") and len(p) == 10:
        cand = "+98" + p
        return cand if validate_phone(cand) else None
    if p.startswith("98") and len(p) >= 12:
        cand = "+" + p
        return cand if validate_phone(cand) else None
    return None
