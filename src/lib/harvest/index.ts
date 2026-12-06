import type { BrainProject, Capture, CaptureMeta, ScrapedContent } from '@/types';
import { GENERAL_PROJECT_SLUG } from '@/types';
import { scrape } from '@/lib/scraper';

function kebab(value: string): string {
  return value
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
}

const DOMAIN_TAG_RULES: Array<[RegExp, string]> = [
  [/(?:x\.com|twitter\.com)/i, 'x-post'],
  [/github\.com/i, 'github'],
  [/arxiv\.org|huggingface\.co/i, 'research'],
  [/youtube\.com|youtu\.be/i, 'video'],
  [/apple\.com|developer\.apple\.com/i, 'apple-hig'],
  [/figma\.com|dribbble\.com|layers\.to/i, 'design'],
];

const KEYWORD_TAG_RULES: Array<[RegExp, string]> = [
  [/\b(shader|glsl|wgsl|webgl|pbr|lighting|raymarch|metal)\b/i, 'shaders'],
  [/\b(swift|swiftui|ios|xcode|share extension)\b/i, 'swift'],
  [/\b(ollama|llama|qwen|deepseek|local llm|gguf|mlx)\b/i, 'local-ai'],
  [/\b(voice|audio|spatial audio|tts|whisper|realtime)\b/i, 'audio'],
  [/\b(spring|motion|easing|animation|gesture|dither|bayer)\b/i, 'motion'],
  [/\b(agent|mcp|skill|prompt|claude|codex|cursor)\b/i, 'agents'],
  [/\b(rust|zig|c\+\+|wasm|unreal|unity|godot|netcode)\b/i, 'gamedev'],
  [/\b(turso|sqlite|nextjs|react|tailwind|typescript)\b/i, 'web-eng'],
];

const URL_RE = /https?:\/\/[^\s)>"']+/gi;

/** Detect multi-line vocab/glossary dumps so Nexus labels them cleanly (`lexicon`). */
function detectLexicon(text: string): { isLexicon: boolean; termCount: number } {
  const lines = text
    .split(/\r?\n/)
    .map((l) => l.trim())
    .filter(Boolean);
  if (lines.length >= 6) {
    const shortOrColonLines = lines.filter(
      (l) => l.length < 110 && (/^[-*•\d.]+\s/.test(l) || /[:—–-]/.test(l) || l.split(/\s+/).length <= 5)
    );
    if (shortOrColonLines.length >= Math.min(5, Math.ceil(lines.length * 0.55))) {
      return { isLexicon: true, termCount: lines.length };
    }
  }
  const commaTerms = text.split(',').map((s) => s.trim()).filter(Boolean);
  if (lines.length <= 2 && commaTerms.length >= 10 && commaTerms.every((t) => t.length < 40)) {
    return { isLexicon: true, termCount: commaTerms.length };
  }
  return { isLexicon: false, termCount: 0 };
}

/** Match text deterministically against synced project names/slugs/descriptions. */
function matchProjectDeterministically(
  haystack: string,
  projects: BrainProject[]
): { slug: string; reason: string } | null {
  if (projects.length === 0) return null;
  const lower = haystack.toLowerCase();

  let best: { slug: string; name: string; score: number; hit: string } | null = null;

  for (const p of projects) {
    const slugWord = p.slug.replace(/-/g, ' ');
    const nameLower = p.name.toLowerCase();

    // Strong direct mention of project name or slug
    if (nameLower.length >= 4 && lower.includes(nameLower)) {
      const score = 10 + nameLower.length * 0.1;
      if (!best || score > best.score) {
        best = { slug: p.slug, name: p.name, score, hit: p.name };
      }
      continue;
    }
    if (slugWord.length >= 4 && lower.includes(slugWord)) {
      const score = 9;
      if (!best || score > best.score) {
        best = { slug: p.slug, name: p.name, score, hit: p.slug };
      }
      continue;
    }

    // Secondary: distinctive keywords from project description (length >= 5)
    const descWords = (p.description || '')
      .toLowerCase()
      .split(/[^a-z0-9]+/)
      .filter((w) => w.length >= 5 && !STOPWORDS.has(w));
    const uniqueWords = [...new Set(descWords)];
    const hits = uniqueWords.filter((w) => lower.includes(w));
    if (hits.length >= 2) {
      const score = hits.length * 2;
      if (!best || score > best.score) {
        best = { slug: p.slug, name: p.name, score, hit: hits.slice(0, 2).join(', ') };
      }
    }
  }

  if (!best) return null;
  return {
    slug: best.slug,
    reason: `Matched ${best.name} (${best.hit})`,
  };
}

const STOPWORDS = new Set([
  'about', 'after', 'again', 'being', 'build', 'built', 'could', 'every',
  'first', 'from', 'great', 'layer', 'local', 'makes', 'other', 'personal',
  'project', 'right', 'second', 'should', 'simple', 'small', 'system',
  'their', 'there', 'these', 'thing', 'think', 'through', 'using', 'where',
  'which', 'while', 'would', 'brain', 'memory',
]);

