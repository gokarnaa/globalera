import crypto from 'crypto';

const AAKASH_SEND_URL = 'https://sms.aakashsms.com/sms/v3/send/';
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

async function fetchAakashTokenFromSupabase() {
  try {
    const headers = { apikey: SUPABASE_KEY, Authorization: `Bearer ${SUPABASE_KEY}` };
    const [sysRes, smsCfgRes] = await Promise.all([
      fetch(`${SUPABASE_URL}/rest/v1/system_settings?select=company_profile&limit=1`, { headers }),
      fetch(`${SUPABASE_URL}/rest/v1/communication_logs?channel=eq.AAKASH_SMS_CONFIG&order=sent_at.desc&limit=1`, { headers })
    ]);
    const [sysData, smsCfgData] = await Promise.all([
      sysRes.ok ? sysRes.json() : [],
      smsCfgRes.ok ? smsCfgRes.json() : []
    ]);
    let dedicatedToken = '';
    if (Array.isArray(smsCfgData) && smsCfgData[0]?.message) {
      try {
        dedicatedToken = JSON.parse(smsCfgData[0].message)?.aakashSmsToken || '';
      } catch {
        dedicatedToken = '';
      }
    }
    return String(
      sysData?.[0]?.company_profile?.aakashSmsToken || dedicatedToken || ''
    ).trim();
  } catch {
    return '';
  }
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
        matched.push({
          id: u.id,
          name: u.name || 'User',
          phone: phone10,
          role,
          title: u.title || role,
          trainerId: u.trainer_id || null,
          studentId: u.student_id || null,
          specialization: u.specialization || null
        });
      }
    }
  }

  // Fallback match in trainers if not already matched as TRAINER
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

  // Fallback match in students if not already matched as STUDENT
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

function signChallenge(phone10, otp, exp) {
  const payload = `${phone10}|${otp}|${exp}`;
  const sig = crypto.createHmac('sha256', OTP_SECRET).update(payload).digest('hex');
  return Buffer.from(JSON.stringify({ phone: phone10, exp, sig })).toString('base64url');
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
    if (phone10.length !== 10 || !phone10.startsWith('9')) {
      return res.status(400).json({
        ok: false,
        error: 'Please enter a valid 10-digit Nepal mobile number (e.g. 98XXXXXXXX).'
      });
    }

    const accounts = await findMatchingAccounts(phone10);
    if (accounts.length === 0) {
      return res.status(404).json({
        ok: false,
        error: 'This phone number is not registered in Global Era ERP. Please contact the institute office.'
      });
    }

    let authToken = String(process.env.AAKASH_SMS_TOKEN || '').trim();
    if (!authToken) {
      authToken = await fetchAakashTokenFromSupabase();
    }
    if (!authToken) {
      return res.status(500).json({
        ok: false,
        error: 'Aakash SMS token is not configured on the server.'
      });
    }

    const otp = String(crypto.randomInt(100000, 1000000));
    const exp = Date.now() + 5 * 60 * 1000; // 5 minutes
    const challengeToken = signChallenge(phone10, otp, exp);

    const smsText = `Your Global Era ERP login OTP is ${otp}. Valid for 5 minutes. Do not share with anyone.`;
    const formBody = new URLSearchParams({
      auth_token: authToken,
      from: '31001',
      to: phone10,
      text: smsText
    }).toString();

    const smsRes = await fetch(AAKASH_SEND_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: formBody
    });
    const smsRaw = await smsRes.text();
    let smsJson = {};
    try {
      smsJson = JSON.parse(smsRaw);
    } catch {
      smsJson = { raw: smsRaw };
    }

    const sentOk =
      smsRes.ok &&
      (smsJson.error === false ||
        smsJson.response_code === 202 ||
        String(smsJson.message || '').toLowerCase().includes('queued'));

    if (!sentOk) {
      return res.status(502).json({
        ok: false,
        error: smsJson.message || smsJson.response || 'Failed to send SMS via Aakash SMS.'
      });
    }

    return res.status(200).json({
      ok: true,
      phone: phone10,
      accountCount: accounts.length,
      rolesFound: [...new Set(accounts.map((a) => a.role))],
      challengeToken,
      expiresInSeconds: 300
    });
  } catch (err) {
    return res.status(500).json({
      ok: false,
      error: err.message || 'OTP send failed.'
    });
  }
}
