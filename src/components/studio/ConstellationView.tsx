'use client';

import { useMemo, useRef, useState } from 'react';
import {
  Check,
  Copy,
  ExternalLink,
  FolderArchive,
  Minus,
  Plus,
  RotateCcw,
  Send,
  Sparkles,
  Trash2,
  Wand2,
  X,
} from 'lucide-react';
import toast from 'react-hot-toast';
import { GENERAL_PROJECT_SLUG, type Capture } from '@/types';
import { formatCaptureForAgent } from '@/lib/context/format';
import { useNexusStore } from '@/stores/nexusStore';
import * as api from '@/stores/api';
import { DrawerPopover } from './DrawerPopover';

type MapFilter = 'all' | 'drawers' | 'tags';

interface DrawerNode {
  id: string;
  slug: string;
  name: string;
  x: number;
  y: number;
  count: number;
}

interface CaptureNode {
  capture: Capture;
  label: string;
  x: number;
  y: number;
  drawerSlug: string;
}

interface Edge {
  id: string;
  x1: number;
  y1: number;
  x2: number;
  y2: number;
  cx1: number;
  cy1: number;
  cx2: number;
  cy2: number;
  captureId?: string;
  kind: 'primary' | 'secondary' | 'tag';
}

function shortLabel(c: Capture): string {
  const raw = (c.title || c.content).trim().split(/[—–:\n]/)[0]?.trim() || 'Capture';
  return raw.length > 22 ? `${raw.slice(0, 20).trimEnd()}…` : raw;
}

function hashAngle(str: string): number {
  let h = 2166136261;
  for (let i = 0; i < str.length; i++) {
    h ^= str.charCodeAt(i);
    h = Math.imul(h, 16777619);
  }
  return ((h >>> 0) % 360) * (Math.PI / 180);
}

function cubicEdge(
  id: string,
  x1: number,
  y1: number,
  x2: number,
  y2: number,
  bend: number,
  kind: Edge['kind'],
  captureId?: string
): Edge {
  const dx = x2 - x1;
  const dy = y2 - y1;
  const mx = (x1 + x2) / 2;
  const my = (y1 + y2) / 2;
  const nx = -dy * bend;
  const ny = dx * bend;
  return {
    id,
    x1,
    y1,
    x2,
    y2,
    cx1: mx + nx * 0.65,
    cy1: my + ny * 0.65,
    cx2: mx + nx * 0.35,
    cy2: my + ny * 0.35,
    captureId,
    kind,
  };
}

/**
 * Constellation — Whisper-quiet, zero-LLM 2D interactive spatial map
 * back-engineered from 03-porcelain-glass-constellation.jpg.
 * Concentric ringed Drawer anchors + 4-point star Capture nodes + curved
 * cubic-Bezier filaments + floating frosted Inspector Panel.
 */
