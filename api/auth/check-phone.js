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

function isCustomPin(pin) {
  const p = String(pin || '').trim();
  return /^\d{4}$/.test(p) && p !== '1234';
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

    const headers = { apikey: SUPABASE_KEY, Authorization: `Bearer ${SUPABASE_KEY}` };
    const [usersRes, trainersRes, studentsRes] = await Promise.all([
      fetch(`${SUPABASE_URL}/rest/v1/users?select=id,name,phone,role,status,pin&limit=500`, { headers }),
      fetch(`${SUPABASE_URL}/rest/v1/trainers?select=id,name,phone,status,pin&limit=200`, { headers }),
      fetch(`${SUPABASE_URL}/rest/v1/students?select=id,name,phone,status,pin&limit=500`, { headers })
    ]);

    const [users, trainers, students] = await Promise.all([
      usersRes.ok ? usersRes.json() : [],
      trainersRes.ok ? trainersRes.json() : [],
      studentsRes.ok ? studentsRes.json() : []
    ]);

    const roles = new Set();
    let hasCustomPin = false;
    let count = 0;

    for (const u of Array.isArray(users) ? users : []) {
      if (String(u.status || 'Active').toLowerCase() !== 'active') continue;
      const role = String(u.role || '').toUpperCase();
      if (!['ADMIN', 'STAFF', 'TRAINER', 'STUDENT'].includes(role)) continue;
      if (normalizeNepal10(u.phone) === phone10) {
        roles.add(role);
        count++;
        if (isCustomPin(u.pin)) hasCustomPin = true;
      }
    }

    if (!roles.has('TRAINER')) {
      for (const t of Array.isArray(trainers) ? trainers : []) {
        if (String(t.status || 'Active').toLowerCase() !== 'active') continue;
        if (normalizeNepal10(t.phone) === phone10) {
          roles.add('TRAINER');
          count++;
          if (isCustomPin(t.pin)) hasCustomPin = true;
        }
      }
    }

    if (!roles.has('STUDENT')) {
      for (const s of Array.isArray(students) ? students : []) {
        if (normalizeNepal10(s.phone) === phone10) {
          roles.add('STUDENT');
          count++;
          if (isCustomPin(s.pin)) hasCustomPin = true;
        }
      }
    }

    if (count === 0) {
      return res.status(404).json({
        ok: false,
        error: 'This phone number is not registered in Global Era ERP. Please contact the institute office.'
      });
    }

    return res.status(200).json({
      ok: true,
      phone: phone10,
      hasCustomPin,
      accountCount: count,
      rolesFound: [...roles]
    });
  } catch (err) {
    return res.status(500).json({ ok: false, error: err.message || 'Check phone failed' });
  }
}
