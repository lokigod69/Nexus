import type { EnrichInput, EnrichmentResult } from '@/types';
import { GENERAL_PROJECT_SLUG } from '@/types';
import { getAIProvider, getFallbackModelIds, getModelById } from './provider';
import { buildEnrichSystemPrompt, buildEnrichUserPrompt } from './prompts';

function kebab(value: string): string {
  return value
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
}

export function parseEnrichmentJson(raw: string): Record<string, unknown> {
  let text = raw
    .replace(/```json\s*/gi, '')
    .replace(/```\s*/g, '')
    .trim();

  const first = text.indexOf('{');
  const last = text.lastIndexOf('}');
  if (first === -1 || last === -1 || last <= first) {
    throw new Error(`No JSON object in AI response: ${raw.substring(0, 200)}`);
  }
  text = text.substring(first, last + 1);

  const parsed = JSON.parse(text);
  if (typeof parsed !== 'object' || parsed === null || Array.isArray(parsed)) {
    throw new Error('AI response JSON is not an object');
  }
  return parsed as Record<string, unknown>;
}

function asString(value: unknown, fallback = ''): string {
  return typeof value === 'string' ? value.trim() : fallback;
}

export function toEnrichmentResult(
  parsed: Record<string, unknown>,
  registrySlugs: string[],
  fallbackTitle: string,
  modelUsed?: string
): EnrichmentResult {
  const title = asString(parsed.title) || fallbackTitle;

  const rawTags = Array.isArray(parsed.tags) ? parsed.tags : [];
  const tags = [
    ...new Set(
      rawTags
        .filter((t): t is string => typeof t === 'string')
        .map(kebab)
        .filter((t) => t.length > 0)
    ),
  ].slice(0, 5);

  let suggestedProject = kebab(asString(parsed.suggestedProject, GENERAL_PROJECT_SLUG));
  if (
    suggestedProject !== GENERAL_PROJECT_SLUG &&
    !registrySlugs.includes(suggestedProject)
  ) {
    suggestedProject = GENERAL_PROJECT_SLUG;
  }

  return {
    title: title.substring(0, 200),
    summary: asString(parsed.summary),
    takeaway: asString(parsed.takeaway),
    tags,
    suggestedProject,
    suggestedReason: asString(parsed.suggestedReason),
    modelUsed,
  };
}

export async function enrichCapture(
  input: EnrichInput,
  preferredModelId?: string
): Promise<EnrichmentResult> {
  const system = buildEnrichSystemPrompt(input.projects);
  const user = buildEnrichUserPrompt(input);

  const fallbackTitle =
    input.scraped?.title || input.content.substring(0, 80) || input.url || 'Untitled capture';

  const chain =
    preferredModelId && getModelById(preferredModelId)
      ? [preferredModelId]
      : getFallbackModelIds();

  let lastError: unknown;
  for (const modelId of chain) {
    try {
      const provider = getAIProvider(modelId);
      const raw = await provider.complete(system, user);
      const parsed = parseEnrichmentJson(raw);
      return toEnrichmentResult(
        parsed,
        input.projects.map((p) => p.slug),
        fallbackTitle,
        modelId
      );
    } catch (error) {
      lastError = error;
      console.warn(`[enrich] model ${modelId} failed, trying next in chain:`, error);
    }
  }
  throw lastError ?? new Error('No AI model available for enrichment');
}
