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
  return digits.length > 10 ? digits.slice(-10) : digits;
}

function isCustomPin(pin) {
  const p = String(pin || '').trim();
  return /^\d{4}$/.test(p) && p !== '1234';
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
    return String(sysData?.[0]?.company_profile?.aakashSmsToken || dedicatedToken || '').trim();
  } catch {
    return '';
  }
}

async function loadAllTables() {
  const headers = { apikey: SUPABASE_KEY, Authorization: `Bearer ${SUPABASE_KEY}` };
  const [usersRes, trainersRes, studentsRes] = await Promise.all([
    fetch(`${SUPABASE_URL}/rest/v1/users?select=id,name,phone,role,status,pin,title,trainer_id,student_id,specialization&limit=500`, { headers }),
    fetch(`${SUPABASE_URL}/rest/v1/trainers?select=id,name,phone,specialization,status,pin&limit=200`, { headers }),
    fetch(`${SUPABASE_URL}/rest/v1/students?select=id,name,phone,tgid,group_id,status,pin&limit=500`, { headers })
  ]);
  const [users, trainers, students] = await Promise.all([
    usersRes.ok ? usersRes.json() : [],
    trainersRes.ok ? trainersRes.json() : [],
    studentsRes.ok ? studentsRes.json() : []
  ]);
  return {
    users: Array.isArray(users) ? users : [],
    trainers: Array.isArray(trainers) ? trainers : [],
    students: Array.isArray(students) ? students : []
  };
}

