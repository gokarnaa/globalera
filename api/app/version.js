const GITHUB_REPO = process.env.GITHUB_REPO || 'gokarnaa/globalera';

function parseTag(tag = 'v1.0.0+1') {
  const clean = String(tag).replace(/^(android-)?v/i, '');
  if (clean.includes('+')) {
    const [version, code] = clean.split('+');
    return { version, versionCode: parseInt(code, 10) || 1 };
  }
  return { version: clean || '1.0.0', versionCode: 1 };
}

export default async function handler(req, res) {
  res.setHeader('Cache-Control', 'no-store');
  res.setHeader('Access-Control-Allow-Origin', '*');

  try {
    const headers = {
      Accept: 'application/vnd.github+json',
      'User-Agent': 'GlobalEraERP-OTA'
    };
    if (process.env.GITHUB_TOKEN) {
      headers.Authorization = `Bearer ${process.env.GITHUB_TOKEN}`;
    }

    const ghRes = await fetch(
      `https://api.github.com/repos/${GITHUB_REPO}/releases/latest`,
      { headers }
    );

    if (!ghRes.ok) {
      return res.status(200).json({
        version: '1.0.0',
        versionCode: 1,
        apkUrl: '',
        releaseNotes: 'Initial release pending CI publish.',
        mandatory: false
      });
    }

    const release = await ghRes.json();
    const { version, versionCode } = parseTag(release.tag_name);
    const apkAsset = (release.assets || []).find((a) =>
      String(a.name || '').toLowerCase().endsWith('.apk')
    );

    return res.status(200).json({
      version,
      versionCode,
      apkUrl: apkAsset?.browser_download_url || '',
      releaseNotes: release.body || 'New release with improvements & fixes.',
      mandatory: false,
      publishedAt: release.published_at || null
    });
  } catch (err) {
    return res.status(500).json({ error: err.message || 'OTA version lookup failed' });
  }
}
