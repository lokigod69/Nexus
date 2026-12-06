import { NextRequest, NextResponse } from 'next/server';
import {
  findPotentialDuplicate,
  listProjects,
  listUndigestedCaptures,
  routeCapture,
  updateCapture,
} from '@/lib/db/queries';
import { enrichCapture } from '@/lib/ai/enrich';
import { getModelById } from '@/lib/ai/provider';
import { harvestCapture } from '@/lib/harvest';
import type { Capture, DigestReport, DigestRequest, ScrapedContent } from '@/types';
import { GENERAL_PROJECT_SLUG } from '@/types';

export const dynamic = 'force-dynamic';
export const maxDuration = 60;

/**
 * POST /api/digest — batch "Tidy & Digest" over unsorted/un-digested captures.
 * Harvests any un-harvested items for free first, runs AI enrichment via
 * local Ollama or an on-demand cloud model, flags potential duplicates,
 * and returns a concise DigestReport.
 */
export async function POST(request: NextRequest) {
  try {
    let body: DigestRequest = {};
    try {
      const raw = await request.json();
      if (raw && typeof raw === 'object') body = raw as DigestRequest;
    } catch {
      // empty body → default batch of up to 8 undigested captures
    }

    const limit = Math.min(Math.max(Number(body.limit) || 8, 1), 20);
    const autoRoute = body.autoRoute === true;
    const targets = await listUndigestedCaptures(limit, body.ids);

    if (targets.length === 0) {
      const empty: DigestReport = {
        processed: 0,
        succeeded: 0,
        failed: 0,
        modelUsed: null,
        free: true,
        duplicatesFlagged: 0,
        byProject: {},
        summary: 'Everything is already tidy.',
        captures: [],
      };
      return NextResponse.json(empty);
    }

    const registry = await listProjects();
    const projectMap = new Map(registry.map((p) => [p.slug, p.name]));
    const registryInputs = registry.map((p) => ({
      slug: p.slug,
      name: p.name,
      description: p.description,
    }));

    let succeeded = 0;
    let failed = 0;
    let duplicatesFlagged = 0;
    let lastModelUsed: string | null = null;
    const byProject: Record<string, number> = {};
    const updatedCaptures: Capture[] = [];

    for (const capture of targets) {
      try {
        // Ensure zero-LLM harvest exists before asking AI
        let current = capture;
        let scraped: ScrapedContent | null = null;
        if (!current.meta?.harvestedAt) {
          const h = await harvestCapture(current, registry);
          scraped = h.scraped;
          const patched = await updateCapture(current.id, {
            title: current.title || h.title,
            summary: current.summary || h.summary,
            tags: current.tags.length > 0 ? current.tags : h.tags,
            extract: h.extract,
            author: h.author,
            ogImage: h.ogImage,
            meta: h.meta,
          });
          if (patched) current = patched;
        } else if (current.kind === 'url' && current.url && current.extract) {
          scraped = {
            title: current.title || current.url,
            content: current.extract,
            description: current.summary || undefined,
            url: current.url,
            author: current.author || undefined,
            ogImage: current.ogImage || undefined,
            meta: current.meta,
          };
        }

        const result = await enrichCapture(
          {
            kind: current.kind,
            content: current.content,
            url: current.url,
            scraped,
            projects: registryInputs,
          },
          body.modelId
        );

        lastModelUsed = result.modelUsed || body.modelId || lastModelUsed;

        const dupId = await findPotentialDuplicate({
          ...current,
          title: result.title,
        });
        if (dupId) duplicatesFlagged++;

        let updated = await updateCapture(current.id, {
          title: result.title,
          summary: result.summary || null,
          takeaway: result.takeaway || null,
          tags: result.tags,
          suggestedProject: result.suggestedProject,
          suggestedReason: result.suggestedReason || null,
          enrichStatus: 'done',
          meta: {
            ...current.meta,
            digestedBy: result.modelUsed || body.modelId || 'auto',
            digestedAt: Math.floor(Date.now() / 1000),
            ...(dupId ? { duplicateOf: dupId } : {}),
          },
        });

        if (
          autoRoute &&
          updated &&
          updated.status === 'inbox' &&
          result.suggestedProject &&
          result.suggestedProject !== GENERAL_PROJECT_SLUG
        ) {
          const routed = await routeCapture(updated.id, [result.suggestedProject]);
          if (routed) updated = routed;
        }

        const bucket = result.suggestedProject || GENERAL_PROJECT_SLUG;
        byProject[bucket] = (byProject[bucket] || 0) + 1;

        succeeded++;
        if (updated) updatedCaptures.push(updated);
      } catch (err) {
        console.warn(`[digest] capture ${capture.id} failed:`, err);
        failed++;
        const marked = await updateCapture(capture.id, { enrichStatus: 'failed' });
        if (marked) updatedCaptures.push(marked);
      }
    }

    const modelDef = lastModelUsed ? getModelById(lastModelUsed) : undefined;
    const free = modelDef ? modelDef.free : false;

    const projectSummaryBits = Object.entries(byProject)
      .sort((a, b) => b[1] - a[1])
      .slice(0, 3)
      .map(([slug, count]) => `${count} → ${projectMap.get(slug) || slug}`);

    const summaryParts = [
      `${succeeded} ${succeeded === 1 ? 'capture' : 'captures'} tidied`,
      free ? '0 cloud tokens' : modelDef?.name || 'AI digest',
      ...projectSummaryBits,
      duplicatesFlagged > 0
        ? `${duplicatesFlagged} ${duplicatesFlagged === 1 ? 'duplicate' : 'duplicates'} flagged`
        : '',
      failed > 0 ? `${failed} failed` : '',
    ].filter(Boolean);

    const report: DigestReport = {
      processed: targets.length,
      succeeded,
      failed,
      modelUsed: modelDef?.name || lastModelUsed,
      free,
      duplicatesFlagged,
      byProject,
      summary: summaryParts.join(' · '),
      captures: updatedCaptures,
    };

    return NextResponse.json(report);
  } catch (error) {
    console.error('POST /api/digest failed:', error);
    return NextResponse.json({ error: 'Failed to run digest' }, { status: 500 });
  }
}
