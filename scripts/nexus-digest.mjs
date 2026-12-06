#!/usr/bin/env node
// nexus-digest — Free local Ollama batch digester for Nexus v3.
// Designed for a 64GB MacBook Pro / Mac mini: pulls un-digested captures from
// https://www.mynexus.lol, runs local Ollama ($0 cloud tokens, no tunnel needed),
// and PATCHes crisp titles, takeaways, tags, and Cupboard drawer suggestions back.
//
// Zero npm dependencies (Node >= 18).
//
// Usage:
//   node scripts/nexus-digest.mjs [--limit 15] [--model qwen3:32b] [--auto-route] [--dry-run]
//   node scripts/nexus-digest.mjs --url http://localhost:3001 --token <pw>
//
// Env:
//   NEXUS_URL        (default: http://localhost:3001; set to https://www.mynexus.lol for prod)
//   NEXUS_TOKEN      (matches NEXUS_PASSWORD on Vercel)
//   OLLAMA_BASE_URL  (default: http://localhost:11434)
//   OLLAMA_MODEL     (default: auto-detect preferred installed model, fallback qwen3:32b)

function parseArgs(argv) {
  const args = { limit: 15, autoRoute: false, dryRun: false };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--auto-route') args.autoRoute = true;
    else if (a === '--dry-run') args.dryRun = true;
    else if (a === '--url') args.url = argv[++i];
    else if (a === '--token') args.token = argv[++i];
    else if (a === '--model') args.model = argv[++i];
    else if (a === '--ollama-url') args.ollamaUrl = argv[++i];
    else if (a === '--limit') args.limit = Math.min(Math.max(Number(argv[++i]) || 15, 1), 50);
    else if (a === '--help' || a === '-h') {
      console.log(`nexus-digest — Local Ollama batch organizer for Nexus

Options:
  --url <base>        Nexus base URL (or env NEXUS_URL)
  --token <token>     Nexus password token (or env NEXUS_TOKEN)
  --ollama-url <url>  Ollama server URL (default http://localhost:11434)
  --model <name>      Ollama model name (default auto-detect or qwen3:32b)
  --limit <n>         Max captures per batch (default 15, max 50)
  --auto-route        Auto-route captures with a clear non-general project match
  --dry-run           Preview decisions without writing back to Nexus`);
      process.exit(0);
    }
  }
  return args;
}

const args = parseArgs(process.argv.slice(2));
const BASE = (args.url || process.env.NEXUS_URL || 'http://localhost:3001').replace(/\/+$/, '');
const TOKEN = args.token ?? process.env.NEXUS_TOKEN ?? '';
const OLLAMA_BASE = (args.ollamaUrl || process.env.OLLAMA_BASE_URL || 'http://localhost:11434')
  .replace(/\/v1\/?$/, '')
  .replace(/\/+$/, '');

function headers() {
  const h = { 'content-type': 'application/json' };
  if (TOKEN) h['x-nexus-token'] = TOKEN;
  return h;
}

async function nexusApi(method, path, body) {
  const res = await fetch(BASE + path, {
    method,
    headers: headers(),
    body: body !== undefined ? JSON.stringify(body) : undefined,
  });
  if (!res.ok) {
    let detail = '';
    try { detail = (await res.json())?.error || ''; } catch { /* ignore */ }
    throw new Error(`${method} ${path} → ${res.status}${detail ? ` (${detail})` : ''}`);
  }
  return res.json();
}

function kebab(value) {
  return String(value || '')
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
}

async function resolveOllamaModel() {
  if (args.model || process.env.OLLAMA_MODEL) {
    return args.model || process.env.OLLAMA_MODEL;
  }
  const res = await fetch(`${OLLAMA_BASE}/api/tags`);
  if (!res.ok) {
    throw new Error(`Could not reach local Ollama at ${OLLAMA_BASE} (HTTP ${res.status}). Is Ollama running?`);
  }
  const data = await res.json();
  const names = (data.models || []).map((m) => m.name).filter(Boolean);
  if (names.length === 0) {
    throw new Error(`Ollama is running at ${OLLAMA_BASE} but has no models pulled. Try: ollama pull qwen3:32b`);
  }
  const preferred = [/^qwen3/i, /^qwen2\.5/i, /^gemma3/i, /^llama3/i, /^deepseek/i, /^mistral/i];
  for (const re of preferred) {
    const hit = names.find((n) => re.test(n));
    if (hit) return hit;
  }
  return names[0];
}

function buildSystemPrompt(projects) {
  const list =
    projects.length > 0
      ? projects.map((p) => `- ${p.slug} — ${p.name}${p.description ? `: ${p.description}` : ''}`).join('\n')
      : '(registry is empty — suggest "general")';

  return `You are the local Ollama organizer for Nexus, a calm personal knowledge cupboard.
Given a captured link or thought, return ONLY a strict JSON object with no markdown fences and no extra text:
{
  "title": "Clear, plain descriptive title (max 80 chars, no clickbait)",
  "summary": "2 concise plain-language sentences explaining what this is",
  "takeaway": "1 sharp sentence: why it is worth keeping",
  "tags": ["2-to-5", "lowercase-kebab", "tags"],
  "suggestedProject": "exact slug from registry below, or 'general'",
  "suggestedReason": "1 short phrase explaining why it belongs in that drawer"
}

PROJECT DRAWERS (only valid slugs besides "general"):
${list}

Rules:
- Never invent a project slug not in the list above. Use "general" when unsure.
- Keep everything crisp, grounded, and concise. Return ONLY valid JSON.`;
}

