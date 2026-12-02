// Download mirror for Rabbit's Journey.
//
// The APKs are far larger than the hosting per-asset limit, so this Worker
// streams them from the tagged GitHub release under the mirror's own origin.
// That gives testers a second, stable download URL even when GitHub itself is
// slow to reach. The source archive and checksums are small and are served
// straight from the assets binding.
const RELEASE =
  'https://github.com/hyperchainpro/Rabbit-s-Journey/releases/download/v1.2.0';

const APKS = new Set([
  '/rabbit-journey-arm64-v8a.apk',
  '/rabbit-journey-armeabi-v7a.apk',
  '/rabbit-journey-universal.apk',
]);

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (APKS.has(url.pathname)) {
      const name = url.pathname.slice(1);
      let upstream;
      try {
        upstream = await fetch(`${RELEASE}/${name}`, {
          method: request.method === 'HEAD' ? 'HEAD' : 'GET',
          headers: { 'User-Agent': 'RabbitJourneyMirror/1.0' },
          redirect: 'follow',
          cf: { cacheEverything: true, cacheTtl: 86400 },
        });
      } catch {
        return new Response('The mirror could not reach the release.', {
          status: 502,
        });
      }
      if (!upstream.ok) {
        return new Response(
          'This build is temporarily unavailable on the mirror. ' +
            'Use the GitHub release instead: https://github.com/hyperchainpro/Rabbit-s-Journey/releases/latest',
          { status: 502, headers: { 'Content-Type': 'text/plain; charset=utf-8' } },
        );
      }
      const headers = new Headers();
      headers.set('Content-Type', 'application/vnd.android.package-archive');
      headers.set('Content-Disposition', `attachment; filename="${name}"`);
      const length = upstream.headers.get('Content-Length');
      if (length) headers.set('Content-Length', length);
      headers.set('Cache-Control', 'public, max-age=3600');
      headers.set('X-Content-Type-Options', 'nosniff');
      return new Response(request.method === 'HEAD' ? null : upstream.body, {
        status: 200,
        headers,
      });
    }

    const response = await env.ASSETS.fetch(request);
    const headers = new Headers(response.headers);
    headers.set('X-Content-Type-Options', 'nosniff');
    headers.set('Referrer-Policy', 'strict-origin-when-cross-origin');
    return new Response(response.body, {
      status: response.status,
      statusText: response.statusText,
      headers,
    });
  },
};
