'use client';

import { useState } from 'react';
import { AnimatePresence, motion, useReducedMotion } from 'motion/react';
import {
  Archive,
  Check,
  Copy,
  ExternalLink,
  FolderArchive,
  RotateCcw,
  Send,
  Sparkles,
  Trash2,
  Wand2,
} from 'lucide-react';
import toast from 'react-hot-toast';
import type { BrainProject, Capture } from '@/types';
import { GENERAL_PROJECT_SLUG } from '@/types';
import { formatCaptureForAgent } from '@/lib/context/format';
import { useNexusStore, isCaptureDusty } from '@/stores/nexusStore';
import { useSkinStore } from '@/stores/skinStore';
import * as api from '@/stores/api';
import { SourceGlyph } from './SourceGlyph';
import { DrawerPopover } from './DrawerPopover';
import { spring } from '@/components/motion';

function relativeShort(unixSec: number): string {
  const diff = Math.max(0, Math.floor(Date.now() / 1000) - unixSec);
  if (diff < 60) return 'now';
  if (diff < 3600) return `${Math.floor(diff / 60)}m`;
  if (diff < 86400) return `${Math.floor(diff / 3600)}h`;
  const days = Math.floor(diff / 86400);
  if (days === 1) return 'Yesterday';
  if (days < 30) return `${days}d`;
  return `${Math.floor(days / 30)}mo`;
}

function formatStars(n: number): string {
  if (n >= 1000) return `${(n / 1000).toFixed(n >= 10000 ? 0 : 1)}k`;
  return String(n);
}

const LANG_COLORS: Record<string, string> = {
  Rust: '#dea584',
  TypeScript: '#3178c6',
  JavaScript: '#f1e05a',
  Swift: '#f05138',
  Python: '#3572a5',
  Go: '#00add8',
  GLSL: '#5686a5',
};

interface StreamRowProps {
  capture: Capture;
  projects: BrainProject[];
  projectMap: Map<string, string>;
  dustyMode?: boolean;
}

/**
 * Dual-mode Stream Row:
 * - Liquid Prism / Velvet Pour / Porcelain: floating glossy crystal-glass card with
 *   whisper-quiet resting layout + 4-glyph progressive-disclosure hover rail.
 * - X Signal: authentic X.com feed post with circular left avatar, handle + timestamp +
 *   drawer badge, crisp 2-line preview, bordered GitHub repo card, and X-style bottom action rail.
 */
