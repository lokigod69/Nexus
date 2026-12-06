import { NextRequest, NextResponse } from 'next/server';
import {
  findPotentialDuplicate,
  getCapture,
  listProjects,
  updateCapture,
} from '@/lib/db/queries';
import { harvestCapture } from '@/lib/harvest';
import type { HarvestResponse } from '@/types';

export const dynamic = 'force-dynamic';
export const maxDuration = 30;

type Params = { params: Promise<{ id: string }> };

/**
 * POST /api/captures/[id]/harvest — deterministic, zero-LLM, $0.00 harvest.
 * Extracts FixTweet X posts (+ embedded GitHub links), GitHub REST API
 * stars/language/README, OpenGraph/Jina web metadata, lexicon detection,
 * and deterministic rule-based tags & project hints.
 *
 * Leaves `enrichStatus` untouched so Nexus knows the item can still be
 * AI-digested later via local Ollama or on-demand cloud model.
 */
export async function POST(_request: NextRequest, { params }: Params) {
  const { id } = await params;

  try {
    const capture = await getCapture(id);
    if (!capture) {
      return NextResponse.json({ error: 'Capture not found' }, { status: 404 });
    }

    const projects = await listProjects();
    const harvested = await harvestCapture(capture, projects);

    const dupId = await findPotentialDuplicate({
      ...capture,
      title: harvested.title,
    });
    if (dupId) {
      harvested.meta.duplicateOf = dupId;
    }

    const updated = await updateCapture(id, {
      title: capture.title || harvested.title,
      summary: capture.summary || harvested.summary,
      tags: capture.tags.length > 0 ? capture.tags : harvested.tags,
      suggestedProject: capture.suggestedProject || harvested.suggestedProject,
      suggestedReason: capture.suggestedReason || harvested.suggestedReason,
      extract: harvested.extract,
      author: harvested.author,
      ogImage: harvested.ogImage,
      meta: harvested.meta,
    });

    const response: HarvestResponse = {
      capture: updated || capture,
      harvested: true,
    };
    return NextResponse.json(response);
  } catch (error) {
    console.warn(`[harvest] failed gracefully for ${id}:`, error);
    const existing = await getCapture(id).catch(() => null);
    if (existing) {
      return NextResponse.json({
        capture: existing,
        harvested: false,
      } satisfies HarvestResponse);
    }
    return NextResponse.json({ error: 'Capture not found' }, { status: 404 });
  }
}
