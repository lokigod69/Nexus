import { NextRequest, NextResponse } from 'next/server';
import { getCapture, listProjects, updateCapture } from '@/lib/db/queries';
import { formatCaptureForAgent } from '@/lib/context/format';
import type { NoosphereResponse } from '@/types';

export const dynamic = 'force-dynamic';

type Params = { params: Promise<{ id: string }> };

/**
 * POST /api/captures/[id]/noosphere — one-tap handoff to Noosphere.
 * If NOOSPHERE_URL is configured, posts directly to `${NOOSPHERE_URL}/api/import/samantha`
 * (or NOOSPHERE_IMPORT_PATH) and stamps `meta.noosphereSentAt`.
 * Otherwise returns the clean structured payload + markdown so the UI can copy it gracefully.
 */
export async function POST(_request: NextRequest, { params }: Params) {
  try {
    const { id } = await params;
    const capture = await getCapture(id);
    if (!capture) {
      return NextResponse.json({ error: 'Capture not found' }, { status: 404 });
    }

    const projects = await listProjects();
    const projectNames = new Map(projects.map((p) => [p.slug, p.name]));
    const markdown = formatCaptureForAgent(capture, projectNames);

    const payload: NoosphereResponse['payload'] = {
      source: 'nexus',
      id: capture.id,
      title: capture.title || capture.content.slice(0, 80),
      url: capture.url,
      summary: capture.summary,
      takeaway: capture.takeaway,
      tags: capture.tags,
      content: capture.content,
      extract: capture.extract,
    };

    const baseUrl = process.env.NOOSPHERE_URL?.trim().replace(/\/+$/, '');
    const importPath = process.env.NOOSPHERE_IMPORT_PATH?.trim() || '/api/import/samantha';
    const endpoint = baseUrl ? `${baseUrl}${importPath}` : null;

    let sent = false;
    if (endpoint) {
      try {
        const headers: Record<string, string> = { 'content-type': 'application/json' };
        if (process.env.NOOSPHERE_TOKEN) {
          headers.authorization = `Bearer ${process.env.NOOSPHERE_TOKEN}`;
        }
        const res = await fetch(endpoint, {
          method: 'POST',
          headers,
          body: JSON.stringify({
            ...payload,
            transcript: markdown,
            topic: payload.title,
          }),
          signal: AbortSignal.timeout(8000),
        });
        if (res.ok) {
          sent = true;
          await updateCapture(id, {
            meta: {
              ...capture.meta,
              noosphereSentAt: Math.floor(Date.now() / 1000),
            },
          });
        }
      } catch (err) {
        console.warn('[noosphere] forward failed, returning clipboard fallback:', err);
      }
    }

    return NextResponse.json({
      sent,
      endpoint,
      markdown,
      payload,
    } satisfies NoosphereResponse);
  } catch (error) {
    console.error('POST /api/captures/[id]/noosphere failed:', error);
    return NextResponse.json({ error: 'Failed to prepare Noosphere handoff' }, { status: 500 });
  }
}
