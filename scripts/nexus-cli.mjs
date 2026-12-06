#!/usr/bin/env node
// nexus-cli — Universal zero-dependency CLI for humans & AI agents
// (Claude Code, Antigravity, Codex, Samantha, shell scripts).
//
// Usage:
//   node scripts/nexus-cli.mjs recent [n]
//   node scripts/nexus-cli.mjs find <query> [--project slug] [--limit 10]
//   node scripts/nexus-cli.mjs drawer <project-slug> [--limit 15]
//   node scripts/nexus-cli.mjs get <id>
//   node scripts/nexus-cli.mjs capture <url-or-text> [--project slug] [--ai]
//   node scripts/nexus-cli.mjs dusty [days]
//   node scripts/nexus-cli.mjs sweep [--days 30] [--delete]
//
// Env: NEXUS_URL (default http://localhost:3001), NEXUS_TOKEN

const argv = process.argv.slice(2);
let urlOverride = '';
let tokenOverride = '';
let projectFlag = '';
let limitFlag = '';
let aiFlag = false;
let deleteFlag = false;
let daysFlag = '';
let jsonFlag = false;
const positional = [];

for (let i = 0; i < argv.length; i++) {
  const a = argv[i];
  if (a === '--url') urlOverride = argv[++i] || '';
  else if (a === '--token') tokenOverride = argv[++i] || '';
  else if (a === '--project' || a === '-p') projectFlag = argv[++i] || '';
  else if (a === '--limit' || a === '-n') limitFlag = argv[++i] || '';
  else if (a === '--days') daysFlag = argv[++i] || '';
  else if (a === '--ai') aiFlag = true;
  else if (a === '--delete') deleteFlag = true;
  else if (a === '--json') jsonFlag = true;
  else positional.push(a);
}

const BASE = (urlOverride || process.env.NEXUS_URL || 'http://localhost:3001').replace(/\/+$/, '');
const TOKEN = tokenOverride || process.env.NEXUS_TOKEN || '';
const cmd = positional[0] || 'help';

function headers(accept = 'application/json') {
  const h = { accept, 'content-type': 'application/json' };
  if (TOKEN) h['x-nexus-token'] = TOKEN;
  return h;
}

async function req(method, path, body, asText = false) {
  const res = await fetch(BASE + path, {
    method,
    headers: headers(asText ? 'text/markdown' : 'application/json'),
    body: body !== undefined ? JSON.stringify(body) : undefined,
  });
  if (!res.ok) {
    const errText = await res.text().catch(() => '');
    throw new Error(`${method} ${path} → ${res.status} ${errText.slice(0, 200)}`);
  }
  return asText ? res.text() : res.json();
}

async function main() {
  if (cmd === 'help' || cmd === '--help' || cmd === '-h') {
    console.log(`nexus — Universal Nexus v3 CLI (${BASE})

Commands:
  recent [n]                         Latest captures as clean agent-ready Markdown
  find <query> [--project slug]      Search captures (titles, summaries, tags, content)
  drawer <slug> [--limit n]          Read everything filed in a project drawer
  get <id>                           Fetch one capture's full dossier
  capture <text|url> [-p slug] [--ai] Save a capture (+ instant free harvest, or --ai)
  dusty [days]                       List untouched captures older than N days (default 30)
  sweep [--days 30] [--delete]       Archive (or --delete) dusty captures

Global flags: --url <base>  --token <pw>  --json`);
    return;
  }

  if (cmd === 'recent') {
    const n = Number(positional[1] || limitFlag || 10);
    const params = new URLSearchParams({ recent: String(n), format: jsonFlag ? 'json' : 'markdown' });
    if (projectFlag) params.set('project', projectFlag);
    const out = await req('GET', `/api/context?${params}`, undefined, !jsonFlag);
    console.log(jsonFlag ? JSON.stringify(out, null, 2) : out);
    return;
  }

  if (cmd === 'find' || cmd === 'search') {
    const q = positional.slice(1).join(' ').trim();
    if (!q) throw new Error('Usage: nexus find <query>');
    const params = new URLSearchParams({
      q,
      recent: String(Number(limitFlag || 12)),
      format: jsonFlag ? 'json' : 'markdown',
    });
    if (projectFlag) params.set('project', projectFlag);
    const out = await req('GET', `/api/context?${params}`, undefined, !jsonFlag);
    console.log(jsonFlag ? JSON.stringify(out, null, 2) : out);
    return;
  }

  if (cmd === 'drawer') {
    const slug = positional[1] || projectFlag;
    if (!slug) throw new Error('Usage: nexus drawer <project-slug>');
    const params = new URLSearchParams({
      project: slug,
      recent: String(Number(limitFlag || 20)),
      format: jsonFlag ? 'json' : 'markdown',
    });
    const out = await req('GET', `/api/context?${params}`, undefined, !jsonFlag);
    console.log(jsonFlag ? JSON.stringify(out, null, 2) : out);
    return;
  }

  if (cmd === 'get') {
    const id = positional[1];
    if (!id) throw new Error('Usage: nexus get <capture-id>');
    const params = new URLSearchParams({ ids: id, format: jsonFlag ? 'json' : 'markdown' });
    const out = await req('GET', `/api/context?${params}`, undefined, !jsonFlag);
    console.log(jsonFlag ? JSON.stringify(out, null, 2) : out);
    return;
  }

  if (cmd === 'capture' || cmd === 'add') {
    const content = positional.slice(1).join(' ').trim();
    if (!content) throw new Error('Usage: nexus capture <url-or-text>');
    const body = { content, skipEnrich: !aiFlag };
    if (projectFlag) body.projects = [projectFlag];
    const created = await req('POST', '/api/captures', body);
    const id = created?.capture?.id;
    let finalCapture = created?.capture;
    if (id) {
      const follow = await req('POST', `/api/captures/${id}/${aiFlag ? 'enrich' : 'harvest'}`);
      if (follow?.capture) finalCapture = follow.capture;
    }
    if (jsonFlag) {
      console.log(JSON.stringify(finalCapture, null, 2));
    } else {
      console.log(`Captured [${finalCapture.id}] ${finalCapture.title || content.slice(0, 60)}`);
      if (finalCapture.suggestedProject) {
        console.log(`Drawer: ${finalCapture.projects?.join(', ') || `suggested → ${finalCapture.suggestedProject}`}`);
      }
    }
    return;
  }

  if (cmd === 'dusty') {
    const days = Number(positional[1] || daysFlag || 30);
    const data = await req('GET', `/api/captures/sweep?days=${days}`);
    if (jsonFlag) {
      console.log(JSON.stringify(data, null, 2));
    } else {
      console.log(`Dusty captures (${data.days}d+ untouched): ${data.captures.length}`);
      for (const c of data.captures) {
        const d = new Date(c.createdAt * 1000).toISOString().slice(0, 10);
        console.log(`  [${c.id.slice(0, 6)}] ${d} · ${c.title || c.content.slice(0, 60)}`);
      }
    }
    return;
  }

  if (cmd === 'sweep') {
    const days = Number(daysFlag || 30);
    const action = deleteFlag ? 'delete' : 'archive';
    const data = await req('POST', '/api/captures/sweep', { action, olderThanDays: days });
    console.log(`Swept (${data.action}): ${data.affected} capture(s) older than ${days}d.`);
    return;
  }

  throw new Error(`Unknown command: ${cmd}. Run with --help.`);
}

main().catch((err) => {
  console.error(`nexus failed: ${err.message}`);
  process.exit(1);
});
