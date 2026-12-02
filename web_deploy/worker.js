// Static site worker for the Flutter web build. All routing is client-side
// (Navigator), so unknown paths fall back to index.html (configured with
// `spa: true` in the deployment manifest).
//
// The worker also stamps a few defensive response headers on every asset. They
// are deliberately conservative: no CSP, because Flutter's CanvasKit bundle is
// fetched from gstatic and evaluated at runtime, and no framing headers,
// because the game is meant to be embeddable in the editor preview panel.
const SECURITY_HEADERS = {
  'X-Content-Type-Options': 'nosniff',
  'Referrer-Policy': 'strict-origin-when-cross-origin',
  'Permissions-Policy': 'geolocation=(), microphone=(), camera=()',
};

export default {
  async fetch(request, env) {
    const response = await env.ASSETS.fetch(request);
    const headers = new Headers(response.headers);
    for (const [name, value] of Object.entries(SECURITY_HEADERS)) {
      headers.set(name, value);
    }
    return new Response(response.body, {
      status: response.status,
      statusText: response.statusText,
      headers,
    });
  },
};
