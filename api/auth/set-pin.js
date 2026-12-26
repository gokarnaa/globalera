import crypto from 'crypto';

const SUPABASE_URL =
  process.env.VITE_SUPABASE_URL ||
  process.env.SUPABASE_URL ||
  'https://yycybsmwuixixfmocrcz.supabase.co';
const SUPABASE_KEY =
  process.env.VITE_SUPABASE_ANON_KEY ||
  process.env.SUPABASE_ANON_KEY ||
  'sb_publishable_e8g5bAQNbCGpuI3aC0P1SA_Lb02m1cO';
const OTP_SECRET =
  process.env.OTP_HMAC_SECRET ||
  process.env.AAKASH_SMS_TOKEN ||
  'globalera-tvet-otp-v1-signing-key';

function normalizeNepal10(raw) {
  const digits = String(raw || '').replace(/\D/g, '');
  return digits.length > 10 ? digits.slice(-10) : digits;
}

function verifyPinSetupToken(token, phone10) {
  try {
    const decoded = JSON.parse(Buffer.from(String(token), 'base64url').toString('utf8'));
    if (decoded.phone !== phone10) return false;
    if (!decoded.exp || Date.now() > Number(decoded.exp)) return false;
    const expected = crypto
      .createHmac('sha256', OTP_SECRET)
      .update(`PINSETUP|${phone10}|${decoded.exp}`)
      .digest('hex');
    const a = Buffer.from(String(decoded.sig || ''), 'utf8');
    const b = Buffer.from(expected, 'utf8');
    return a.length === b.length && crypto.timingSafeEqual(a, b);
  } catch {
    return false;
  }
}

export default async function handler(req, res) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
  res.setHeader('Cache-Control', 'no-store');

  if (req.method === 'OPTIONS') return res.status(200).end();
  if (req.method !== 'POST') {
    return res.status(405).json({ ok: false, error: 'Method Not Allowed' });
  }

  try {
    const phone10 = normalizeNepal10(req.body?.phone);
    const newPin = String(req.body?.newPin || '').trim();
    const pinSetupToken = String(req.body?.pinSetupToken || '').trim();
    const currentPin = String(req.body?.currentPin || '').trim();

    if (phone10.length !== 10 || !/^\d{4}$/.test(newPin)) {
      return res.status(400).json({
        ok: false,
        error: 'Valid 10-digit phone and 4-digit numeric PIN are required.'
      });
    }
    if (newPin === '1234') {
      return res.status(400).json({
        ok: false,
        error: 'Please choose a personal 4-digit PIN other than default 1234.'
      });
    }

    const headers = {
      apikey: SUPABASE_KEY,
      Authorization: `Bearer ${SUPABASE_KEY}`,
      'Content-Type': 'application/json'
    };

    const authorizedByToken = pinSetupToken && verifyPinSetupToken(pinSetupToken, phone10);

    // Load matching records across users, trainers, students
    const [usersRes, trainersRes, studentsRes] = await Promise.all([
      fetch(`${SUPABASE_URL}/rest/v1/users?select=id,phone,pin,status&limit=500`, { headers }),
      fetch(`${SUPABASE_URL}/rest/v1/trainers?select=id,phone,pin,status&limit=200`, { headers }),
      fetch(`${SUPABASE_URL}/rest/v1/students?select=id,phone,pin,status&limit=500`, { headers })
    ]);
    const [users, trainers, students] = await Promise.all([
      usersRes.ok ? usersRes.json() : [],
      trainersRes.ok ? trainersRes.json() : [],
      studentsRes.ok ? studentsRes.json() : []
    ]);

    const matchUsers = (Array.isArray(users) ? users : []).filter(
      (u) => normalizeNepal10(u.phone) === phone10
    );
    const matchTrainers = (Array.isArray(trainers) ? trainers : []).filter(
      (t) => normalizeNepal10(t.phone) === phone10
    );
    const matchStudents = (Array.isArray(students) ? students : []).filter(
      (s) => normalizeNepal10(s.phone) === phone10
    );

    if (!authorizedByToken) {
      const validCurrent =
        /^\d{4}$/.test(currentPin) &&
        (matchUsers.some((u) => String(u.pin || '').trim() === currentPin) ||
          matchTrainers.some((t) => String(t.pin || '').trim() === currentPin) ||
          matchStudents.some((s) => String(s.pin || '').trim() === currentPin));
      if (!validCurrent) {
        return res.status(401).json({
          ok: false,
          error: 'Current PIN is incorrect or OTP verification expired.'
        });
      }
    }

    const updates = [];
    for (const u of matchUsers) {
      updates.push(
        fetch(`${SUPABASE_URL}/rest/v1/users?id=eq.${encodeURIComponent(u.id)}`, {
          method: 'PATCH',
          headers,
          body: JSON.stringify({ pin: newPin })
        })
      );
    }
    for (const t of matchTrainers) {
      updates.push(
        fetch(`${SUPABASE_URL}/rest/v1/trainers?id=eq.${encodeURIComponent(t.id)}`, {
          method: 'PATCH',
          headers,
          body: JSON.stringify({ pin: newPin })
        })
      );
    }
    for (const s of matchStudents) {
      updates.push(
        fetch(`${SUPABASE_URL}/rest/v1/students?id=eq.${encodeURIComponent(s.id)}`, {
          method: 'PATCH',
          headers,
          body: JSON.stringify({ pin: newPin })
        })
      );
    }

    await Promise.all(updates);

    return res.status(200).json({
      ok: true,
      phone: phone10,
      updatedCount: updates.length
    });
  } catch (err) {
    return res.status(500).json({ ok: false, error: err.message || 'Failed to save PIN' });
  }
}
