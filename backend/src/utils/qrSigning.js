const crypto = require('crypto');

/**
 * Derive a deterministic HMAC-SHA256 key string for offline QR code signing/verification.
 * Never expose this key to unauthenticated users or trekkers; only serve to verified officers/admins.
 */
function getQrSigningKey() {
  if (process.env.QR_SIGNING_SECRET && process.env.QR_SIGNING_SECRET.trim() !== '') {
    return process.env.QR_SIGNING_SECRET.trim();
  }
  const baseSecret = process.env.JWT_SECRET;
  if (!baseSecret) {
    throw new Error('JWT_SECRET must be configured to derive QR signing key');
  }
  return crypto.createHash('sha256').update(`${baseSecret}:qr-signing-v1`).digest('hex');
}

/**
 * Normalize DATE or ISO timestamp value to YYYY-MM-DD string.
 */
function toIsoDate(value) {
  if (!value) return '';
  if (value instanceof Date) {
    // Use local/UTC date string carefully: pg DATE comes back at midnight local time
    const year = value.getFullYear();
    const month = String(value.getMonth() + 1).padStart(2, '0');
    const day = String(value.getDate()).padStart(2, '0');
    return `${year}-${month}-${day}`;
  }
  return String(value).slice(0, 10);
}

/**
 * Build the canonical pipe-delimited message signed inside each trek QR payload.
 */
function buildCanonicalPayload(fields) {
  return [
    'v1',
    fields.tid,
    fields.tc,
    fields.uid,
    fields.tn,
    fields.rid,
    fields.sd,
    fields.ed,
    fields.ecn,
    fields.ecp,
  ].join('|');
}

/**
 * Sign canonical trek fields with HMAC-SHA256.
 */
function signCanonicalPayload(canonicalString) {
  const key = getQrSigningKey();
  return crypto.createHmac('sha256', Buffer.from(key, 'utf8')).update(canonicalString, 'utf8').digest('hex');
}

/**
 * Build a complete signed QR payload object (and serialized JSON string) for a trek plan.
 */
function buildSignedQrPayload({
  trekId,
  trekCode,
  userId,
  trekkerName,
  routeId,
  routeName,
  startDate,
  expectedEndDate,
  emergencyContactName,
  emergencyContactPhone,
}) {
  const fields = {
    v: 1,
    tid: Number(trekId),
    tc: String(trekCode),
    uid: Number(userId),
    tn: String(trekkerName).trim(),
    rid: Number(routeId),
    rn: String(routeName).trim(),
    sd: toIsoDate(startDate),
    ed: toIsoDate(expectedEndDate),
    ecn: String(emergencyContactName).trim(),
    ecp: String(emergencyContactPhone).trim(),
  };

  const canonical = buildCanonicalPayload(fields);
  fields.sig = signCanonicalPayload(canonical);

  return {
    payload: fields,
    qrString: JSON.stringify(fields),
  };
}

/**
 * Timing-safe verification of a parsed QR payload object.
 */
function verifyQrPayload(payload) {
  if (!payload || typeof payload !== 'object' || payload.v !== 1 || typeof payload.sig !== 'string') {
    return false;
  }

  const expectedSig = signCanonicalPayload(buildCanonicalPayload(payload));
  const actualBuf = Buffer.from(payload.sig, 'utf8');
  const expectedBuf = Buffer.from(expectedSig, 'utf8');

  if (actualBuf.length !== expectedBuf.length) {
    return false;
  }
  return crypto.timingSafeEqual(actualBuf, expectedBuf);
}

module.exports = {
  getQrSigningKey,
  toIsoDate,
  buildCanonicalPayload,
  buildSignedQrPayload,
  verifyQrPayload,
};