function buildUserPrompt(capture) {
  const parts = [
    `Kind: ${capture.kind}`,
    capture.url ? `URL: ${capture.url}` : '',
    capture.author ? `Author: ${capture.author}` : '',
    capture.title ? `Harvested title: ${capture.title}` : '',
    `Original:\n${capture.content}`,
    capture.extract ? `Extracted content:\n${capture.extract.slice(0, 6000)}` : '',
  ].filter(Boolean);
  return parts.join('\n\n');
}

async function ollamaComplete(model, system, user) {
  const res = await fetch(`${OLLAMA_BASE}/api/chat`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({
      model,
      stream: false,
      format: 'json',
      options: { temperature: 0.2 },
      messages: [
        { role: 'system', content: system },
        { role: 'user', content: user },
      ],
    }),
  });
  if (!res.ok) {
    throw new Error(`Ollama /api/chat failed (${res.status}): ${await res.text()}`);
  }
  const data = await res.json();
  const raw = data?.message?.content || '';
  const cleaned = raw.replace(/<think>[\s\S]*?<\/think>/gi, '').replace(/```json\s*/gi, '').replace(/```\s*/g, '').trim();
  const first = cleaned.indexOf('{');
  const last = cleaned.lastIndexOf('}');
  if (first === -1 || last <= first) {
    throw new Error(`Ollama returned non-JSON: ${cleaned.slice(0, 160)}`);
  }
  return JSON.parse(cleaned.slice(first, last + 1));
}

async function main() {
  const model = await resolveOllamaModel();
  console.log(`nexus-digest → ${BASE} · Ollama (${model}) · 0 cloud tokens${args.dryRun ? ' [dry-run]' : ''}`);

  const [{ projects }, { captures }] = await Promise.all([
    nexusApi('GET', '/api/projects'),
    nexusApi('GET', `/api/captures?status=inbox&enrichStatus=undigested&limit=${args.limit}`),
  ]);

  if (!captures || captures.length === 0) {
    console.log('Inbox is already tidy — 0 un-digested captures.');
    return;
  }

  console.log(`Found ${captures.length} un-digested capture(s). Registry has ${projects.length} drawer(s).`);
  const validSlugs = new Set(projects.map((p) => p.slug));
  const systemPrompt = buildSystemPrompt(projects);

  let ok = 0;
  let failed = 0;

  for (const item of captures) {
    let current = item;
    // Ensure zero-LLM server harvest ran first if URL lacks extract
    if (!current.meta?.harvestedAt && !args.dryRun) {
      try {
        const harvested = await nexusApi('POST', `/api/captures/${current.id}/harvest`);
        if (harvested?.capture) current = harvested.capture;
      } catch {
        // non-fatal
      }
    }

    const label = (current.title || current.content).slice(0, 56).replace(/\s+/g, ' ');
    process.stdout.write(`  tidying [${current.id.slice(0, 6)}] ${label}… `);

    try {
      const parsed = await ollamaComplete(model, systemPrompt, buildUserPrompt(current));
      let slug = kebab(parsed.suggestedProject || 'general');
      if (slug !== 'general' && !validSlugs.has(slug)) slug = 'general';

      const tags = [...new Set((Array.isArray(parsed.tags) ? parsed.tags : []).map(kebab).filter(Boolean))].slice(0, 5);
      const title = String(parsed.title || current.title || current.content.slice(0, 80)).trim().slice(0, 180);
      const summary = String(parsed.summary || '').trim() || null;
      const takeaway = String(parsed.takeaway || '').trim() || null;
      const suggestedReason = String(parsed.suggestedReason || '').trim() || null;

      if (args.dryRun) {
        console.log(`→ [${slug}] "${title}" (${tags.join(', ')})`);
        ok++;
        continue;
      }

      const patchBody = {
        title,
        summary,
        takeaway,
        tags,
        suggestedProject: slug,
        suggestedReason,
        enrichStatus: 'done',
        meta: {
          digestedBy: `ollama:${model}`,
          digestedAt: Math.floor(Date.now() / 1000),
        },
      };
      if (args.autoRoute && slug !== 'general') {
        patchBody.projects = [slug];
      }

      await nexusApi('PATCH', `/api/captures/${current.id}`, patchBody);
      console.log(`done → ${slug}${args.autoRoute && slug !== 'general' ? ' (routed)' : ''}`);
      ok++;
    } catch (err) {
      console.log(`failed (${err.message})`);
      failed++;
    }
  }

  console.log(`\nDigest complete: ${ok} tidied, ${failed} failed · 0 cloud tokens spent.`);
}

main().catch((err) => {
  console.error(`nexus-digest failed: ${err.message}`);
  process.exit(1);
});