export function ConstellationView() {
  const captures = useNexusStore((s) => s.captures);
  const projects = useNexusStore((s) => s.projects);
  const selectedId = useNexusStore((s) => s.selectedId);
  const setSelectedId = useNexusStore((s) => s.setSelectedId);
  const route = useNexusStore((s) => s.route);
  const enrich = useNexusStore((s) => s.enrich);
  const remove = useNexusStore((s) => s.remove);
  const enrichingIds = useNexusStore((s) => s.enrichingIds);

  const [filter, setFilter] = useState<MapFilter>('all');
  const [zoom, setZoom] = useState(1);
  const [pan, setPan] = useState({ x: 0, y: 0 });
  const [drawerMenuOpen, setDrawerMenuOpen] = useState(false);
  const [copiedMode, setCopiedMode] = useState<'agent' | 'samantha' | null>(null);
  const [confirmPrune, setConfirmPrune] = useState(false);
  const [sendingNoosphere, setSendingNoosphere] = useState(false);

  const dragRef = useRef<{ startX: number; startY: number; panX: number; panY: number } | null>(
    null
  );

  const projectMap = useMemo(
    () => new Map(projects.map((p) => [p.slug, p.name])),
    [projects]
  );

  const activeCaptures = useMemo(
    () => captures.filter((c) => c.status !== 'archived').slice(0, 64),
    [captures]
  );

  // Deterministic 2D harmonic constellation layout (zero embeddings, zero layout jitter)
  const graph = useMemo(() => {
    const W = 960;
    const H = 620;
    const cx = W * 0.48;
    const cy = H * 0.5;

    // Collect drawers that actually hold captures (plus top 4 registered drawers if sparse)
    const countBySlug = new Map<string, number>();
    for (const c of activeCaptures) {
      const primary = c.projects[0] || c.suggestedProject || GENERAL_PROJECT_SLUG;
      countBySlug.set(primary, (countBySlug.get(primary) || 0) + 1);
    }

    const drawerSlugs = Array.from(countBySlug.keys());
    if (drawerSlugs.length === 0) {
      for (const p of projects.slice(0, 4)) drawerSlugs.push(p.slug);
      if (drawerSlugs.length === 0) drawerSlugs.push(GENERAL_PROJECT_SLUG);
    }

    drawerSlugs.sort(
      (a, b) => (countBySlug.get(b) || 0) - (countBySlug.get(a) || 0) || a.localeCompare(b)
    );

    const drawers: DrawerNode[] = drawerSlugs.map((slug, idx) => {
      const total = drawerSlugs.length;
      if (total === 1) {
        return {
          id: `drawer-${slug}`,
          slug,
          name: slug === GENERAL_PROJECT_SLUG ? 'General' : projectMap.get(slug) || slug,
          x: cx,
          y: cy,
          count: countBySlug.get(slug) || 0,
        };
      }
      const angle = (idx / total) * Math.PI * 2 - Math.PI * 0.72;
      const rx = total <= 3 ? 200 : 255;
      const ry = total <= 3 ? 135 : 165;
      return {
        id: `drawer-${slug}`,
        slug,
        name: slug === GENERAL_PROJECT_SLUG ? 'General' : projectMap.get(slug) || slug,
        x: cx + Math.cos(angle) * rx,
        y: cy + Math.sin(angle) * ry,
        count: countBySlug.get(slug) || 0,
      };
    });

    const drawerBySlug = new Map(drawers.map((d) => [d.slug, d]));
    const indexWithinDrawer = new Map<string, number>();

    const nodes: CaptureNode[] = activeCaptures.map((c) => {
      const primary = c.projects[0] || c.suggestedProject || GENERAL_PROJECT_SLUG;
      const anchor = drawerBySlug.get(primary) || drawers[0];
      const idx = indexWithinDrawer.get(primary) || 0;
      indexWithinDrawer.set(primary, idx + 1);

      const groupCount = Math.max(1, countBySlug.get(primary) || 1);
      const baseAngle = Math.atan2(anchor.y - cy, anchor.x - cx);
      const spread = Math.min(Math.PI * 1.45, Math.max(Math.PI * 0.65, groupCount * 0.42));
      const slot =
        groupCount === 1
          ? baseAngle - 0.35
          : baseAngle - spread / 2 + (idx / Math.max(1, groupCount - 1)) * spread;

      const jitter = (hashAngle(c.id) % 0.25) - 0.12;
      const ringRadius = 92 + (idx % 3) * 32;
      return {
        capture: c,
        label: shortLabel(c),
        x: Math.max(64, Math.min(W - 64, anchor.x + Math.cos(slot + jitter) * ringRadius)),
        y: Math.max(54, Math.min(H - 54, anchor.y + Math.sin(slot + jitter) * ringRadius)),
        drawerSlug: anchor.slug,
      };
    });

    const edges: Edge[] = [];

    // Primary curved filaments from Drawer → Capture
    if (filter === 'all' || filter === 'drawers') {
      for (const n of nodes) {
        const d = drawerBySlug.get(n.drawerSlug);
        if (!d) continue;
        edges.push(
          cubicEdge(
            `p-${d.slug}-${n.capture.id}`,
            d.x,
            d.y,
            n.x,
            n.y,
            0.16,
            'primary',
            n.capture.id
          )
        );
        // Secondary routed drawers
        for (const extraSlug of n.capture.projects.slice(1)) {
          const extraD = drawerBySlug.get(extraSlug);
          if (extraD) {
            edges.push(
              cubicEdge(
                `s-${extraSlug}-${n.capture.id}`,
                extraD.x,
                extraD.y,
                n.x,
                n.y,
                -0.18,
                'secondary',
                n.capture.id
              )
            );
          }
        }
      }

      // Subtle backbone arcs connecting neighboring Drawers (as in render #3)
      for (let i = 0; i < drawers.length - 1; i++) {
        const a = drawers[i];
        const b = drawers[i + 1];
        edges.push(cubicEdge(`d-${a.slug}-${b.slug}`, a.x, a.y, b.x, b.y, 0.14, 'secondary'));
      }
    }

    // Shared-tag whisper filaments (zero-LLM thematic bridges)
    if (filter === 'all' || filter === 'tags') {
      const byTag = new Map<string, CaptureNode[]>();
      for (const n of nodes) {
        for (const tag of n.capture.tags.slice(0, 3)) {
          const list = byTag.get(tag) || [];
          list.push(n);
          byTag.set(tag, list);
        }
      }
      for (const [tag, group] of byTag.entries()) {
        if (group.length < 2 || group.length > 8) continue;
        for (let i = 0; i < group.length - 1; i++) {
          const a = group[i];
          const b = group[i + 1];
          edges.push(
            cubicEdge(
              `t-${tag}-${a.capture.id}-${b.capture.id}`,
              a.x,
              a.y,
              b.x,
              b.y,
              0.12,
              'tag',
              a.capture.id
            )
          );
        }
      }
    }

    return { W, H, drawers, nodes, edges };
  }, [activeCaptures, projects, projectMap, filter]);

  const selectedCapture =
    activeCaptures.find((c) => c.id === selectedId) || activeCaptures[0] || null;

  const onPointerDown = (e: React.PointerEvent<SVGSVGElement>) => {
    if ((e.target as Element).closest('[data-node]')) return;
    e.currentTarget.setPointerCapture(e.pointerId);
    dragRef.current = { startX: e.clientX, startY: e.clientY, panX: pan.x, panY: pan.y };
  };

  const onPointerMove = (e: React.PointerEvent<SVGSVGElement>) => {
    if (!dragRef.current) return;
    setPan({
      x: dragRef.current.panX + (e.clientX - dragRef.current.startX),
      y: dragRef.current.panY + (e.clientY - dragRef.current.startY),
    });
  };

  const onPointerUp = () => {
    dragRef.current = null;
  };

  const copyDossier = async (capture: Capture, mode: 'agent' | 'samantha') => {
    const md =
      mode === 'samantha'
        ? `Context Drop from Nexus — discuss or teach what matters from this:\n\n${formatCaptureForAgent(capture, projectMap)}`
        : formatCaptureForAgent(capture, projectMap);
    try {
      await navigator.clipboard.writeText(md);
      setCopiedMode(mode);
      setTimeout(() => setCopiedMode(null), 1700);
    } catch {
      toast.error('Clipboard unavailable');
    }
  };

  const handleNoosphere = async (capture: Capture) => {
    setSendingNoosphere(true);
    try {
      const res = await api.sendToNoosphere(capture.id);
      if (res.sent) toast.success('Sent to Noosphere');
      else {
        await navigator.clipboard.writeText(res.markdown).catch(() => {});
        toast('Copied Noosphere handoff dossier', { icon: '✦' });
      }
    } catch (err) {
      toast.error(err instanceof Error ? err.message : 'Noosphere handoff failed');
    } finally {
      setSendingNoosphere(false);
    }
  };

  return (
    <main className="relative mx-auto flex min-h-[calc(100dvh-76px)] w-full max-w-[1280px] flex-col px-4 pb-10 pt-5 sm:px-6 lg:flex-row lg:items-start lg:gap-6">
      {/* Left 2D Constellation Canvas */}
      <div className="crystal-surface relative min-h-[520px] flex-1 overflow-hidden rounded-[22px] border border-line lg:min-h-[640px]">
        {/* Top-left subtle filter pills (`All` · `Drawers` · `Tags`) */}
        <div className="absolute left-4 top-4 z-10 flex items-center gap-1 rounded-full border border-line bg-surface/85 p-1 backdrop-blur-md">
          {(['all', 'drawers', 'tags'] as MapFilter[]).map((f) => (
            <button
              key={f}
              type="button"
              onClick={() => setFilter(f)}
              className={`rounded-full px-3 py-1 text-[12px] font-medium capitalize ${
                filter === f
                  ? 'bg-elevated text-ink shadow-xs'
                  : 'text-ink-muted hover:text-ink-secondary'
              }`}
            >
              {f}
            </button>
          ))}
        </div>

        {/* Bottom-left subtle zoom instrument */}
        <div className="absolute bottom-4 left-4 z-10 flex items-center gap-0.5 rounded-full border border-line bg-surface/85 p-1 backdrop-blur-md">
          <button
            type="button"
            aria-label="Zoom out"
            onClick={() => setZoom((z) => Math.max(0.65, Number((z - 0.15).toFixed(2))))}
            className="flex h-7 w-7 items-center justify-center rounded-full text-ink-secondary hover:bg-elevated hover:text-ink"
          >
            <Minus size={13} />
          </button>
          <button
            type="button"
            aria-label="Reset map view"
            onClick={() => {
              setZoom(1);
              setPan({ x: 0, y: 0 });
            }}
            className="flex h-7 w-7 items-center justify-center rounded-full text-ink-secondary hover:bg-elevated hover:text-ink"
          >
            <RotateCcw size={12} />
          </button>
          <button
            type="button"
            aria-label="Zoom in"
            onClick={() => setZoom((z) => Math.min(1.8, Number((z + 0.15).toFixed(2))))}
            className="flex h-7 w-7 items-center justify-center rounded-full text-ink-secondary hover:bg-elevated hover:text-ink"
          >
            <Plus size={13} />
          </button>
        </div>

        {activeCaptures.length === 0 ? (
          <div className="flex h-[520px] flex-col items-center justify-center gap-3 text-center">
            <span className="h-2.5 w-2.5 rounded-full bg-accent/70" />
            <p className="max-w-[34ch] text-[14px] text-ink-secondary">
              Your constellation lights up as soon as you capture your first link or thought.
            </p>
          </div>
        ) : (
          <svg
            viewBox={`0 0 ${graph.W} ${graph.H}`}
            onPointerDown={onPointerDown}
            onPointerMove={onPointerMove}
            onPointerUp={onPointerUp}
            onPointerCancel={onPointerUp}
            className="h-[520px] w-full cursor-grab select-none active:cursor-grabbing lg:h-[640px]"
            role="img"
            aria-label="Nexus 2D Constellation knowledge map"
          >
            <g transform={`translate(${pan.x} ${pan.y}) scale(${zoom})`}>
              {/* Curved hairline Bezier filaments */}
              {graph.edges.map((edge) => {
                const active =
                  selectedCapture && edge.captureId === selectedCapture.id;
                return (
                  <path
                    key={edge.id}
                    d={`M ${edge.x1} ${edge.y1} C ${edge.cx1} ${edge.cy1}, ${edge.cx2} ${edge.cy2}, ${edge.x2} ${edge.y2}`}
                    fill="none"
                    stroke={active ? 'var(--nx-accent)' : 'var(--nx-line-strong)'}
                    strokeWidth={active ? 1.5 : edge.kind === 'tag' ? 0.9 : 1.1}
                    strokeOpacity={active ? 0.78 : edge.kind === 'tag' ? 0.4 : 0.62}
                    strokeDasharray={edge.kind === 'tag' ? '3 4' : undefined}
                  />
                );
              })}

              {/* Concentric ringed Drawer Anchor Nodes (matching render #3) */}
              {graph.drawers.map((d) => (
                <g key={d.id} data-node="drawer" transform={`translate(${d.x}, ${d.y})`}>
                  <circle
                    r={18}
                    fill="var(--nx-elevated)"
                    stroke="var(--nx-line-strong)"
                    strokeWidth={1.4}
                    fillOpacity={0.9}
                  />
                  <circle
                    r={10.5}
                    fill="var(--nx-void)"
                    stroke="var(--nx-line-strong)"
                    strokeWidth={1.1}
                  />
                  <text
                    y={34}
                    textAnchor="middle"
                    fill="var(--nx-ink)"
                    fontSize={12.5}
                    fontWeight={500}
                    style={{ fontFamily: 'var(--font-sans)' }}
                  >
                    {d.name}
                  </text>
                </g>
              ))}

              {/* Four-point Star Capture Nodes */}
              {graph.nodes.map((n) => {
                const isSelected = selectedCapture?.id === n.capture.id;
                return (
                  <g
                    key={n.capture.id}
                    data-node="capture"
                    transform={`translate(${n.x}, ${n.y})`}
                    onClick={(e) => {
                      e.stopPropagation();
                      setSelectedId(n.capture.id);
                      setConfirmPrune(false);
                      setDrawerMenuOpen(false);
                    }}
                    className="cursor-pointer"
                  >
                    {/* Generous invisible hit area */}
                    <circle r={20} fill="transparent" />

                    {/* Optical accent halo ring on selection (exact render #3 signature!) */}
                    {isSelected && (
                      <>
                        <circle
                          r={18}
                          fill="var(--nx-accent-glow)"
                          stroke="var(--nx-accent)"
                          strokeWidth={1.5}
                        />
                        <circle
                          r={12}
                          fill="var(--nx-elevated)"
                          stroke="var(--nx-accent)"
                          strokeWidth={1}
                          strokeOpacity={0.6}
                        />
                      </>
                    )}

                    {/* Four-point star sparkle glyph */}
                    <path
                      d="M 0 -5.5 L 1.4 -1.4 L 5.5 0 L 1.4 1.4 L 0 5.5 L -1.4 1.4 L -5.5 0 L -1.4 -1.4 Z"
                      fill={isSelected ? 'var(--nx-accent)' : 'var(--nx-ink-muted)'}
                    />

                    <text
                      y={isSelected ? -25 : -11}
                      textAnchor="middle"
                      fill={isSelected ? 'var(--nx-ink)' : 'var(--nx-ink-secondary)'}
                      fontSize={isSelected ? 12 : 11}
                      fontWeight={isSelected ? 600 : 400}
                      style={{ fontFamily: 'var(--font-sans)' }}
                    >
                      {n.label}
                    </text>
                  </g>
                );
              })}
            </g>
          </svg>
        )}
      </div>

      {/* Right Floating Frosted Inspector Panel (back-engineered from 03-porcelain-glass-constellation.jpg) */}
      {selectedCapture && (
        <aside
          aria-label="Selected capture inspector"
          className="glass-panel mt-4 w-full shrink-0 rounded-2xl border border-line p-5 lg:mt-0 lg:w-[330px]"
        >
          <div className="flex items-start justify-between gap-3">
            <div className="min-w-0">
              <h2 className="text-pretty text-[20px] font-semibold leading-snug tracking-[-0.02em] text-ink">
                {selectedCapture.title || selectedCapture.content.slice(0, 72)}
              </h2>
              <p className="mt-1 font-mono text-[12px] text-ink-muted">
                {[
                  selectedCapture.source || selectedCapture.kind,
                  selectedCapture.meta?.stars !== undefined
                    ? `★ ${selectedCapture.meta.stars.toLocaleString('en-US')}`
                    : '',
                  selectedCapture.meta?.language || '',
                  selectedCapture.author || '',
                ]
                  .filter(Boolean)
                  .join(' · ')}
              </p>
            </div>
            <button
              type="button"
              onClick={() => setSelectedId(null)}
              aria-label="Clear selection"
              className="flex h-7 w-7 shrink-0 items-center justify-center rounded-lg text-ink-muted hover:bg-elevated hover:text-ink lg:hidden"
            >
              <X size={14} />
            </button>
          </div>

          <p className="mt-4 text-pretty text-[14px] leading-relaxed text-ink-secondary">
            {selectedCapture.takeaway ||
              selectedCapture.summary ||
              selectedCapture.content.slice(0, 220)}
          </p>

          {/* Tag pills */}
          {selectedCapture.tags.length > 0 && (
            <div className="mt-4 flex flex-wrap gap-1.5">
              {selectedCapture.tags.map((t) => (
                <span
                  key={t}
                  className="rounded-lg border border-line bg-elevated/80 px-2.5 py-1 text-[12px] text-ink-secondary"
                >
                  {t}
                </span>
              ))}
            </div>
          )}

          {/* Drawer badge + quick re-route */}
          <div className="relative mt-3 inline-block">
            <button
              type="button"
              onClick={() => setDrawerMenuOpen((o) => !o)}
              className="inline-flex items-center gap-1.5 rounded-lg border border-line bg-elevated/70 px-2.5 py-1 text-[12px] font-medium text-ink-secondary hover:border-line-strong hover:text-ink"
            >
              <FolderArchive size={12} />
              <span>
                {selectedCapture.projects.length > 0
                  ? selectedCapture.projects
                      .map((s) => (s === GENERAL_PROJECT_SLUG ? 'General' : projectMap.get(s) || s))
                      .join(', ')
                  : selectedCapture.suggestedProject
                    ? `${projectMap.get(selectedCapture.suggestedProject) || selectedCapture.suggestedProject} (fit)`
                    : 'Unsorted'}
              </span>
            </button>

            {drawerMenuOpen && (
              <DrawerPopover
                current={selectedCapture.projects}
                suggested={selectedCapture.suggestedProject}
                projects={projects}
                onSave={(slugs) => void route(selectedCapture.id, slugs)}
                onClose={() => setDrawerMenuOpen(false)}
              />
            )}
          </div>

          {/* 4-column Icon Action Rail (exact Porcelain render composition) */}
          <div className="mt-5 grid grid-cols-4 gap-1 border-t border-line pt-4">
            <button
              type="button"
              onClick={() => void copyDossier(selectedCapture, 'agent')}
              className="flex flex-col items-center gap-1.5 rounded-xl px-1 py-2 text-center text-[11px] leading-tight text-ink-secondary hover:bg-elevated hover:text-ink"
            >
              {copiedMode === 'agent' ? (
                <Check size={16} className="text-accent" />
              ) : (
                <Copy size={16} />
              )}
              <span>{copiedMode === 'agent' ? 'Copied' : 'Copy for Agent'}</span>
            </button>

            <button
              type="button"
              onClick={() => void copyDossier(selectedCapture, 'samantha')}
              className="flex flex-col items-center gap-1.5 rounded-xl px-1 py-2 text-center text-[11px] leading-tight text-ink-secondary hover:bg-elevated hover:text-ink"
            >
              {copiedMode === 'samantha' ? (
                <Check size={16} className="text-accent" />
              ) : (
                <Send size={16} />
              )}
              <span>{copiedMode === 'samantha' ? 'Ready' : 'Send to Samantha'}</span>
            </button>

            {selectedCapture.url ? (
              <a
                href={selectedCapture.url}
                target="_blank"
                rel="noreferrer"
                className="flex flex-col items-center gap-1.5 rounded-xl px-1 py-2 text-center text-[11px] leading-tight text-ink-secondary hover:bg-elevated hover:text-ink"
              >
                <ExternalLink size={16} />
                <span>Open</span>
              </a>
            ) : (
              <button
                type="button"
                disabled={!!enrichingIds[selectedCapture.id]}
                onClick={() => void enrich(selectedCapture.id)}
                className="flex flex-col items-center gap-1.5 rounded-xl px-1 py-2 text-center text-[11px] leading-tight text-ink-secondary hover:bg-elevated hover:text-accent"
              >
                <Wand2 size={16} />
                <span>Tidy</span>
              </button>
            )}

            <button
              type="button"
              onClick={() => {
                if (!confirmPrune) {
                  setConfirmPrune(true);
                  setTimeout(() => setConfirmPrune(false), 2600);
                  return;
                }
                void remove(selectedCapture.id);
                setConfirmPrune(false);
              }}
              className={`flex flex-col items-center gap-1.5 rounded-xl px-1 py-2 text-center text-[11px] leading-tight ${
                confirmPrune
                  ? 'bg-danger/15 text-danger'
                  : 'text-ink-secondary hover:bg-elevated hover:text-danger'
              }`}
            >
              <Trash2 size={16} />
              <span>{confirmPrune ? 'Confirm' : 'Prune'}</span>
            </button>
          </div>

          {/* Subtle footer utilities: Tidy with AI + Send to Noosphere */}
          <div className="mt-3 flex items-center justify-between border-t border-line/60 pt-3 text-[11.5px] text-ink-muted">
            <button
              type="button"
              disabled={!!enrichingIds[selectedCapture.id]}
              onClick={() => void enrich(selectedCapture.id)}
              className="inline-flex items-center gap-1 hover:text-accent"
            >
              <Sparkles size={11} />
              {enrichingIds[selectedCapture.id]
                ? 'Tidying…'
                : selectedCapture.enrichStatus === 'done'
                  ? 'Re-digest'
                  : 'Tidy with AI'}
            </button>
            <button
              type="button"
              disabled={sendingNoosphere}
              onClick={() => void handleNoosphere(selectedCapture)}
              className="hover:text-ink"
            >
              {sendingNoosphere ? 'Sending…' : 'Send to Noosphere →'}
            </button>
          </div>
        </aside>
      )}
    </main>
  );
}
