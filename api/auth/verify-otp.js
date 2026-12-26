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
  if (digits.length > 10) return digits.slice(-10);
  return digits;
}

async function findMatchingAccounts(phone10) {
  const headers = { apikey: SUPABASE_KEY, Authorization: `Bearer ${SUPABASE_KEY}` };
  const [usersRes, trainersRes, studentsRes] = await Promise.all([
    fetch(`${SUPABASE_URL}/rest/v1/users?select=id,name,phone,role,status,title,trainer_id,student_id,specialization&limit=500`, { headers }),
    fetch(`${SUPABASE_URL}/rest/v1/trainers?select=id,name,phone,specialization,status&limit=200`, { headers }),
    fetch(`${SUPABASE_URL}/rest/v1/students?select=id,name,phone,tgid,group_id,status&limit=500`, { headers })
  ]);

  const [users, trainers, students] = await Promise.all([
    usersRes.ok ? usersRes.json() : [],
    trainersRes.ok ? trainersRes.json() : [],
    studentsRes.ok ? studentsRes.json() : []
  ]);

  const matched = [];
  const seenKey = new Set();

  for (const u of Array.isArray(users) ? users : []) {
    if (String(u.status || 'Active').toLowerCase() !== 'active') continue;
    const role = String(u.role || '').toUpperCase();
    if (!['ADMIN', 'STAFF', 'TRAINER', 'STUDENT'].includes(role)) continue;
    if (normalizeNepal10(u.phone) === phone10) {
      const k = `${role}:${u.id}`;
      if (!seenKey.has(k)) {
        seenKey.add(k);
        // Resolve student_id or trainer_id if linked by phone
        let studentId = u.student_id || null;
        let trainerId = u.trainer_id || null;
        if (role === 'STUDENT' && !studentId) {
          const st = (Array.isArray(students) ? students : []).find(
            (s) => normalizeNepal10(s.phone) === phone10
          );
          if (st) studentId = st.id;
        }
        if (role === 'TRAINER' && !trainerId) {
          const tr = (Array.isArray(trainers) ? trainers : []).find(
            (t) => normalizeNepal10(t.phone) === phone10
          );
          if (tr) trainerId = tr.id;
        }
        matched.push({
          id: u.id,
          name: u.name || 'User',
          phone: phone10,
          role,
          title: u.title || role,
          trainerId,
          studentId,
          specialization: u.specialization || null
        });
      }
    }
  }

  if (!matched.some((m) => m.role === 'TRAINER')) {
    for (const t of Array.isArray(trainers) ? trainers : []) {
      if (String(t.status || 'Active').toLowerCase() !== 'active') continue;
      if (normalizeNepal10(t.phone) === phone10) {
        matched.push({
          id: `USR-${t.id}`,
          name: t.name || 'Trainer',
          phone: phone10,
          role: 'TRAINER',
          title: t.specialization || 'Instructor',
          trainerId: t.id,
          studentId: null,
          specialization: t.specialization || null
        });
      }
    }
  }

  if (!matched.some((m) => m.role === 'STUDENT')) {
    for (const s of Array.isArray(students) ? students : []) {
      if (normalizeNepal10(s.phone) === phone10) {
        matched.push({
          id: `USR-${s.id}`,
          name: s.name || 'Student',
          phone: phone10,
          role: 'STUDENT',
          title: s.tgid || 'Trainee',
          trainerId: null,
          studentId: s.id,
          specialization: null
        });
      }
    }
  }

  return matched;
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
    const otp = String(req.body?.otp || '').replace(/\D/g, '');
    const challengeToken = String(req.body?.challengeToken || '').trim();

    if (phone10.length !== 10 || otp.length !== 6 || !challengeToken) {
      return res.status(400).json({
        ok: false,
        error: 'Phone number, 6-digit OTP, and challenge token are required.'
      });
    }

    let decoded;
    try {
      decoded = JSON.parse(Buffer.from(challengeToken, 'base64url').toString('utf8'));
    } catch {
      return res.status(400).json({ ok: false, error: 'Invalid OTP session. Please request a new code.' });
    }

    if (decoded.phone !== phone10) {
      return res.status(400).json({ ok: false, error: 'Phone number mismatch.' });
    }
    if (!decoded.exp || Date.now() > Number(decoded.exp)) {
      return res.status(400).json({ ok: false, error: 'OTP has expired. Please request a new code.' });
    }

    const expectedSig = crypto
      .createHmac('sha256', OTP_SECRET)
      .update(`${phone10}|${otp}|${decoded.exp}`)
      .digest('hex');

    const a = Buffer.from(String(decoded.sig || ''), 'utf8');
    const b = Buffer.from(expectedSig, 'utf8');
    if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) {
      return res.status(401).json({ ok: false, error: 'Incorrect OTP code. Please try again.' });
    }

    const accounts = await findMatchingAccounts(phone10);
    if (accounts.length === 0) {
      return res.status(404).json({ ok: false, error: 'No active account found for this phone number.' });
    }

    const pinExp = Date.now() + 10 * 60 * 1000;
    const pinSig = crypto
      .createHmac('sha256', OTP_SECRET)
      .update(`PINSETUP|${phone10}|${pinExp}`)
      .digest('hex');
    const pinSetupToken = Buffer.from(
      JSON.stringify({ phone: phone10, exp: pinExp, sig: pinSig })
    ).toString('base64url');

    return res.status(200).json({
      ok: true,
      phone: phone10,
      pinSetupToken,
      accounts
    });
  } catch (err) {
    return res.status(500).json({
      ok: false,
      error: err.message || 'OTP verification failed.'
    });
  }
}
