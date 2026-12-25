const GITHUB_REPO = process.env.GITHUB_REPO || 'gokarnaa/globalera';

export default async function handler(req, res) {
  res.setHeader('Cache-Control', 'no-store');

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
      return res.status(404).json({ error: 'No APK release published yet.' });
    }

    const release = await ghRes.json();
    const apkAsset = (release.assets || []).find((a) =>
      String(a.name || '').toLowerCase().endsWith('.apk')
    );

    if (!apkAsset?.browser_download_url) {
      return res.status(404).json({ error: 'Latest release does not contain an APK.' });
    }

    res.setHeader('Content-Type', 'application/vnd.android.package-archive');
    res.setHeader('Content-Disposition', `attachment; filename="${apkAsset.name}"`);
    return res.redirect(302, apkAsset.browser_download_url);
  } catch (err) {
    return res.status(500).json({ error: err.message || 'APK download redirect failed' });
  }
}
