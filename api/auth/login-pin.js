const SUPABASE_URL =
  process.env.VITE_SUPABASE_URL ||
  process.env.SUPABASE_URL ||
  'https://yycybsmwuixixfmocrcz.supabase.co';
const SUPABASE_KEY =
  process.env.VITE_SUPABASE_ANON_KEY ||
  process.env.SUPABASE_ANON_KEY ||
  'sb_publishable_e8g5bAQNbCGpuI3aC0P1SA_Lb02m1cO';

function normalizeNepal10(raw) {
  const digits = String(raw || '').replace(/\D/g, '');
  return digits.length > 10 ? digits.slice(-10) : digits;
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
    const pin = String(req.body?.pin || '').trim();
    if (phone10.length !== 10 || !/^\d{4}$/.test(pin)) {
      return res.status(400).json({
        ok: false,
        error: 'Valid 10-digit mobile number and 4-digit PIN are required.'
      });
    }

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

    const matched = [];
    const seenKey = new Set();

    for (const u of Array.isArray(users) ? users : []) {
      if (String(u.status || 'Active').toLowerCase() !== 'active') continue;
      const role = String(u.role || '').toUpperCase();
      if (!['ADMIN', 'STAFF', 'TRAINER', 'STUDENT'].includes(role)) continue;
      if (normalizeNepal10(u.phone) === phone10 && String(u.pin || '').trim() === pin) {
        const k = `${role}:${u.id}`;
        if (!seenKey.has(k)) {
          seenKey.add(k);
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
        if (normalizeNepal10(t.phone) === phone10 && String(t.pin || '').trim() === pin) {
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
        if (normalizeNepal10(s.phone) === phone10 && String(s.pin || '').trim() === pin) {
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

    if (matched.length === 0) {
      return res.status(401).json({
        ok: false,
        error: 'Incorrect 4-digit PIN. Please try again or tap "Forgot PIN (SMS OTP)".'
      });
    }

    return res.status(200).json({
      ok: true,
      phone: phone10,
      accounts: matched
    });
  } catch (err) {
    return res.status(500).json({ ok: false, error: err.message || 'PIN login failed' });
  }
}
