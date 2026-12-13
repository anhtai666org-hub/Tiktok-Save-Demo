export default async function handler(request, response) {
  if (request.method !== 'GET') {
    response.setHeader('Allow', 'GET');
    return response.status(405).json({ error: 'Method not allowed' });
  }

  const rawUrl = request.query.url;
  if (typeof rawUrl !== 'string' || rawUrl.length > 2048) {
    return response.status(400).json({ error: 'A valid TikTok URL is required.' });
  }

  let videoUrl;
  try {
    videoUrl = new URL(rawUrl);
  } catch {
    return response.status(400).json({ error: 'Invalid URL.' });
  }

  const host = videoUrl.hostname.toLowerCase();
  if (
    videoUrl.protocol !== 'https:' ||
    !(host === 'tiktok.com' || host.endsWith('.tiktok.com'))
  ) {
    return response.status(400).json({ error: 'Only TikTok video URLs are supported.' });
  }

  try {
    const upstream = new URL('https://www.tikwm.com/api/');
    upstream.searchParams.set('url', videoUrl.toString());
    upstream.searchParams.set('hd', '1');

    const result = await fetch(upstream, {
      headers: { 'Accept': 'application/json' },
      signal: AbortSignal.timeout(20000),
    });

    const body = await result.text();
    response.setHeader('Content-Type', 'application/json; charset=utf-8');
    response.setHeader('Cache-Control', 'no-store');
    return response.status(result.status).send(body);
  } catch (error) {
    return response.status(502).json({
      error: 'The TikTok metadata provider is temporarily unavailable.',
    });
  }
}
