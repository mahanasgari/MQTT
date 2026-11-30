const E164_REGEX = /^\+[1-9]\d{6,14}$/;

export function isValidE164(phone: string): boolean {
  return E164_REGEX.test(phone.trim());
}

/** Normalize Iran-centric inputs (09… / 9… / 98… / +98…) to E.164. */
export function normalizeToE164(phone: string): string | null {
  let p = phone.trim().replace(/[\s-]/g, "");
  if (!p) return null;
  if (p.startsWith("00")) p = `+${p.slice(2)}`;
  if (p.startsWith("+")) return isValidE164(p) ? p : null;
  if (p.startsWith("09") && p.length === 11) {
    const cand = `+98${p.slice(1)}`;
    return isValidE164(cand) ? cand : null;
  }
  if (p.startsWith("9") && p.length === 10) {
    const cand = `+98${p}`;
    return isValidE164(cand) ? cand : null;
  }
  if (p.startsWith("98") && p.length >= 12) {
    const cand = `+${p}`;
    return isValidE164(cand) ? cand : null;
  }
  return null;
}

export function isValidIranMobileInput(phone: string): boolean {
  return normalizeToE164(phone) !== null;
}

export function formatPhoneError(phone: string): string | null {
  const trimmed = phone.trim();
  if (!trimmed) return "Phone number is required";
  if (!normalizeToE164(trimmed)) {
    return "Use 09xxxxxxxxx or +98…";
  }
  return null;
}
