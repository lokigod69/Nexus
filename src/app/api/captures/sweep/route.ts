import { NextRequest, NextResponse } from 'next/server';
import { getDustyCaptures, sweepCaptures } from '@/lib/db/queries';
import type { SweepListResponse, SweepRequest, SweepResponse } from '@/types';

export const dynamic = 'force-dynamic';

/** GET /api/captures/sweep?days=30 — list untouched "dusty" captures. */
export async function GET(request: NextRequest) {
  try {
    const daysParam = Number(request.nextUrl.searchParams.get('days') || 30);
    const days = Number.isFinite(daysParam)
      ? Math.min(Math.max(Math.floor(daysParam), 1), 365)
      : 30;

    const captures = await getDustyCaptures(days);
    return NextResponse.json({ days, captures } satisfies SweepListResponse);
  } catch (error) {
    console.error('GET /api/captures/sweep failed:', error);
    return NextResponse.json({ error: 'Failed to inspect dusty captures' }, { status: 500 });
  }
}

/** POST /api/captures/sweep — archive or permanently delete stale captures. */
export async function POST(request: NextRequest) {
  try {
    const body = (await request.json().catch(() => null)) as SweepRequest | null;
    if (!body || (body.action !== 'archive' && body.action !== 'delete')) {
      return NextResponse.json(
        { error: "action must be 'archive' or 'delete'" },
        { status: 400 }
      );
    }

    const ids = Array.isArray(body.ids)
      ? body.ids.filter((id): id is string => typeof id === 'string' && !!id.trim())
      : undefined;
    const days =
      typeof body.olderThanDays === 'number' && Number.isFinite(body.olderThanDays)
        ? Math.min(Math.max(Math.floor(body.olderThanDays), 1), 365)
        : 30;

    const affected = await sweepCaptures(body.action, ids, days);
    return NextResponse.json({
      action: body.action,
      affected,
    } satisfies SweepResponse);
  } catch (error) {
    console.error('POST /api/captures/sweep failed:', error);
    return NextResponse.json({ error: 'Failed to sweep captures' }, { status: 500 });
  }
}
