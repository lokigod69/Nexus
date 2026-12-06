---
name: nexus
description: Query, search, and capture from the user's personal Nexus inbox and knowledge cupboard (Cloudflare Workers + D1). Use whenever the user says "I saved this on Nexus", "check my Nexus", "find the link/post/repo I captured", "pull my recent captures", or asks to save a note or link back to Nexus.
---

# Nexus — Personal Capture & Cupboard Bridge

Nexus (`https://nexus.laqy69.workers.dev`, Cloudflare Workers + D1) is the user's liquid-glass capture front-door for X posts, GitHub repositories, reading links, vocab walls, and quick thoughts.

## Quick Commands (Zero Dependencies)

Run the lightweight CLI shipped in `D:\CODING\Nexus\scripts\nexus-cli.mjs`. It reads `NEXUS_URL` and `NEXUS_TOKEN` from the environment (pass `--url https://nexus.laqy69.workers.dev` if `NEXUS_URL` still points elsewhere):

```bash
# Search captures (returns clean Markdown dossiers with URLs, GitHub stats, extracts, and takeaways)
node D:/CODING/Nexus/scripts/nexus-cli.mjs find "lighting"

# Pull the 10 most recent captures (great for "look at what I just dropped")
node D:/CODING/Nexus/scripts/nexus-cli.mjs recent 10

# Read everything filed inside a specific project drawer (e.g. animal-studio, samantha, nexus)
node D:/CODING/Nexus/scripts/nexus-cli.mjs drawer animal-studio

# Fetch a single capture's full dossier by id
node D:/CODING/Nexus/scripts/nexus-cli.mjs get <capture-id>

# Save a new link or thought into Nexus (free zero-LLM harvest by default; pass --ai to run AI digest)
node D:/CODING/Nexus/scripts/nexus-cli.mjs capture "https://github.com/owner/repo" --project animal-studio
```

## Direct HTTP Context Drop (For Samantha & Automated Tools)

```http
GET https://nexus.laqy69.workers.dev/api/context?q=shaders&recent=8&format=markdown
x-nexus-token: <NEXUS_TOKEN>
```

Supported query parameters: `q`, `project`, `tag`, `status` (`all` default), `recent` (1–50), `ids` (comma-separated), `format` (`markdown` or `json`).

## Local Ollama Batch Organizer (MacBook Pro / Mac mini)

Tidy unsorted captures for \$0 cloud tokens whenever local Ollama is running:

```bash
node D:/CODING/Nexus/scripts/nexus-digest.mjs --url https://nexus.laqy69.workers.dev --limit 20
```
