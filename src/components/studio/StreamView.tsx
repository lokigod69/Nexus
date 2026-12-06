'use client';

import { useMemo } from 'react';
import { AnimatePresence, motion, useReducedMotion } from 'motion/react';
import { Sparkles, Wind, X } from 'lucide-react';
import type { Capture } from '@/types';
import {
  isCaptureDusty,
  useNexusStore,
  type StreamFilter,
} from '@/stores/nexusStore';
import { useSkinStore } from '@/stores/skinStore';
import { CaptureBar } from './CaptureBar';
import { StreamRow } from './StreamRow';
import { spring } from '@/components/motion';

const FILTER_TABS: Array<{ id: StreamFilter; label: string }> = [
  { id: 'active', label: 'Active' },
  { id: 'inbox', label: 'Unsorted' },
  { id: 'routed', label: 'Routed' },
  { id: 'delivered', label: 'Delivered' },
  { id: 'archived', label: 'Archived' },
  { id: 'all', label: 'All' },
];

function dayGroupLabel(unixSec: number): string {
  const date = new Date(unixSec * 1000);
  const now = new Date();
  const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
  const startOfItem = new Date(date.getFullYear(), date.getMonth(), date.getDate()).getTime();
  const diffDays = Math.round((startOfToday - startOfItem) / 86400000);
  if (diffDays === 0) return 'TODAY';
  if (diffDays === 1) return 'YESTERDAY';
  return date
    .toLocaleDateString('en-US', { month: 'short', day: '2-digit' })
    .toUpperCase();
}

