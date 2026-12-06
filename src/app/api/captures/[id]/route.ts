import { NextRequest, NextResponse } from 'next/server';
import {
  deleteCapture,
  getCapture,
  routeCapture,
  updateCapture,
  type CaptureUpdate,
} from '@/lib/db/queries';
import type { EnrichStatus, UpdateCaptureResponse } from '@/types';

export const dynamic = 'force-dynamic';

type Params = { params: Promise<{ id: string }> };

const VALID_ENRICH: EnrichStatus[] = ['pending', 'done', 'failed', 'skipped'];

export async function GET(_request: NextRequest, { params }: Params) {
  try {
    const { id } = await params;
    const capture = await getCapture(id);
    if (!capture) {
      return NextResponse.json({ error: 'Capture not found' }, { status: 404 });
    }
    return NextResponse.json({ capture });
  } catch (error) {
    console.error('GET /api/captures/[id] failed:', error);
    return NextResponse.json({ error: 'Failed to load capture' }, { status: 500 });
  }
}

/** PATCH /api/captures/[id] — route, archive, restore, edit, or local-Ollama worker writeback. */
export async function PATCH(request: NextRequest, { params }: Params) {
  try {
    const { id } = await params;
    const existing = await getCapture(id);
    if (!existing) {
      return NextResponse.json({ error: 'Capture not found' }, { status: 404 });
    }

    const body = await request.json().catch(() => null);
    if (!body || typeof body !== 'object') {
      return NextResponse.json({ error: 'Invalid request body' }, { status: 400 });
    }

    const patch: CaptureUpdate = {};

    let routeSlugs: string[] | undefined;
    if (body.projects !== undefined) {
      const raw: unknown = body.projects;
      if (
        !Array.isArray(raw) ||
        raw.some((p: unknown) => typeof p !== 'string' || !p.trim())
      ) {
        return NextResponse.json(
          { error: 'projects must be an array of non-empty slugs' },
          { status: 400 }
        );
      }
      const slugs = [...new Set((raw as string[]).map((p) => p.trim()))];
      if (slugs.length === 0) {
        return NextResponse.json(
          { error: 'projects must contain at least one slug' },
          { status: 400 }
        );
      }
      routeSlugs = slugs;
    }

    if (body.status !== undefined) {
      if (body.status !== 'inbox' && body.status !== 'archived') {
        return NextResponse.json(
          { error: "status must be 'inbox' or 'archived'" },
          { status: 400 }
        );
      }
      patch.status = body.status;
    }

    if (body.title !== undefined) {
      if (typeof body.title !== 'string') {
        return NextResponse.json({ error: 'title must be a string' }, { status: 400 });
      }
      patch.title = body.title;
    }

    if (body.summary !== undefined) {
      if (body.summary !== null && typeof body.summary !== 'string') {
        return NextResponse.json({ error: 'summary must be a string or null' }, { status: 400 });
      }
      patch.summary = body.summary;
    }

    if (body.takeaway !== undefined) {
      if (body.takeaway !== null && typeof body.takeaway !== 'string') {
        return NextResponse.json({ error: 'takeaway must be a string or null' }, { status: 400 });
      }
      patch.takeaway = body.takeaway;
    }

    if (body.tags !== undefined) {
      if (!Array.isArray(body.tags) || body.tags.some((t: unknown) => typeof t !== 'string')) {
        return NextResponse.json({ error: 'tags must be an array of strings' }, { status: 400 });
      }
      patch.tags = body.tags;
    }

    if (body.suggestedProject !== undefined) {
      if (body.suggestedProject !== null && typeof body.suggestedProject !== 'string') {
        return NextResponse.json({ error: 'suggestedProject must be a string or null' }, { status: 400 });
      }
      patch.suggestedProject = body.suggestedProject;
    }

    if (body.suggestedReason !== undefined) {
      if (body.suggestedReason !== null && typeof body.suggestedReason !== 'string') {
        return NextResponse.json({ error: 'suggestedReason must be a string or null' }, { status: 400 });
      }
      patch.suggestedReason = body.suggestedReason;
    }

    if (body.enrichStatus !== undefined) {
      if (!VALID_ENRICH.includes(body.enrichStatus as EnrichStatus)) {
        return NextResponse.json({ error: 'Invalid enrichStatus' }, { status: 400 });
      }
      patch.enrichStatus = body.enrichStatus as EnrichStatus;
    }

    if (body.author !== undefined && (body.author === null || typeof body.author === 'string')) {
      patch.author = body.author;
    }
    if (body.ogImage !== undefined && (body.ogImage === null || typeof body.ogImage === 'string')) {
      patch.ogImage = body.ogImage;
    }
    if (body.extract !== undefined && (body.extract === null || typeof body.extract === 'string')) {
      patch.extract = body.extract;
    }
    if (body.meta !== undefined && body.meta && typeof body.meta === 'object' && !Array.isArray(body.meta)) {
      patch.meta = { ...existing.meta, ...body.meta };
    }
    if (body.touch === true || body.status === 'inbox') {
      patch.touchedAt = Math.floor(Date.now() / 1000);
    }

    // Routing wins: sets projects + status 'routed' + routedAt + touchedAt.
    let capture;
    if (routeSlugs) {
      if (Object.keys(patch).length > 0) await updateCapture(id, patch);
      capture = await routeCapture(id, routeSlugs);
    } else {
      capture = await updateCapture(id, patch);
    }

    if (!capture) {
      return NextResponse.json({ error: 'Capture not found' }, { status: 404 });
    }
    const response: UpdateCaptureResponse = { capture };
    return NextResponse.json(response);
  } catch (error) {
    console.error('PATCH /api/captures/[id] failed:', error);
    return NextResponse.json({ error: 'Failed to update capture' }, { status: 500 });
  }
}

export async function DELETE(_request: NextRequest, { params }: Params) {
  try {
    const { id } = await params;
    const deleted = await deleteCapture(id);
    if (!deleted) {
      return NextResponse.json({ error: 'Capture not found' }, { status: 404 });
    }
    return NextResponse.json({ ok: true });
  } catch (error) {
    console.error('DELETE /api/captures/[id] failed:', error);
    return NextResponse.json({ error: 'Failed to delete capture' }, { status: 500 });
  }
}
