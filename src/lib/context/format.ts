import type { BrainProject, Capture } from '@/types';

function isoDate(unixSec: number): string {
  return new Date(unixSec * 1000).toISOString().slice(0, 10);
}

/**
 * Format a single capture as a crisp, token-efficient Markdown dossier
 * for 1-click "Copy for Agent" (Claude Code, Antigravity, GPT, Samantha).
 */
export function formatCaptureForAgent(
  capture: Capture,
  projectNames?: Map<string, string>
): string {
  const title = capture.title || capture.content.slice(0, 80);
  const drawers = capture.projects.length
    ? capture.projects.map((s) => projectNames?.get(s) || s).join(', ')
    : capture.suggestedProject || 'unsorted';

  const metaBits = [
    capture.source || capture.kind,
    capture.author || '',
    capture.meta?.stars !== undefined ? `★ ${capture.meta.stars.toLocaleString('en-US')}` : '',
    capture.meta?.language || '',
    `captured ${isoDate(capture.createdAt)}`,
    `drawer: ${drawers}`,
  ].filter(Boolean);

  const lines: string[] = [
    `## ${title}`,
    `_${metaBits.join(' · ')}_`,
  ];

  if (capture.url) lines.push(`URL: ${capture.url}`);
  if (capture.tags.length > 0) lines.push(`Tags: ${capture.tags.map((t) => `#${t}`).join(' ')}`);
  if (capture.takeaway) lines.push('', `**Takeaway:** ${capture.takeaway}`);
  if (capture.summary) lines.push('', capture.summary);

  if (capture.kind === 'text') {
    lines.push('', '### Content', capture.content);
  } else if (capture.extract) {
    lines.push('', '### Extract', capture.extract.substring(0, 4000));
  }

  if (capture.meta?.embeddedUrls?.length) {
    lines.push(
      '',
      '### Linked URLs',
      ...capture.meta.embeddedUrls.map((u) => `- ${u}`)
    );
  }

  return lines.join('\n');
}

/**
 * Format a multi-capture bundle for Samantha's Context Drop API (`GET /api/context`)
 * or universal CLI/Agent queries.
 */
export function formatContextBundle(
  captures: Capture[],
  projects: BrainProject[] = [],
  label = 'Nexus Context Drop'
): string {
  const projectMap = new Map(projects.map((p) => [p.slug, p.name]));
  const header = [
    `# ${label}`,
    `Generated: ${new Date().toISOString()} · Items: ${captures.length}`,
    '',
  ];

  if (captures.length === 0) {
    return [...header, '_No matching captures found in Nexus._'].join('\n');
  }

  const blocks = captures.map((c) => formatCaptureForAgent(c, projectMap));
  return [...header, blocks.join('\n\n---\n\n')].join('\n');
}
