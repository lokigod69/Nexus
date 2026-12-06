'use client';

import { useMemo, useState } from 'react';
import { ArrowLeft, ArrowRight, Check, Copy, Sparkles, Wind } from 'lucide-react';
import toast from 'react-hot-toast';
import { GENERAL_PROJECT_SLUG, type Capture } from '@/types';
import { formatContextBundle } from '@/lib/context/format';
import { isCaptureDusty, useNexusStore } from '@/stores/nexusStore';
import { StreamRow } from './StreamRow';

interface DrawerSummary {
  slug: string;
  name: string;
  items: Capture[];
  kind: 'unsorted' | 'project' | 'general' | 'dusty';
  description?: string;
}

/**
 * The Cupboard — glossy refractive cabinet of project drawers + Dusty 30d+ drawer.
 * Features OpenRunde display headings, recessed top thumb-notch tabs, and 1-click
 * Copy Drawer Context for Samantha & coding agents.
 */
export function CupboardView() {
  const captures = useNexusStore((s) => s.captures);
  const projects = useNexusStore((s) => s.projects);
  const activeDrawer = useNexusStore((s) => s.activeDrawer);
  const setActiveDrawer = useNexusStore((s) => s.setActiveDrawer);
  const digesting = useNexusStore((s) => s.digesting);
  const digestBatch = useNexusStore((s) => s.digestBatch);
  const setSweepOpen = useNexusStore((s) => s.setSweepOpen);

  const [copiedDrawer, setCopiedDrawer] = useState(false);

  const projectMap = useMemo(
    () => new Map(projects.map((p) => [p.slug, p.name])),
    [projects]
  );

  const drawers = useMemo<DrawerSummary[]>(() => {
    const nowSec = Math.floor(Date.now() / 1000);
    const active = captures.filter((c) => c.status !== 'archived');
    const unsorted = active.filter((c) => c.status === 'inbox' && c.projects.length === 0);
    const dusty = active.filter((c) => isCaptureDusty(c, nowSec));

    const byProject = new Map<string, Capture[]>();
    for (const c of active) {
      const targets =
        c.projects.length > 0
          ? c.projects
          : c.suggestedProject && c.suggestedProject !== GENERAL_PROJECT_SLUG
            ? [c.suggestedProject]
            : [];
      for (const slug of targets) {
        const list = byProject.get(slug) || [];
        list.push(c);
        byProject.set(slug, list);
      }
    }

    const list: DrawerSummary[] = [
      {
        slug: 'unsorted',
        name: 'Unsorted',
        items: unsorted,
        kind: 'unsorted',
      },
    ];

    const projectDrawers: DrawerSummary[] = projects.map((p) => ({
      slug: p.slug,
      name: p.name,
      items: byProject.get(p.slug) || [],
      kind: 'project',
      description: p.description,
    }));

    const knownSlugs = new Set(projects.map((p) => p.slug));
    for (const [slug, items] of byProject.entries()) {
      if (slug === GENERAL_PROJECT_SLUG || knownSlugs.has(slug)) continue;
      projectDrawers.push({
        slug,
        name: slug
          .split('-')
          .map((w) => w.charAt(0).toUpperCase() + w.slice(1))
          .join(' '),
        items,
        kind: 'project',
      });
    }

    projectDrawers.sort((a, b) => b.items.length - a.items.length || a.name.localeCompare(b.name));
    list.push(...projectDrawers);

    const generalItems = active.filter(
      (c) =>
        c.projects.includes(GENERAL_PROJECT_SLUG) ||
        (c.projects.length === 0 && c.suggestedProject === GENERAL_PROJECT_SLUG)
    );
    list.push({
      slug: GENERAL_PROJECT_SLUG,
      name: 'General',
      items: generalItems,
      kind: 'general',
    });

    list.push({
      slug: 'dusty',
      name: 'Dusty · 30d+',
      items: dusty,
      kind: 'dusty',
    });

    return list;
  }, [captures, projects]);

  const selectedDrawer = activeDrawer
    ? drawers.find((d) => d.slug === activeDrawer) || null
    : null;

  const unsortedCount = drawers.find((d) => d.slug === 'unsorted')?.items.length ?? 0;
  const totalActive = captures.filter((c) => c.status !== 'archived').length;

  const handleCopyDrawerContext = async (drawer: DrawerSummary) => {
    const md = formatContextBundle(
      drawer.items.slice(0, 25),
      projects,
      `Nexus Drawer: ${drawer.name}`
    );
    try {
      await navigator.clipboard.writeText(md);
      setCopiedDrawer(true);
      setTimeout(() => setCopiedDrawer(false), 1800);
    } catch {
      toast.error('Clipboard unavailable');
    }
  };

  if (selectedDrawer) {
    return (
      <main className="mx-auto w-full max-w-[740px] px-4 pb-28 pt-8 sm:px-6 sm:pt-12">
        <div className="mx-auto max-w-[680px]">
          <button
            type="button"
            onClick={() => setActiveDrawer(null)}
            className="inline-flex items-center gap-1.5 text-[13px] font-medium text-ink-secondary hover:text-ink"
          >
            <ArrowLeft size={14} />
            The Cupboard
          </button>

          <div className="mt-4 flex flex-wrap items-end justify-between gap-4 border-b border-line pb-5">
            <div>
              <h1 className="font-display text-[30px] font-bold leading-tight tracking-[-0.03em] text-ink">
                {selectedDrawer.name}
              </h1>
              <p className="mt-1.5 font-mono text-[12px] text-ink-secondary">
                {selectedDrawer.items.length}{' '}
                {selectedDrawer.items.length === 1 ? 'capture' : 'captures'}
                {selectedDrawer.description ? ` · ${selectedDrawer.description}` : ''}
              </p>
            </div>

            <div className="flex items-center gap-2">
              {selectedDrawer.items.length > 0 && (
                <button
                  type="button"
                  onClick={() => void handleCopyDrawerContext(selectedDrawer)}
                  className="crystal-surface inline-flex h-9 items-center gap-1.5 rounded-full border border-line px-3.5 text-[12.5px] font-medium text-ink hover:border-line-strong"
                >
                  {copiedDrawer ? (
                    <Check size={13} className="text-accent" />
                  ) : (
                    <Copy size={13} />
                  )}
                  {copiedDrawer ? 'Copied context' : 'Copy drawer for Agent'}
                </button>
              )}

              {selectedDrawer.kind === 'unsorted' && selectedDrawer.items.length > 0 && (
                <button
                  type="button"
                  disabled={digesting}
                  onClick={() => void digestBatch()}
                  className="inline-flex h-9 items-center gap-1.5 rounded-full bg-accent px-4 text-[12.5px] font-semibold text-accent-ink hover:bg-accent-strong disabled:opacity-50"
                >
                  <Sparkles size={13} />
                  {digesting ? 'Tidying…' : 'Tidy batch'}
                </button>
              )}

              {selectedDrawer.kind === 'dusty' && selectedDrawer.items.length > 0 && (
                <button
                  type="button"
                  onClick={() => setSweepOpen(true)}
                  className="crystal-surface inline-flex h-9 items-center gap-1.5 rounded-full border border-line-strong px-3.5 text-[12.5px] font-medium text-ink hover:border-accent"
                >
                  <Wind size={13} />
                  Sweep dusty
                </button>
              )}
            </div>
          </div>

          {selectedDrawer.items.length === 0 ? (
            <div className="py-20 text-center text-[14.5px] text-ink-secondary">
              This drawer is empty.
            </div>
          ) : (
            <ul className="mt-5 space-y-2.5">
              {selectedDrawer.items.map((c) => (
                <StreamRow
                  key={c.id}
                  capture={c}
                  projects={projects}
                  projectMap={projectMap}
                  dustyMode={selectedDrawer.kind === 'dusty'}
                />
              ))}
            </ul>
          )}
        </div>
      </main>
    );
  }

  return (
    <main className="mx-auto w-full max-w-[1040px] px-4 pb-28 pt-9 sm:px-8 sm:pt-12">
      <div className="mb-8">
        <h1 className="font-display text-[36px] font-bold leading-none tracking-[-0.032em] text-ink">
          The Cupboard
        </h1>
        <p className="mt-2 font-mono text-[12.5px] text-ink-secondary">
          {drawers.length} drawers · {totalActive} captures · {unsortedCount} unsorted
        </p>
      </div>

      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
        {drawers.map((drawer) => {
          const isDusty = drawer.kind === 'dusty';
          const isUnsorted = drawer.kind === 'unsorted';
          const previewText =
            drawer.items.length > 0
              ? drawer.items
                  .slice(0, 3)
                  .map((c) => (c.title || c.content).trim().slice(0, 42))
                  .join(' · ')
              : isDusty
                ? 'Untouched captures older than 30 days settle here ready to sweep'
                : isUnsorted
                  ? 'Everything is filed cleanly in its drawer'
                  : drawer.description || 'Empty archival drawer';

          return (
            <div
              key={drawer.slug}
              role="button"
              tabIndex={0}
              onClick={() => {
                if (isDusty && drawer.items.length > 0) setSweepOpen(true);
                else setActiveDrawer(drawer.slug);
              }}
              onKeyDown={(e) => {
                if (e.key === 'Enter' || e.key === ' ') {
                  e.preventDefault();
                  if (isDusty && drawer.items.length > 0) setSweepOpen(true);
                  else setActiveDrawer(drawer.slug);
                }
              }}
              className={`drawer-card flex min-h-[168px] flex-col justify-between px-5 pb-5 pt-0 text-left ${
                isDusty ? '!bg-dusty' : ''
              }`}
            >
              <div className="flex justify-center">
                <span aria-hidden className="drawer-notch" />
              </div>

              <div className="mt-3 flex items-baseline justify-between gap-2">
                <h2 className="flex items-center gap-2 truncate font-display text-[19px] font-bold tracking-[-0.02em] text-ink">
                  {isUnsorted && (
                    <span
                      aria-hidden
                      className="inline-block h-2.5 w-2.5 shrink-0 rounded-full bg-accent"
                    />
                  )}
                  <span className="truncate">{drawer.name}</span>
                </h2>
                <span className="shrink-0 font-mono text-[12px] text-ink-muted">
                  {drawer.items.length}{' '}
                  {isUnsorted
                    ? 'waiting'
                    : isDusty
                      ? 'aged'
                      : drawer.items.length === 1
                        ? 'item'
                        : 'items'}
                </span>
              </div>

              <p className="mt-3 line-clamp-2 text-[13.5px] leading-relaxed text-ink-secondary">
                {previewText}
              </p>

              <div className="mt-4 flex items-center justify-between text-[12px]">
                {isUnsorted && drawer.items.length > 0 ? (
                  <button
                    type="button"
                    disabled={digesting}
                    onClick={(e) => {
                      e.stopPropagation();
                      void digestBatch();
                    }}
                    className="inline-flex items-center gap-1 font-semibold text-accent hover:underline"
                  >
                    {digesting ? 'Tidying…' : 'Tidy with Ollama / AI'}
                    <ArrowRight size={12} />
                  </button>
                ) : (
                  <span className="font-mono text-[11px] text-ink-muted">
                    {drawer.items.length > 0 ? 'open drawer →' : 'quiet'}
                  </span>
                )}
              </div>
            </div>
          );
        })}
      </div>

      {unsortedCount > 0 && (
        <div className="fixed bottom-6 right-6 z-30">
          <button
            type="button"
            disabled={digesting}
            onClick={() => void digestBatch()}
            className="glass-panel inline-flex h-10 items-center gap-2 rounded-full border border-line-strong px-4 text-[13px] font-semibold text-ink hover:border-accent disabled:opacity-50"
          >
            <Sparkles size={13} className="text-accent" />
            <span>
              {digesting
                ? 'Tidying cupboard…'
                : `Tidy ${unsortedCount} unsorted · Ollama / AI`}
            </span>
          </button>
        </div>
      )}
    </main>
  );
}
