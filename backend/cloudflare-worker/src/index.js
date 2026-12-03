const GEMINI_UPSTREAM_ORIGIN = 'https://generativelanguage.googleapis.com';
const MAX_PAYLOAD_BYTES = 26 * 1024 * 1024;
const GENERATE_PATH_PATTERN =
  /^\/v1beta\/models\/([a-zA-Z0-9._-]+):generateContent$/;

function jsonResponse(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'no-store',
    },
  });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (request.method === 'GET' && url.pathname === '/health') {
      return jsonResponse({
        ok: true,
        service: 'medivault-ai-proxy',
        configured: Boolean(env.GEMINI_API_KEY && env.GEMINI_API_KEY.trim()),
      });
    }

    if (request.method !== 'POST') {
      return jsonResponse(
        { error: { message: 'Method not allowed. Use POST.' } },
        405,
      );
    }

    const apiKey = (env.GEMINI_API_KEY || '').trim();
    if (!apiKey) {
      return jsonResponse(
        {
          error: {
            message:
              'Server GEMINI_API_KEY secret is not configured on this Worker.',
          },
        },
        500,
      );
    }

    const match = url.pathname.match(GENERATE_PATH_PATTERN);
    const requestedModel = match
      ? match[1]
      : (env.ALLOWED_MODEL || 'gemini-3.5-flash-lite').trim();

    if (url.pathname !== '/' && !match) {
      return jsonResponse(
        { error: { message: 'Unsupported proxy endpoint path.' } },
        404,
      );
    }

    const contentLengthHeader = request.headers.get('content-length');
    if (contentLengthHeader) {
      const length = Number(contentLengthHeader);
      if (Number.isFinite(length) && length > MAX_PAYLOAD_BYTES) {
        return jsonResponse(
          { error: { message: 'Payload exceeds maximum allowed size.' } },
          413,
        );
      }
    }

    let rawBody;
    try {
      rawBody = await request.text();
    } catch {
      return jsonResponse(
        { error: { message: 'Unable to read request body.' } },
        400,
      );
    }

    if (!rawBody || rawBody.length > MAX_PAYLOAD_BYTES) {
      return jsonResponse(
        { error: { message: 'Invalid or oversized request payload.' } },
        400,
      );
    }

    let parsed;
    try {
      parsed = JSON.parse(rawBody);
    } catch {
      return jsonResponse(
        { error: { message: 'Request body must be valid JSON.' } },
        400,
      );
    }

    if (!parsed || !Array.isArray(parsed.contents) || parsed.contents.length === 0) {
      return jsonResponse(
        {
          error: {
            message: 'Missing required Gemini `contents` payload.',
          },
        },
        400,
      );
    }

    const upstreamUrl = `${GEMINI_UPSTREAM_ORIGIN}/v1beta/models/${encodeURIComponent(requestedModel)}:generateContent`;

    const upstreamResponse = await fetch(upstreamUrl, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-goog-api-key': apiKey,
      },
      body: rawBody,
    });

    const responseText = await upstreamResponse.text();
    return new Response(responseText, {
      status: upstreamResponse.status,
      headers: {
        'Content-Type':
          upstreamResponse.headers.get('Content-Type') ||
          'application/json; charset=utf-8',
        'Cache-Control': 'no-store',
      },
    });
  },
};
