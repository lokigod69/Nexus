import { NextRequest, NextResponse } from 'next/server';
import { createCapture, listCaptures } from '@/lib/db/queries';
import type {
  CaptureStatus,
  CreateCaptureResponse,
  EnrichStatus,
  ListCapturesResponse,
} from '@/types';

export const dynamic = 'force-dynamic';

const VALID_STATUSES: CaptureStatus[] = ['inbox', 'routed', 'delivered', 'archived'];
const VALID_ENRICH: Array<EnrichStatus | 'undigested'> = [
  'pending',
  'done',
  'failed',
  'skipped',
  'undigested',
];

/** Trimmed content that parses as a single http(s) URL (no whitespace) → url capture. */
function detectUrl(trimmed: string): string | null {
  if (/\s/.test(trimmed)) return null;
  try {
    const parsed = new URL(trimmed);
    if (parsed.protocol === 'http:' || parsed.protocol === 'https:') return trimmed;
  } catch {
    // not a URL
  }
  return null;
}

/** Also allow URL + optional note from iOS Share Extension (`note` field). */
function sourceFromUrl(url: string): string | null {
  try {
    return new URL(url).hostname.replace(/^www\./, '') || null;
  } catch {
    return null;
  }
}

/** POST /api/captures — instant create (no scraping/AI inline; harvest & enrich
 *  run separately so capture feels instant everywhere, including iOS Share Sheet). */
export async function POST(request: NextRequest) {
  try {
    const body = await request.json().catch(() => null);
    const rawContent = typeof body?.content === 'string' ? body.content : '';
    const note = typeof body?.note === 'string' ? body.note.trim() : '';
    const skipEnrich = body?.skipEnrich === true;
    const trimmed = rawContent.trim();
    if (!trimmed) {
      return NextResponse.json({ error: 'Content is required' }, { status: 400 });
    }

    const url = detectUrl(trimmed);
    // Preserve verbatim paste; only append optional iOS Share Sheet note if passed separately
    const storedContent = note ? `${rawContent}\n\n${note}` : rawContent;

    const rawProjects: string[] | undefined = Array.isArray(body?.projects)
      ? Array.from(
          new Set<string>(
            body.projects
              .filter((p: unknown): p is string => typeof p === 'string' && !!p.trim())
              .map((p: string) => p.trim())
          )
        )
      : undefined;

    const capture = await createCapture({
      kind: url ? 'url' : 'text',
      content: storedContent,
      url,
      source: url ? sourceFromUrl(url) : null,
      enrichStatus: skipEnrich ? 'skipped' : 'pending',
      projects: rawProjects && rawProjects.length > 0 ? rawProjects : undefined,
    });

    const response: CreateCaptureResponse = { capture };
    return NextResponse.json(response);
  } catch (error) {
    console.error('POST /api/captures failed:', error);
    return NextResponse.json({ error: 'Failed to create capture' }, { status: 500 });
  }
}

/** GET /api/captures?status=<CaptureStatus|all>&q=<text>&project=<slug>&tag=<tag>&enrichStatus=<status|undigested>&limit=50 */
export async function GET(request: NextRequest) {
  try {
    const { searchParams } = request.nextUrl;
    const statusParam = searchParams.get('status') || 'inbox';
    if (statusParam !== 'all' && !VALID_STATUSES.includes(statusParam as CaptureStatus)) {
      return NextResponse.json({ error: `Invalid status: ${statusParam}` }, { status: 400 });
    }

    const enrichParam = searchParams.get('enrichStatus') || undefined;
    if (
      enrichParam &&
      !VALID_ENRICH.includes(enrichParam as EnrichStatus | 'undigested')
    ) {
      return NextResponse.json(
        { error: `Invalid enrichStatus: ${enrichParam}` },
        { status: 400 }
      );
    }

    const limitParam = Number(searchParams.get('limit') || 50);
    const limit = Number.isFinite(limitParam)
      ? Math.min(Math.max(Math.floor(limitParam), 1), 250)
      : 50;

    const q = searchParams.get('q') || undefined;
    const project = searchParams.get('project') || undefined;
    const tag = searchParams.get('tag') || undefined;

    const captures = await listCaptures({
      status: statusParam as CaptureStatus | 'all',
      limit,
      q,
      project,
      tag,
      enrichStatus: enrichParam as EnrichStatus | 'undigested' | undefined,
    });
    const response: ListCapturesResponse = { captures };
    return NextResponse.json(response);
  } catch (error) {
    console.error('GET /api/captures failed:', error);
    return NextResponse.json({ error: 'Failed to list captures' }, { status: 500 });
  }
}