export function StreamRow({
  capture,
  projects,
  projectMap,
  dustyMode = false,
}: StreamRowProps) {
  const reduced = useReducedMotion();
  const skin = useSkinStore((s) => s.skin);
  const selectedId = useNexusStore((s) => s.selectedId);
  const setSelectedId = useNexusStore((s) => s.setSelectedId);
  const harvesting = useNexusStore((s) => !!s.harvestingIds[capture.id]);
  const enriching = useNexusStore((s) => !!s.enrichingIds[capture.id]);
  const enrich = useNexusStore((s) => s.enrich);
  const route = useNexusStore((s) => s.route);
  const archive = useNexusStore((s) => s.archive);
  const restore = useNexusStore((s) => s.restore);
  const remove = useNexusStore((s) => s.remove);

  const [copied, setCopied] = useState(false);
  const [drawerOpen, setDrawerOpen] = useState(false);
  const [confirmDelete, setConfirmDelete] = useState(false);
  const [sendingNoosphere, setSendingNoosphere] = useState(false);

  const expanded = selectedId === capture.id;
  const dusty = dustyMode || isCaptureDusty(capture);
  const isX = skin === 'x';

  const displayTitle =
    capture.title ||
    capture.content
      .split(/\r?\n/)
      .map((l) => l.trim())
      .find(Boolean)
      ?.slice(0, 100) ||
    capture.url ||
    'Untitled capture';

  const activeDrawerSlugs =
    capture.projects.length > 0
      ? capture.projects
      : capture.suggestedProject
        ? [capture.suggestedProject]
        : [];
  const isConfirmedDrawer = capture.projects.length > 0;
  const primaryDrawerLabel =
    activeDrawerSlugs.length > 0
      ? activeDrawerSlugs
          .map((s) => (s === GENERAL_PROJECT_SLUG ? 'General' : projectMap.get(s) || s))
          .slice(0, 2)
          .join(', ')
      : null;

  const metaParts: string[] = [];
  if (capture.source) {
    metaParts.push(capture.source);
  } else if (capture.meta?.sourceType === 'lexicon') {
    metaParts.push('note', 'lexicon');
  } else {
    metaParts.push('note');
  }
  if (capture.meta?.stars !== undefined) {
    metaParts.push(`★ ${formatStars(capture.meta.stars)}`);
  }
  if (capture.meta?.language) {
    metaParts.push(capture.meta.language);
  }
  if (capture.meta?.handle && !capture.meta?.stars) {
    metaParts.push(capture.meta.handle);
  }
  if (capture.meta?.termCount) {
    metaParts.push(`${capture.meta.termCount} terms`);
  }
  metaParts.push(relativeShort(capture.createdAt));

  const handleCopyForAgent = async (e: React.MouseEvent) => {
    e.stopPropagation();
    const md = formatCaptureForAgent(capture, projectMap);
    try {
      await navigator.clipboard.writeText(md);
      setCopied(true);
      setTimeout(() => setCopied(false), 1600);
    } catch {
      toast.error('Clipboard permission unavailable');
    }
  };

  const handleNoosphere = async (e: React.MouseEvent) => {
    e.stopPropagation();
    setSendingNoosphere(true);
    try {
      const res = await api.sendToNoosphere(capture.id);
      if (res.sent) {
        toast.success('Sent to Noosphere');
      } else {
        await navigator.clipboard.writeText(res.markdown).catch(() => {});
        toast('Copied Noosphere dossier (set NOOSPHERE_URL for direct push)', {
          icon: '✦',
        });
      }
    } catch (err) {
      toast.error(err instanceof Error ? err.message : 'Noosphere handoff failed');
    } finally {
      setSendingNoosphere(false);
    }
  };

  const handleDeleteClick = (e: React.MouseEvent) => {
    e.stopPropagation();
    if (!confirmDelete) {
      setConfirmDelete(true);
      setTimeout(() => setConfirmDelete(false), 2600);
      return;
    }
    void remove(capture.id);
  };

  // ---------------- X SIGNAL MODE (Pure OLED X.com Timeline Post) ----------------
  if (isX) {
    const xHandle =
      capture.meta?.repoFullName ||
      capture.meta?.handle ||
      capture.author ||
      (capture.meta?.sourceType === 'lexicon' ? 'Glossary' : capture.source || 'Note');
    const isGitHub = capture.meta?.sourceType === 'github' || !!capture.meta?.repoFullName;

    return (
      <li
        id={`capture-${capture.id}`}
        data-active={expanded || drawerOpen ? 'true' : 'false'}
        onClick={() => setSelectedId(expanded ? null : capture.id)}
        className={`stream-row relative cursor-pointer px-4 py-3.5 ${
          dusty ? 'opacity-55 hover:opacity-100' : ''
        }`}
      >
        <div className="flex items-start gap-3">
          {/* Circular left avatar / source badge */}
          <div className="mt-0.5 flex h-10 w-10 shrink-0 items-center justify-center rounded-full bg-elevated text-ink ring-1 ring-line">
            <SourceGlyph capture={capture} size={18} className="text-ink" />
          </div>

          <div className="min-w-0 flex-1">
            {/* Post header line: bold handle · stats · time · Drawer chip */}
            <div className="flex flex-wrap items-center gap-x-1.5 gap-y-1 text-[14px]">
              <span className="font-bold text-ink">{xHandle}</span>
              {capture.meta?.stars !== undefined && (
                <span className="font-mono text-[12.5px] text-ink-muted">
                  · ★ {formatStars(capture.meta.stars)}
                </span>
              )}
              {capture.meta?.termCount && (
                <span className="font-mono text-[12.5px] text-ink-muted">
                  · {capture.meta.termCount} terms
                </span>
              )}
              <span className="text-[13px] text-ink-muted">
                · {relativeShort(capture.createdAt)}
              </span>
              {primaryDrawerLabel && (
                <span className="ml-0.5 rounded-full border border-line px-2 py-0.5 text-[11px] font-medium text-ink-secondary">
                  {primaryDrawerLabel}
                </span>
              )}
            </div>

            {/* Body: GitHub embedded card OR crisp X post copy */}
            {isGitHub ? (
              <div className="mt-2 rounded-2xl border border-line bg-[#08090c] px-3.5 py-3">
                <p className="font-semibold text-[14.5px] text-ink">{displayTitle}</p>
                {(capture.takeaway || capture.summary) && (
                  <p className="mt-1 line-clamp-2 text-[13.5px] leading-snug text-ink-secondary">
                    {capture.takeaway || capture.summary}
                  </p>
                )}
                {capture.meta?.language && (
                  <p className="mt-2 flex items-center gap-1.5 text-[12px] text-ink-muted">
                    <span
                      className="inline-block h-2.5 w-2.5 rounded-full"
                      style={{
                        backgroundColor: LANG_COLORS[capture.meta.language] || '#1d9bf0',
                      }}
                    />
                    {capture.meta.language}
                  </p>
                )}
              </div>
            ) : (
              <>
                <p className="mt-1 text-[15px] font-semibold leading-snug text-ink">
                  {displayTitle}
                </p>
                {(capture.takeaway || capture.summary) && (
                  <p className="mt-1 line-clamp-2 text-[14px] leading-relaxed text-ink-secondary">
                    {capture.takeaway || capture.summary}
                  </p>
                )}
              </>
            )}

            {/* Progressive-disclosure bottom X action bar */}
            <div
              className={`row-actions relative mt-2.5 items-center justify-between pr-4 text-[12.5px] text-ink-muted ${
                expanded || drawerOpen ? 'flex' : 'hidden sm:flex'
              }`}
              onClick={(e) => e.stopPropagation()}
            >
              <button
                type="button"
                onClick={handleCopyForAgent}
                className="inline-flex items-center gap-1.5 rounded-full px-2 py-1 hover:bg-accent/10 hover:text-accent"
              >
                {copied ? <Check size={14} className="text-accent" /> : <Copy size={14} />}
                <span>{copied ? 'Copied' : 'Copy for Agent'}</span>
              </button>

              <div className="relative">
                <button
                  type="button"
                  onClick={() => setDrawerOpen((o) => !o)}
                  className="inline-flex items-center gap-1.5 rounded-full px-2 py-1 hover:bg-accent/10 hover:text-accent"
                >
                  <FolderArchive size={14} />
                  <span>Drawer</span>
                </button>
                {drawerOpen && (
                  <DrawerPopover
                    current={capture.projects}
                    suggested={capture.suggestedProject}
                    projects={projects}
                    onSave={(slugs) => void route(capture.id, slugs)}
                    onClose={() => setDrawerOpen(false)}
                  />
                )}
              </div>

              <button
                type="button"
                disabled={enriching}
                onClick={() => void enrich(capture.id)}
                className="inline-flex items-center gap-1.5 rounded-full px-2 py-1 hover:bg-accent/10 hover:text-accent disabled:opacity-50"
              >
                <Wand2 size={14} className={enriching ? 'animate-pulse text-accent' : ''} />
                <span>{enriching ? 'Tidying…' : 'Tidy'}</span>
              </button>

              <button
                type="button"
                onClick={handleDeleteClick}
                className={`inline-flex items-center gap-1.5 rounded-full px-2 py-1 ${
                  confirmDelete
                    ? 'bg-danger/15 text-danger'
                    : 'hover:bg-danger/10 hover:text-danger'
                }`}
              >
                <Trash2 size={14} />
                <span>{confirmDelete ? 'Confirm?' : 'Prune'}</span>
              </button>
            </div>

            {/* Expandable inline dossier on tap */}
            <AnimatePresence initial={false}>
              {expanded && (
                <motion.div
                  initial={reduced ? { opacity: 0 } : { opacity: 0, height: 0 }}
                  animate={reduced ? { opacity: 1 } : { opacity: 1, height: 'auto' }}
                  exit={reduced ? { opacity: 0 } : { opacity: 0, height: 0 }}
                  transition={reduced ? { duration: 0.12 } : spring}
                  className="overflow-hidden"
                  onClick={(e) => e.stopPropagation()}
                >
                  <div className="mt-3 space-y-2.5 border-t border-line/70 pt-3 text-[13px] text-ink-secondary">
                    {capture.tags.length > 0 && (
                      <div className="flex flex-wrap gap-1.5">
                        {capture.tags.map((t) => (
                          <span key={t} className="font-mono text-[12px] text-accent">
                            #{t}
                          </span>
                        ))}
                      </div>
                    )}
                    <div className="flex flex-wrap items-center gap-2">
                      <button
                        type="button"
                        onClick={handleCopyForAgent}
                        className="inline-flex items-center gap-1.5 rounded-full border border-line px-3 py-1 text-[12px] text-ink hover:border-line-strong"
                      >
                        {copied ? <Check size={12} className="text-accent" /> : <Copy size={12} />}
                        {copied ? 'Copied' : 'Copy for Samantha'}
                      </button>
                      <button
                        type="button"
                        disabled={sendingNoosphere}
                        onClick={handleNoosphere}
                        className="inline-flex items-center gap-1.5 rounded-full border border-line px-3 py-1 text-[12px] text-ink-secondary hover:text-ink"
                      >
                        <Send size={12} />
                        Noosphere
                      </button>
                      {capture.url && (
                        <a
                          href={capture.url}
                          target="_blank"
                          rel="noreferrer"
                          className="inline-flex items-center gap-1.5 rounded-full border border-line px-3 py-1 text-[12px] text-ink-secondary hover:text-ink"
                        >
                          <ExternalLink size={12} />
                          Open
                        </a>
                      )}
                      {capture.status === 'archived' ? (
                        <button
                          type="button"
                          onClick={() => void restore(capture.id)}
                          className="ml-auto inline-flex items-center gap-1 text-[12px] text-ink-muted hover:text-ink"
                        >
                          <RotateCcw size={12} />
                          Restore
                        </button>
                      ) : (
                        <button
                          type="button"
                          onClick={() => void archive(capture.id)}
                          className="ml-auto inline-flex items-center gap-1 text-[12px] text-ink-muted hover:text-ink"
                        >
                          <Archive size={12} />
                          Archive
                        </button>
                      )}
                    </div>
                  </div>
                </motion.div>
              )}
            </AnimatePresence>
          </div>
        </div>
      </li>
    );
  }

  // ---------------- CRYSTAL GLOSS MODE (Liquid Prism / Velvet Pour / Porcelain) ----------------
  return (
    <li
      id={`capture-${capture.id}`}
      data-active={expanded || drawerOpen ? 'true' : 'false'}
      onClick={() => setSelectedId(expanded ? null : capture.id)}
      className={`stream-row relative cursor-pointer px-4 py-3.5 ${
        dusty ? 'opacity-60 hover:opacity-100' : ''
      }`}
    >
      <div className="flex items-center justify-between gap-4">
        <div className="min-w-0 flex-1">
          <div className="flex items-center gap-2">
            {harvesting && !capture.title ? (
              <div className="shimmer h-4 w-2/3" />
            ) : (
              <p className="truncate font-display text-[15.5px] font-semibold leading-snug tracking-[-0.02em] text-ink">
                {displayTitle}
              </p>
            )}
            {capture.enrichStatus === 'done' && (
              <span
                title={`Tidied${capture.meta?.digestedBy ? ` by ${capture.meta.digestedBy}` : ''}`}
                className="inline-block h-1.5 w-1.5 shrink-0 rounded-full bg-accent"
              />
            )}
            {capture.meta?.duplicateOf && (
              <span
                title="Similar link already exists in Nexus"
                className="shrink-0 rounded-full bg-[var(--nx-accent-soft)] px-2 py-0.5 font-mono text-[10px] text-accent"
              >
                dup
              </span>
            )}
          </div>

          <div className="mt-1.5 flex flex-wrap items-center gap-x-2 gap-y-1 text-[12.5px] text-ink-muted">
            <SourceGlyph capture={capture} size={13} className="shrink-0 text-ink-muted" />
            <span className="truncate">{metaParts.join(' · ')}</span>
            {primaryDrawerLabel && (
              <span
                className={`rounded-full border px-2 py-0.5 text-[11px] font-medium leading-none ${
                  isConfirmedDrawer
                    ? 'border-line-strong bg-elevated/75 text-ink-secondary'
                    : 'border-line text-ink-muted'
                }`}
              >
                {primaryDrawerLabel}
              </span>
            )}
            {capture.status === 'delivered' && (
              <span className="font-mono text-[10.5px] text-ink-muted">delivered</span>
            )}
            {capture.status === 'archived' && (
              <span className="font-mono text-[10.5px] text-ink-muted">archived</span>
            )}
          </div>
        </div>

        {/* Progressive-disclosure floating glass 4-glyph action rail */}
        <div
          className={`row-actions relative shrink-0 items-center gap-1 ${
            expanded || drawerOpen ? 'flex' : 'hidden sm:flex'
          }`}
          onClick={(e) => e.stopPropagation()}
        >
          <button
            type="button"
            onClick={handleCopyForAgent}
            title="Copy Markdown dossier for Agent / Samantha"
            aria-label="Copy for Agent"
            className="flex h-8 w-8 items-center justify-center rounded-full border border-line/60 bg-elevated/70 text-ink-secondary hover:border-line-strong hover:text-ink"
          >
            {copied ? <Check size={14} className="text-accent" /> : <Copy size={14} />}
          </button>

          <div className="relative">
            <button
              type="button"
              onClick={() => setDrawerOpen((o) => !o)}
              title="File in Cupboard drawer"
              aria-label="Move to drawer"
              className={`flex h-8 w-8 items-center justify-center rounded-full border border-line/60 bg-elevated/70 ${
                drawerOpen
                  ? 'border-accent text-accent'
                  : 'text-ink-secondary hover:border-line-strong hover:text-ink'
              }`}
            >
              <FolderArchive size={14} />
            </button>
            {drawerOpen && (
              <DrawerPopover
                current={capture.projects}
                suggested={capture.suggestedProject}
                projects={projects}
                onSave={(slugs) => void route(capture.id, slugs)}
                onClose={() => setDrawerOpen(false)}
              />
            )}
          </div>

          <button
            type="button"
            disabled={enriching}
            onClick={() => void enrich(capture.id)}
            title={
              capture.enrichStatus === 'done'
                ? 'Re-run AI digest'
                : 'Tidy with AI (Ollama / DeepSeek)'
            }
            aria-label="Tidy with AI"
            className="flex h-8 w-8 items-center justify-center rounded-full border border-line/60 bg-elevated/70 text-ink-secondary hover:border-line-strong hover:text-accent disabled:opacity-50"
          >
            <Wand2 size={14} className={enriching ? 'animate-pulse text-accent' : ''} />
          </button>

          <button
            type="button"
            onClick={handleDeleteClick}
            title={confirmDelete ? 'Click again to delete permanently' : 'Prune capture'}
            aria-label={confirmDelete ? 'Confirm delete' : 'Delete capture'}
            className={`flex h-8 items-center justify-center rounded-full border text-[11.5px] font-medium ${
              confirmDelete
                ? 'border-danger/40 bg-danger/15 px-2.5 text-danger'
                : 'w-8 border-line/60 bg-elevated/70 text-ink-secondary hover:border-danger/40 hover:text-danger'
            }`}
          >
            {confirmDelete ? 'Prune?' : <Trash2 size={14} />}
          </button>
        </div>
      </div>

      {/* Expandable Inline Dossier */}
      <AnimatePresence initial={false}>
        {expanded && (
          <motion.div
            initial={reduced ? { opacity: 0 } : { opacity: 0, height: 0 }}
            animate={reduced ? { opacity: 1 } : { opacity: 1, height: 'auto' }}
            exit={reduced ? { opacity: 0 } : { opacity: 0, height: 0 }}
            transition={reduced ? { duration: 0.12 } : spring}
            className="overflow-hidden"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="mt-3 border-t border-line/70 pt-3 text-[13.5px] leading-relaxed text-ink-secondary">
              {capture.takeaway && (
                <p className="mb-2 font-medium text-ink">
                  <span className="mr-1.5 text-accent">✦</span>
                  {capture.takeaway}
                </p>
              )}

              {capture.summary ? (
                <p className="text-pretty">{capture.summary}</p>
              ) : capture.kind === 'text' && capture.content !== displayTitle ? (
                <p className="whitespace-pre-wrap font-mono text-[12.5px] text-ink-secondary">
                  {capture.content.slice(0, 600)}
                  {capture.content.length > 600 ? '…' : ''}
                </p>
              ) : null}

              {capture.suggestedReason && !isConfirmedDrawer && capture.suggestedProject && (
                <div className="mt-2.5 flex flex-wrap items-center gap-2 text-[12px]">
                  <span className="text-ink-muted">Suggested drawer:</span>
                  <button
                    type="button"
                    onClick={() => void route(capture.id, [capture.suggestedProject!])}
                    className="inline-flex items-center gap-1 rounded-full border border-accent/40 bg-[var(--nx-accent-soft)] px-2.5 py-0.5 font-medium text-accent hover:border-accent"
                  >
                    <Sparkles size={11} />
                    File to {projectMap.get(capture.suggestedProject) || capture.suggestedProject}
                  </button>
                  <span className="text-ink-muted">{capture.suggestedReason}</span>
                </div>
              )}

              {capture.tags.length > 0 && (
                <div className="mt-2.5 flex flex-wrap gap-1.5">
                  {capture.tags.map((tag) => (
                    <span
                      key={tag}
                      className="rounded-full border border-line bg-elevated/65 px-2.5 py-0.5 font-mono text-[11px] text-ink-secondary"
                    >
                      #{tag}
                    </span>
                  ))}
                </div>
              )}

              <div className="mt-3 flex flex-wrap items-center gap-2 border-t border-line/60 pt-2.5 text-[12px]">
                <button
                  type="button"
                  onClick={handleCopyForAgent}
                  className="inline-flex items-center gap-1.5 rounded-full border border-line bg-elevated/60 px-3 py-1 text-ink-secondary hover:border-line-strong hover:text-ink"
                >
                  {copied ? <Check size={12} className="text-accent" /> : <Copy size={12} />}
                  {copied ? 'Copied for Agent' : 'Copy for Agent / Samantha'}
                </button>

                <button
                  type="button"
                  disabled={sendingNoosphere}
                  onClick={handleNoosphere}
                  className="inline-flex items-center gap-1.5 rounded-full border border-line bg-elevated/60 px-3 py-1 text-ink-secondary hover:border-line-strong hover:text-ink disabled:opacity-50"
                >
                  <Send size={12} />
                  {sendingNoosphere ? 'Sending…' : 'Send to Noosphere'}
                </button>

                {capture.url && (
                  <a
                    href={capture.url}
                    target="_blank"
                    rel="noreferrer"
                    className="inline-flex items-center gap-1.5 rounded-full border border-line bg-elevated/60 px-3 py-1 text-ink-secondary hover:border-line-strong hover:text-ink"
                  >
                    <ExternalLink size={12} />
                    Open source
                  </a>
                )}

                {capture.status === 'archived' ? (
                  <button
                    type="button"
                    onClick={() => void restore(capture.id)}
                    className="ml-auto inline-flex items-center gap-1.5 rounded-full px-2 py-1 text-ink-muted hover:text-ink"
                  >
                    <RotateCcw size={12} />
                    Restore
                  </button>
                ) : (
                  <button
                    type="button"
                    onClick={() => void archive(capture.id)}
                    className="ml-auto inline-flex items-center gap-1.5 rounded-full px-2 py-1 text-ink-muted hover:text-ink"
                  >
                    <Archive size={12} />
                    Archive
                  </button>
                )}
              </div>
            </div>
          </motion.div>
        )}
      </AnimatePresence>
    </li>
  );
}
