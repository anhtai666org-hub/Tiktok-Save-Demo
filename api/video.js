import { Readable } from 'node:stream';

const ALLOWED_HOSTS = [
  'tiktokcdn.com',
  'tiktokcdn-us.com',
  'tiktokcdn-eu.com',
  'tiktokv.com',
  'byteoversea.com',
  'ibytedtos.com',
  'tiktok.com',
];

function isAllowedHost(hostname) {
  const host = hostname.toLowerCase();
  return ALLOWED_HOSTS.some((domain) => host === domain || host.endsWith('.' + domain));
}

export default async function handler(request, response) {
  if (request.method !== 'GET' && request.method !== 'HEAD') {
    response.setHeader('Allow', 'GET, HEAD');
    return response.status(405).end('Method not allowed');
  }

  const rawUrl = request.query.url;
  if (typeof rawUrl !== 'string' || rawUrl.length > 4096) {
    return response.status(400).end('A valid video URL is required.');
  }

  let videoUrl;
  try {
    videoUrl = new URL(rawUrl);
  } catch {
    return response.status(400).end('Invalid video URL.');
  }

  if (videoUrl.protocol !== 'https:' || !isAllowedHost(videoUrl.hostname)) {
    return response.status(400).end('Unsupported video host.');
  }

  try {
    const headers = {
      'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/120 Safari/537.36',
      'Referer': 'https://www.tiktok.com/',
      'Accept': '*/*',
    };
    if (typeof request.headers.range === 'string') {
      headers.Range = request.headers.range;
    }

    const upstream = await fetch(videoUrl, {
      method: request.method,
      headers,
      redirect: 'follow',
      signal: AbortSignal.timeout(25000),
    });

    if (!upstream.ok && upstream.status !== 206) {
      return response.status(upstream.status).end('Video provider rejected the request.');
    }

    for (const name of ['content-type', 'content-length', 'content-range', 'accept-ranges', 'last-modified', 'etag']) {
      const value = upstream.headers.get(name);
      if (value) response.setHeader(name, value);
    }
    response.setHeader('Cache-Control', 'public, max-age=60, s-maxage=60');
    response.setHeader('Access-Control-Allow-Origin', '*');
    response.status(upstream.status);

    if (request.method === 'HEAD' || !upstream.body) {
      return response.end();
    }

    Readable.fromWeb(upstream.body).pipe(response);
  } catch (error) {
    if (!response.headersSent) {
      return response.status(502).end('Unable to retrieve the video stream.');
    }
    response.destroy(error);
  }
}
