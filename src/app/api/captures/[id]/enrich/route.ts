import { NextRequest, NextResponse } from 'next/server';
import {
  findPotentialDuplicate,
  getCapture,
  listProjects,
  updateCapture,
} from '@/lib/db/queries';
import { enrichCapture } from '@/lib/ai/enrich';
import { scrape } from '@/lib/scraper';
import type { EnrichRequest, EnrichResponse, ScrapedContent } from '@/types';

export const dynamic = 'force-dynamic';
export const maxDuration = 60;

type Params = { params: Promise<{ id: string }> };

/** POST /api/captures/[id]/enrich — scrape (or reuse harvest) + one AI call.
 *  CONTRACT: never 500s on scrape/AI failure. Any failure resolves to
 *  enrichStatus 'failed' with a 200 — the capture stays routable. */
export async function POST(request: NextRequest, { params }: Params) {
  const { id } = await params;

  let modelId: string | undefined;
  try {
    const body = (await request.json()) as EnrichRequest;
    modelId = body?.modelId;
  } catch {
    // Empty body → auto fallback chain
  }

  try {
    const capture = await getCapture(id);
    if (!capture) {
      return NextResponse.json({ error: 'Capture not found' }, { status: 404 });
    }

    // 1. Reuse existing harvested extract if already scraped; otherwise scrape fresh.
    let scraped: ScrapedContent | null = null;
    if (capture.kind === 'url' && capture.url) {
      if (capture.extract && capture.meta?.harvestedAt) {
        scraped = {
          title: capture.title || capture.url,
          content: capture.extract,
          description: capture.summary || undefined,
          url: capture.url,
          author: capture.author || undefined,
          ogImage: capture.ogImage || undefined,
          meta: capture.meta,
        };
      } else {
        try {
          scraped = await scrape(capture.url);
        } catch (error) {
          console.warn(`[enrich] scrape failed for ${capture.url}:`, error);
        }
      }
    }

    const extract = scraped?.content
      ? scraped.content.substring(0, 8000)
      : capture.extract;

    // 2. One AI call against the current project registry.
    try {
      const registry = await listProjects();
      const result = await enrichCapture(
        {
          kind: capture.kind,
          content: capture.content,
          url: capture.url,
          scraped,
          projects: registry.map((p) => ({
            slug: p.slug,
            name: p.name,
            description: p.description,
          })),
        },
        modelId
      );

      const dupId = await findPotentialDuplicate({
        ...capture,
        title: result.title,
      });

      const updated = await updateCapture(id, {
        title: result.title,
        summary: result.summary || null,
        takeaway: result.takeaway || null,
        tags: result.tags,
        suggestedProject: result.suggestedProject,
        suggestedReason: result.suggestedReason || null,
        extract,
        author: scraped?.author || capture.author || null,
        ogImage: scraped?.ogImage || capture.ogImage || null,
        meta: {
          ...capture.meta,
          ...scraped?.meta,
          digestedBy: result.modelUsed || modelId || 'auto',
          digestedAt: Math.floor(Date.now() / 1000),
          ...(dupId ? { duplicateOf: dupId } : {}),
        },
        enrichStatus: 'done',
      });

      const response: EnrichResponse = { capture: updated! };
      return NextResponse.json(response);
    } catch (error) {
      console.error(`[enrich] AI enrichment failed for ${id}:`, error);
      const failed = await updateCapture(id, {
        enrichStatus: 'failed',
        ...(extract ? { extract } : {}),
      });
      const response: EnrichResponse = { capture: failed! };
      return NextResponse.json(response);
    }
  } catch (error) {
    console.error('POST /api/captures/[id]/enrich failed:', error);
    try {
      const failed = await updateCapture(id, { enrichStatus: 'failed' });
      if (failed) {
        return NextResponse.json({ capture: failed } satisfies EnrichResponse);
      }
    } catch {
      // fall through
    }
    return NextResponse.json({ error: 'Failed to enrich capture' }, { status: 500 });
  }
}
