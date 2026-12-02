// Static download mirror. Everything is served straight from the assets
// binding; APKs and archives get a long cache because their names are stable
// only per release, so the page is republished whenever they change.
export default {
  async fetch(request, env) {
    const response = await env.ASSETS.fetch(request);
    const headers = new Headers(response.headers);
    headers.set('X-Content-Type-Options', 'nosniff');
    headers.set('Referrer-Policy', 'strict-origin-when-cross-origin');
    const path = new URL(request.url).pathname;
    if (/\.(apk|zip)$/.test(path)) {
      headers.set('Content-Disposition', 'attachment');
      headers.set('Cache-Control', 'public, max-age=300');
    }
    return new Response(response.body, {
      status: response.status,
      statusText: response.statusText,
      headers,
    });
  },
};
