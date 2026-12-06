import { NextRequest, NextResponse } from 'next/server';
import { getCapturesByIds, listCaptures, listProjects } from '@/lib/db/queries';
import { formatContextBundle } from '@/lib/context/format';
import type { CaptureStatus, ContextResponse } from '@/types';

export const dynamic = 'force-dynamic';

const VALID_STATUSES: Array<CaptureStatus | 'all'> = [
  'all',
  'inbox',
  'routed',
  'delivered',
  'archived',
];

/**
 * GET /api/context — Samantha Context Drop & Universal Agent Bridge.
 * Query params:
 *   q         keyword substring search
 *   project   project slug (matches routed OR suggested drawer)
 *   tag       tag slug
 *   status    all (default) | inbox | routed | delivered | archived
 *   recent    max items (default 10, max 50)
 *   ids       comma-separated explicit capture ids
 *   format    json (default) | markdown (returns text/markdown directly)
 */
export async function GET(request: NextRequest) {
  try {
    const { searchParams } = request.nextUrl;
    const idsParam = searchParams.get('ids')?.trim();
    const q = searchParams.get('q')?.trim() || undefined;
    const project = searchParams.get('project')?.trim() || undefined;
    const tag = searchParams.get('tag')?.trim() || undefined;
    const format = (searchParams.get('format') || 'json').toLowerCase();

    const statusRaw = (searchParams.get('status') || 'all') as CaptureStatus | 'all';
    const status = VALID_STATUSES.includes(statusRaw) ? statusRaw : 'all';

    const recentNum = Number(searchParams.get('recent') || searchParams.get('limit') || 10);
    const limit = Number.isFinite(recentNum)
      ? Math.min(Math.max(Math.floor(recentNum), 1), 50)
      : 10;

    const [captures, projects] = await Promise.all([
      idsParam
        ? getCapturesByIds(
            idsParam
              .split(',')
              .map((s) => s.trim())
              .filter(Boolean)
              .slice(0, 50)
          )
        : listCaptures({ status, limit, q, project, tag }),
      listProjects(),
    ]);

    const labelParts = [
      'Nexus Context Drop',
      project ? `Drawer: ${project}` : '',
      tag ? `#${tag}` : '',
      q ? `Query: "${q}"` : '',
    ].filter(Boolean);

    const markdown = formatContextBundle(captures, projects, labelParts.join(' · '));

    if (format === 'markdown' || format === 'md' || format === 'text') {
      return new NextResponse(markdown, {
        status: 200,
        headers: {
          'Content-Type': 'text/markdown; charset=utf-8',
          'Cache-Control': 'no-store',
        },
      });
    }

    const response: ContextResponse = {
      count: captures.length,
      generatedAt: new Date().toISOString(),
      markdown,
      captures,
    };
    return NextResponse.json(response);
  } catch (error) {
    console.error('GET /api/context failed:', error);
    return NextResponse.json({ error: 'Failed to build context drop' }, { status: 500 });
  }
}