export function StreamView({ initialText = '' }: { initialText?: string }) {
  const reduced = useReducedMotion();
  const skin = useSkinStore((s) => s.skin);
  const captures = useNexusStore((s) => s.captures);
  const projects = useNexusStore((s) => s.projects);
  const loaded = useNexusStore((s) => s.loaded);
  const streamFilter = useNexusStore((s) => s.streamFilter);
  const setStreamFilter = useNexusStore((s) => s.setStreamFilter);
  const lastDigest = useNexusStore((s) => s.lastDigest);
  const dismissDigest = useNexusStore((s) => s.dismissDigest);
  const setSweepOpen = useNexusStore((s) => s.setSweepOpen);

  const projectMap = useMemo(
    () => new Map(projects.map((p) => [p.slug, p.name])),
    [projects]
  );

  const filtered = useMemo(() => {
    return captures.filter((c) => {
      if (streamFilter === 'all') return true;
      if (streamFilter === 'active') return c.status !== 'archived';
      return c.status === streamFilter;
    });
  }, [captures, streamFilter]);

  const { fresh, dusty } = useMemo(() => {
    const nowSec = Math.floor(Date.now() / 1000);
    const freshList: Capture[] = [];
    const dustyList: Capture[] = [];
    for (const c of filtered) {
      if (streamFilter === 'active' && isCaptureDusty(c, nowSec)) {
        dustyList.push(c);
      } else {
        freshList.push(c);
      }
    }
    return { fresh: freshList, dusty: dustyList };
  }, [filtered, streamFilter]);

  const isX = skin === 'x';

  const groups = useMemo(() => {
    const out: Array<{ label: string; items: Capture[] }> = [];
    const indexByLabel = new Map<string, number>();
    for (const item of fresh) {
      const label = dayGroupLabel(item.createdAt);
      const existingIdx = indexByLabel.get(label);
      if (existingIdx !== undefined) {
        out[existingIdx].items.push(item);
      } else {
        indexByLabel.set(label, out.length);
        out.push({ label, items: [item] });
      }
    }
    return out;
  }, [fresh]);

  // ---------------- X SIGNAL MODE: Bordered 640px X.com Feed Column ----------------
  if (isX) {
    return (
      <main className="mx-auto min-h-[calc(100dvh-57px)] w-full max-w-[640px] border-x border-line pb-24">
        <AnimatePresence>
          {lastDigest && (
            <motion.section
              initial={reduced ? { opacity: 0 } : { opacity: 0, y: -6 }}
              animate={reduced ? { opacity: 1 } : { opacity: 1, y: 0 }}
              exit={reduced ? { opacity: 0 } : { opacity: 0, y: -6 }}
              transition={reduced ? { duration: 0.14 } : spring}
              className="flex items-start justify-between gap-3 border-b border-line bg-accent/10 px-4 py-3"
            >
              <div className="text-[13.5px]">
                <span className="font-semibold text-accent">Digest</span>
                <span className="ml-2 text-ink">{lastDigest.summary}</span>
              </div>
              <button
                type="button"
                onClick={dismissDigest}
                aria-label="Dismiss digest"
                className="text-ink-muted hover:text-ink"
              >
                <X size={14} />
              </button>
            </motion.section>
          )}
        </AnimatePresence>

        <CaptureBar initialText={initialText} />

        {/* Sleek X-style sub-tabs */}
        <div className="flex items-center justify-between border-b border-line px-3 py-1.5">
          <div
            role="tablist"
            aria-label="Filter stream"
            className="flex min-w-0 flex-1 items-center gap-1 overflow-x-auto [scrollbar-width:none] [&::-webkit-scrollbar]:hidden"
          >
            {FILTER_TABS.map((tab) => {
              const active = streamFilter === tab.id;
              return (
                <button
                  key={tab.id}
                  type="button"
                  role="tab"
                  aria-selected={active}
                  onClick={() => setStreamFilter(tab.id)}
                  className={`shrink-0 rounded-full px-3 py-1 text-[12.5px] font-medium ${
                    active
                      ? 'bg-elevated text-ink'
                      : 'text-ink-muted hover:bg-elevated/50 hover:text-ink-secondary'
                  }`}
                >
                  {tab.label}
                </button>
              );
            })}
          </div>
          {loaded && (
            <span className="pl-2 font-mono text-[11px] text-ink-muted">{filtered.length}</span>
          )}
        </div>

        {!loaded ? (
          <div className="space-y-4 p-4">
            {[0, 1, 2].map((i) => (
              <div key={i} className="space-y-2 py-2">
                <div className="shimmer h-4 w-3/4" />
                <div className="shimmer h-3 w-1/3" />
              </div>
            ))}
          </div>
        ) : fresh.length === 0 && dusty.length === 0 ? (
          <div className="py-24 text-center text-[14.5px] text-ink-muted">
            Nothing here yet. Paste a link above — harvested instantly at 0 tokens.
          </div>
        ) : (
          <>
            <ul>
              {fresh.map((c) => (
                <StreamRow
                  key={c.id}
                  capture={c}
                  projects={projects}
                  projectMap={projectMap}
                />
              ))}
            </ul>
            {dusty.length > 0 && (
              <section aria-label="Dusty captures older than 30 days">
                <div className="flex items-center justify-between border-b border-line bg-dusty px-4 py-2">
                  <span className="font-mono text-[11px] tracking-[0.1em] text-ink-muted">
                    30d+ · DUSTY ({dusty.length})
                  </span>
                  <button
                    type="button"
                    onClick={() => setSweepOpen(true)}
                    className="inline-flex items-center gap-1 font-mono text-[11px] text-accent hover:underline"
                  >
                    <Wind size={11} />
                    Sweep
                  </button>
                </div>
                <ul>
                  {dusty.slice(0, 5).map((c) => (
                    <StreamRow
                      key={c.id}
                      capture={c}
                      projects={projects}
                      projectMap={projectMap}
                      dustyMode
                    />
                  ))}
                </ul>
              </section>
            )}
          </>
        )}
      </main>
    );
  }

  // ---------------- CRYSTAL GLOSS MODE (Liquid Prism / Velvet Pour / Porcelain) ----------------
  return (
    <main className="mx-auto w-full max-w-[740px] px-4 pb-28 pt-8 sm:px-6 sm:pt-11">
      <AnimatePresence>
        {lastDigest && (
          <motion.section
            initial={reduced ? { opacity: 0 } : { opacity: 0, y: -8 }}
            animate={reduced ? { opacity: 1 } : { opacity: 1, y: 0 }}
            exit={reduced ? { opacity: 0 } : { opacity: 0, y: -8 }}
            transition={reduced ? { duration: 0.14 } : spring}
            aria-label="Digest report"
            className="glass-panel mx-auto mb-6 max-w-[680px] overflow-hidden rounded-[20px] border border-line-strong"
          >
            <div className="h-[2px] w-full bg-gradient-to-r from-[#8cf0ff] via-[#c084fc] to-[#ff99d6]" />
            <div className="flex items-start justify-between gap-4 px-4 py-3.5">
              <div>
                <p className="flex items-center gap-2 text-[13px] font-semibold text-ink">
                  <Sparkles size={13} className="text-accent" />
                  <span>Digest</span>
                  {lastDigest.modelUsed && (
                    <span className="font-mono text-[12px] font-normal text-ink-muted">
                      · {lastDigest.modelUsed}
                    </span>
                  )}
                </p>
                <p className="mt-1 text-[13.5px] leading-relaxed text-ink-secondary">
                  {lastDigest.summary}
                </p>
              </div>
              <button
                type="button"
                onClick={dismissDigest}
                aria-label="Dismiss digest"
                className="flex h-7 w-7 shrink-0 items-center justify-center rounded-full text-ink-muted hover:bg-elevated hover:text-ink"
              >
                <X size={14} />
              </button>
            </div>
          </motion.section>
        )}
      </AnimatePresence>

      <CaptureBar initialText={initialText} />

      {/* Whisper-quiet frosted filter strip */}
      <div className="mx-auto mt-6 flex max-w-[680px] items-center justify-between gap-2 px-1">
        <div
          role="tablist"
          aria-label="Filter stream"
          style={{
            maskImage: 'linear-gradient(90deg, black 0%, black 88%, transparent 100%)',
            WebkitMaskImage: 'linear-gradient(90deg, black 0%, black 88%, transparent 100%)',
          }}
          className="flex min-w-0 flex-1 items-center gap-1 overflow-x-auto pr-5 [scrollbar-width:none] [&::-webkit-scrollbar]:hidden"
        >
          {FILTER_TABS.map((tab) => {
            const active = streamFilter === tab.id;
            return (
              <button
                key={tab.id}
                type="button"
                role="tab"
                aria-selected={active}
                onClick={() => setStreamFilter(tab.id)}
                className={`shrink-0 rounded-full px-3 py-1 text-[12px] font-medium transition-colors ${
                  active
                    ? 'crystal-surface border border-line-strong text-ink'
                    : 'text-ink-secondary/80 hover:bg-surface/60 hover:text-ink'
                }`}
              >
                {tab.label}
              </button>
            );
          })}
        </div>

        {loaded && (
          <span className="font-mono text-[11px] font-medium text-ink-secondary">
            {filtered.length}
          </span>
        )}
      </div>

      {/* Day-Grouped Crystal Glass Stream */}
      <div className="mx-auto mt-6 max-w-[680px]">
        {!loaded ? (
          <div className="space-y-3 px-2">
            {[0, 1, 2].map((i) => (
              <div key={i} className="crystal-surface space-y-2 rounded-[20px] border border-line p-4">
                <div className="shimmer h-4 w-3/4" />
                <div className="shimmer h-3 w-1/3" />
              </div>
            ))}
          </div>
        ) : fresh.length === 0 && dusty.length === 0 ? (
          <div className="crystal-surface flex flex-col items-center gap-3 rounded-[24px] border border-line py-20 text-center">
            <span aria-hidden className="h-2.5 w-2.5 rounded-full bg-accent" />
            <p className="max-w-[38ch] text-pretty text-[14.5px] leading-relaxed text-ink-secondary">
              {streamFilter === 'active'
                ? 'Still waters. Drop any X post, GitHub repo, or thought above — harvested instantly at zero cost.'
                : `Nothing in ${streamFilter} right now.`}
            </p>
          </div>
        ) : (
          <div className="space-y-7">
            {groups.map((group) => (
              <section key={group.label} aria-label={group.label}>
                <h2 className="mb-2.5 px-2 font-mono text-[11px] font-semibold tracking-[0.14em] text-ink-secondary">
                  {group.label}
                </h2>
                <ul className="space-y-2.5">
                  {group.items.map((c) => (
                    <StreamRow
                      key={c.id}
                      capture={c}
                      projects={projects}
                      projectMap={projectMap}
                    />
                  ))}
                </ul>
              </section>
            ))}

            {dusty.length > 0 && (
              <section aria-label="Dusty captures older than 30 days" className="pt-2">
                <div className="mb-2.5 flex items-center justify-between px-2">
                  <h2 className="font-mono text-[11px] font-semibold tracking-[0.12em] text-ink-secondary">
                    30d+ · DUSTY ({dusty.length})
                  </h2>
                  <button
                    type="button"
                    onClick={() => setSweepOpen(true)}
                    className="crystal-surface inline-flex items-center gap-1.5 rounded-full border border-line px-2.5 py-0.5 font-mono text-[11px] text-ink-secondary hover:border-line-strong hover:text-ink"
                  >
                    <Wind size={11} />
                    Sweep
                  </button>
                </div>
                <ul className="space-y-2">
                  {dusty.slice(0, 5).map((c) => (
                    <StreamRow
                      key={c.id}
                      capture={c}
                      projects={projects}
                      projectMap={projectMap}
                      dustyMode
                    />
                  ))}
                </ul>
              </section>
            )}
          </div>
        )}
      </div>
    </main>
  );
}