function resolveAccounts(phone10, { users, trainers, students }, requirePin = null) {
  const matched = [];
  const seenKey = new Set();
  let hasCustomPin = false;

  for (const u of users) {
    if (String(u.status || 'Active').toLowerCase() !== 'active') continue;
    const role = String(u.role || '').toUpperCase();
    if (!['ADMIN', 'STAFF', 'TRAINER', 'STUDENT'].includes(role)) continue;
    if (normalizeNepal10(u.phone) !== phone10) continue;
    if (isCustomPin(u.pin)) hasCustomPin = true;
    if (requirePin && String(u.pin || '').trim() !== requirePin) continue;

    const k = `${role}:${u.id}`;
    if (!seenKey.has(k)) {
      seenKey.add(k);
      let studentId = u.student_id || null;
      let trainerId = u.trainer_id || null;
      if (role === 'STUDENT' && !studentId) {
        const st = students.find((s) => normalizeNepal10(s.phone) === phone10);
        if (st) studentId = st.id;
      }
      if (role === 'TRAINER' && !trainerId) {
        const tr = trainers.find((t) => normalizeNepal10(t.phone) === phone10);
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

  if (!matched.some((m) => m.role === 'TRAINER')) {
    for (const t of trainers) {
      if (String(t.status || 'Active').toLowerCase() !== 'active') continue;
      if (normalizeNepal10(t.phone) !== phone10) continue;
      if (isCustomPin(t.pin)) hasCustomPin = true;
      if (requirePin && String(t.pin || '').trim() !== requirePin) continue;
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

  if (!matched.some((m) => m.role === 'STUDENT')) {
    for (const s of students) {
      if (normalizeNepal10(s.phone) !== phone10) continue;
      if (isCustomPin(s.pin)) hasCustomPin = true;
      if (requirePin && String(s.pin || '').trim() !== requirePin) continue;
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

  return { matched, hasCustomPin };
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

  const action = String(req.query?.action || req.body?.action || '').trim();

  try {
    const phone10 = normalizeNepal10(req.body?.phone);
    if (phone10.length !== 10 || !phone10.startsWith('9')) {
      return res.status(400).json({
        ok: false,
        error: 'Please enter a valid 10-digit Nepal mobile number (e.g. 98XXXXXXXX).'
      });
    }

    // 1. CHECK-PHONE
    if (action === 'check-phone') {
      const tables = await loadAllTables();
      const { matched, hasCustomPin } = resolveAccounts(phone10, tables);
      if (matched.length === 0) {
        return res.status(404).json({
          ok: false,
          error: 'This phone number is not registered in Global Era ERP. Please contact the institute office.'
        });
      }
      return res.status(200).json({
        ok: true,
        phone: phone10,
        hasCustomPin,
        accountCount: matched.length,
        rolesFound: [...new Set(matched.map((a) => a.role))]
      });
    }

    // 2. LOGIN-PIN (Zero SMS!)
    if (action === 'login-pin') {
      const pin = String(req.body?.pin || '').trim();
      if (!/^\d{4}$/.test(pin)) {
        return res.status(400).json({ ok: false, error: 'Valid 4-digit PIN is required.' });
      }
      const tables = await loadAllTables();
      const { matched } = resolveAccounts(phone10, tables, pin);
      if (matched.length === 0) {
        return res.status(401).json({
          ok: false,
          error: 'Incorrect 4-digit PIN. Please try again or tap "Forgot PIN (SMS OTP)".'
        });
      }
      return res.status(200).json({ ok: true, phone: phone10, accounts: matched });
    }

    // 3. SEND-OTP (Aakash SMS Approved Template #1)
    if (action === 'send-otp') {
      const tables = await loadAllTables();
      const { matched } = resolveAccounts(phone10, tables);
      if (matched.length === 0) {
        return res.status(404).json({
          ok: false,
          error: 'This phone number is not registered in Global Era ERP. Please contact the institute office.'
        });
      }
      let authToken = String(process.env.AAKASH_SMS_TOKEN || '').trim();
      if (!authToken) authToken = await fetchAakashTokenFromSupabase();
      if (!authToken) {
        return res.status(500).json({ ok: false, error: 'Aakash SMS token is not configured on the server.' });
      }

      const otp = String(crypto.randomInt(100000, 1000000));
      const exp = Date.now() + 5 * 60 * 1000;
      const sig = crypto.createHmac('sha256', OTP_SECRET).update(`${phone10}|${otp}|${exp}`).digest('hex');
      const challengeToken = Buffer.from(JSON.stringify({ phone: phone10, exp, sig })).toString('base64url');

      const smsText = `oursystem: Mobile pushti code ${otp}. 5 min samma. Yo code kasailai nadinuhos.`;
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
        accountCount: matched.length,
        rolesFound: [...new Set(matched.map((a) => a.role))],
        challengeToken,
        expiresInSeconds: 300
      });
    }

    // 4. VERIFY-OTP
    if (action === 'verify-otp') {
      const otp = String(req.body?.otp || '').replace(/\D/g, '');
      const challengeToken = String(req.body?.challengeToken || '').trim();
      if (otp.length !== 6 || !challengeToken) {
        return res.status(400).json({ ok: false, error: '6-digit OTP and challenge token are required.' });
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

      const tables = await loadAllTables();
      const { matched } = resolveAccounts(phone10, tables);
      if (matched.length === 0) {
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

      return res.status(200).json({ ok: true, phone: phone10, pinSetupToken, accounts: matched });
    }

    // 5. SET-PIN (Persist 4-digit PIN permanently to Supabase DB)
    if (action === 'set-pin') {
      const newPin = String(req.body?.newPin || '').trim();
      const pinSetupToken = String(req.body?.pinSetupToken || '').trim();
      const currentPin = String(req.body?.currentPin || '').trim();

      if (!/^\d{4}$/.test(newPin)) {
        return res.status(400).json({ ok: false, error: 'Valid 4-digit numeric PIN is required.' });
      }
      if (newPin === '1234') {
        return res.status(400).json({ ok: false, error: 'Please choose a personal 4-digit PIN other than default 1234.' });
      }

      const tables = await loadAllTables();
      const matchUsers = tables.users.filter((u) => normalizeNepal10(u.phone) === phone10);
      const matchTrainers = tables.trainers.filter((t) => normalizeNepal10(t.phone) === phone10);
      const matchStudents = tables.students.filter((s) => normalizeNepal10(s.phone) === phone10);

      const authorizedByToken = pinSetupToken && verifyPinSetupToken(pinSetupToken, phone10);
      if (!authorizedByToken) {
        const validCurrent =
          /^\d{4}$/.test(currentPin) &&
          (matchUsers.some((u) => String(u.pin || '').trim() === currentPin) ||
            matchTrainers.some((t) => String(t.pin || '').trim() === currentPin) ||
            matchStudents.some((s) => String(s.pin || '').trim() === currentPin));
        if (!validCurrent) {
          return res.status(401).json({ ok: false, error: 'Current PIN is incorrect or OTP verification expired.' });
        }
      }

      const headers = {
        apikey: SUPABASE_KEY,
        Authorization: `Bearer ${SUPABASE_KEY}`,
        'Content-Type': 'application/json'
      };
      const updates = [
        ...matchUsers.map((u) =>
          fetch(`${SUPABASE_URL}/rest/v1/users?id=eq.${encodeURIComponent(u.id)}`, {
            method: 'PATCH',
            headers,
            body: JSON.stringify({ pin: newPin })
          })
        ),
        ...matchTrainers.map((t) =>
          fetch(`${SUPABASE_URL}/rest/v1/trainers?id=eq.${encodeURIComponent(t.id)}`, {
            method: 'PATCH',
            headers,
            body: JSON.stringify({ pin: newPin })
          })
        ),
        ...matchStudents.map((s) =>
          fetch(`${SUPABASE_URL}/rest/v1/students?id=eq.${encodeURIComponent(s.id)}`, {
            method: 'PATCH',
            headers,
            body: JSON.stringify({ pin: newPin })
          })
        )
      ];
      await Promise.all(updates);
      return res.status(200).json({ ok: true, phone: phone10, updatedCount: updates.length });
    }

    return res.status(400).json({ ok: false, error: `Unknown auth action: ${action}` });
  } catch (err) {
    return res.status(500).json({ ok: false, error: err.message || 'Auth server error' });
  }
}
