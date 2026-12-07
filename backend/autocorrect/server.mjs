import { createServer } from 'node:http';
import { readFileSync } from 'node:fs';
import { complete } from './completion.mjs';
import { openQuota } from './quota.mjs';

const key = process.env.LLM_API_KEY_FILE
  ? readFileSync(process.env.LLM_API_KEY_FILE, 'utf8').trim()
  : process.env.LLM_API_KEY?.trim();
const endpoint = new URL(process.env.LLM_COMPLETION_URL ?? 'https://claudeapis.xyz/v1/chat/completions');
const model = process.env.LLM_MODEL;
const dailyLimit = Number(process.env.DAILY_LIMIT ?? 100);
if (!key || !model || endpoint.protocol !== 'https:' ||
    !Number.isSafeInteger(dailyLimit) || dailyLimit < 1) {
  throw new Error('Missing or invalid server configuration');
}

const quota = openQuota(process.env.QUOTA_DATABASE ?? './quota.sqlite', dailyLimit);
let activeRequests = 0;

function send(response, status, body, headers = {}) {
  response.writeHead(status, {
    'content-type': 'application/json; charset=utf-8',
    'cache-control': 'no-store',
    'x-content-type-options': 'nosniff',
    ...headers,
  });
  response.end(JSON.stringify(body));
}

async function readJson(request) {
  let size = 0;
  const chunks = [];
  for await (const chunk of request.iterator({ destroyOnReturn: false })) {
    size += chunk.length;
    if (size > 1024) return { status: 413 };
    chunks.push(chunk);
  }
  try {
    return { value: JSON.parse(Buffer.concat(chunks)) };
  } catch {
    // Report invalid input without logging its contents.
  }
  return { status: 400 };
}

const server = createServer({ requestTimeout: 10000, headersTimeout: 5000, keepAliveTimeout: 5000 }, async (request, response) => {
  if (request.method === 'GET' && request.url === '/healthz') {
    return send(response, 200, { status: 'ok', quotaMode: 'installation' });
  }
  const registering = request.url === '/v1/installations';
  if (request.method !== 'POST' || (!registering && request.url !== '/v1/autocorrect')) {
    return send(response, 404, { error: 'not_found' });
  }
  if (!/^application\/json(?:\s*;|$)/i.test(request.headers['content-type'] ?? '')) {
    return send(response, 415, { error: 'json_required' });
  }
  if (Number(request.headers['content-length']) > 1024) {
    return send(response, 413, { error: 'body_too_large' }, { connection: 'close' });
  }
  if (activeRequests >= 6) return send(response, 503, { error: 'busy' }, { 'retry-after': '3' });
  activeRequests++;
  try {
    const input = await readJson(request);
    if (input.status) {
      return send(response, input.status, { error: 'invalid_input' }, { connection: 'close' });
    }
    if (registering) {
      if (!input.value || typeof input.value !== 'object' ||
          Array.isArray(input.value) || Object.keys(input.value).length > 0) {
        return send(response, 400, { error: 'empty_object_required' });
      }
      return send(response, 201, { token: quota.createInstallation() });
    }

    const token = /^Bearer ([A-Za-z0-9_-]{43})$/.exec(request.headers.authorization ?? '')?.[1];
    if (!token || !quota.hasInstallation(token)) {
      return send(response, 401, { error: 'invalid_installation' });
    }
    const text = input.value?.text;
    if (typeof text !== 'string' || !/^[A-Z]{2,120}$/.test(text)) {
      return send(response, 400, { error: 'invalid_input' });
    }

    const retryAfter = quota.reserve(token);
    if (retryAfter) return send(response, 429, { error: 'rate_limit', retryAfter }, { 'retry-after': String(retryAfter) });

    try {
      return send(response, 200, await complete({ endpoint, key, model, text }));
    } catch (error) {
      console.warn('completion_failed', /^upstream_http_\d{3}$/.test(error.message) ? error.message : error.name);
      return send(response, 502, { error: 'completion_unavailable' });
    }
  } catch {
    if (!response.destroyed) send(response, 500, { error: 'service_unavailable' });
  } finally {
    activeRequests--;
  }
});

server.listen(Number(process.env.PORT ?? 8080), '0.0.0.0');
process.on('SIGTERM', () => server.close(() => quota.close()));