export interface HarvestOutput {
  title: string;
  summary: string | null;
  tags: string[];
  suggestedProject: string | null;
  suggestedReason: string | null;
  extract: string | null;
  author: string | null;
  ogImage: string | null;
  meta: CaptureMeta;
  scraped: ScrapedContent | null;
}

/**
 * Deterministic, zero-LLM, $0.00 capture harvester.
 * Turns raw pasted URLs, X posts, GitHub links, and text/vocab walls into
 * clean, readable, searchable cards in <1 second without calling any LLM.
 */
export async function harvestCapture(
  capture: Capture,
  projects: BrainProject[]
): Promise<HarvestOutput> {
  const nowSec = Math.floor(Date.now() / 1000);
  let scraped: ScrapedContent | null = null;

  if (capture.kind === 'url' && capture.url) {
    try {
      scraped = await scrape(capture.url, { freeOnly: true });
    } catch (err) {
      console.warn(`[harvest] free scrape failed for ${capture.url}:`, err);
    }
  }

  // Derive clean title
  let title = capture.title || scraped?.title || '';
  if (!title) {
    const firstLine = capture.content
      .split(/\r?\n/)
      .map((l) => l.trim())
      .find(Boolean) || capture.content;
    title =
      firstLine.length > 92 ? `${firstLine.substring(0, 89).trimEnd()}…` : firstLine;
  }

  // Derive text-only analysis (lexicon detection, reading time, embedded URLs)
  const lexicon = capture.kind === 'text' ? detectLexicon(capture.content) : { isLexicon: false, termCount: 0 };
  const wordCount = (scraped?.content || capture.content).split(/\s+/).filter(Boolean).length;
  const readingMinutes = wordCount >= 180 ? Math.max(1, Math.round(wordCount / 220)) : undefined;

  const textUrls = capture.kind === 'text'
    ? [...new Set((capture.content.match(URL_RE) || []).map((u) => u.replace(/[.,;:!?]+$/, '')))].slice(0, 5)
    : [];

  const sourceType: CaptureMeta['sourceType'] =
    scraped?.meta?.sourceType ||
    (capture.kind === 'url'
      ? capture.source?.includes('x.com') || capture.source?.includes('twitter.com')
        ? 'x'
        : capture.source?.includes('github.com')
          ? 'github'
          : 'web'
      : lexicon.isLexicon
        ? 'lexicon'
        : 'note');

  // Build deterministic tags (capped at 5)
  const tagSet = new Set<string>(capture.tags || []);
  if (lexicon.isLexicon) tagSet.add('lexicon');
  if (scraped?.meta?.language) tagSet.add(kebab(scraped.meta.language));
  for (const t of scraped?.meta?.topics || []) {
    const k = kebab(t);
    if (k) tagSet.add(k);
  }
  const combinedText = [
    title,
    capture.url || '',
    capture.source || '',
    scraped?.description || '',
    capture.content.substring(0, 1200),
  ].join(' ');

  for (const [re, tag] of DOMAIN_TAG_RULES) {
    if (capture.url && re.test(capture.url)) tagSet.add(tag);
  }
  for (const [re, tag] of KEYWORD_TAG_RULES) {
    if (re.test(combinedText)) tagSet.add(tag);
  }
  const tags = [...tagSet].filter(Boolean).slice(0, 5);

  // Deterministic project hint (never overwrites an existing AI suggestion)
  const projectHint = matchProjectDeterministically(combinedText, projects);

  // Clean summary fallback from scraped description (never overwrites an AI summary)
  const cleanSummary =
    capture.summary ||
    scraped?.description?.trim() ||
    (lexicon.isLexicon
      ? `${lexicon.termCount} terms captured for reference and on-demand tutoring.`
      : null);

  const meta: CaptureMeta = {
    ...capture.meta,
    ...scraped?.meta,
    sourceType,
    harvestedAt: nowSec,
    ...(lexicon.isLexicon ? { termCount: lexicon.termCount } : {}),
    ...(readingMinutes ? { readingMinutes } : {}),
    ...(textUrls.length > 0 && !scraped?.meta?.embeddedUrls?.length
      ? { embeddedUrls: textUrls }
      : {}),
  };

  return {
    title: title.substring(0, 180),
    summary: cleanSummary,
    tags,
    suggestedProject: capture.suggestedProject || projectHint?.slug || GENERAL_PROJECT_SLUG,
    suggestedReason: capture.suggestedReason || projectHint?.reason || null,
    extract: scraped?.content ? scraped.content.substring(0, 8000) : capture.extract,
    author: scraped?.author || capture.author || null,
    ogImage: scraped?.ogImage || capture.ogImage || null,
    meta,
    scraped,
  };
}
