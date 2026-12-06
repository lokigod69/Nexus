'use client';

import { useEffect, useRef, useState } from 'react';
import { motion, useReducedMotion } from 'motion/react';
import {
  Check,
  Search,
  SlidersHorizontal,
  Sparkles,
  Volume2,
  VolumeX,
  Wind,
} from 'lucide-react';
import { useNexusStore, isCaptureDusty, type StudioView } from '@/stores/nexusStore';
import { SKINS, useSkinStore } from '@/stores/skinStore';
import { AUTO_MODEL, getPreferredModel, setPreferredModel } from '@/stores/modelPreference';
import { applyMute, isMuted } from '@/components/sound/sound';
import { spring } from '@/components/motion';

const VIEWS: Array<{ id: StudioView; label: string }> = [
  { id: 'stream', label: 'Stream' },
  { id: 'cupboard', label: 'Cupboard' },
  { id: 'constellation', label: 'Constellation' },
];

/**
 * Adaptive single-bar studio header:
 * - Liquid Prism / Velvet Pour / Porcelain: floating glossy crystal pill bar + iridescent pearl orb
 * - X Signal: true pitch-black sticky X.com bar with #1D9BF0 underline + bright blue Tidy pill
 */
export function StudioHeader() {
  const reduced = useReducedMotion();
  const skin = useSkinStore((s) => s.skin);
  const setSkin = useSkinStore((s) => s.setSkin);

  const view = useNexusStore((s) => s.view);
  const setView = useNexusStore((s) => s.setView);
  const setActiveDrawer = useNexusStore((s) => s.setActiveDrawer);
  const captures = useNexusStore((s) => s.captures);
  const models = useNexusStore((s) => s.models);
  const digesting = useNexusStore((s) => s.digesting);
  const digestBatch = useNexusStore((s) => s.digestBatch);
  const setCommandOpen = useNexusStore((s) => s.setCommandOpen);
  const setSweepOpen = useNexusStore((s) => s.setSweepOpen);

  const [prefsOpen, setPrefsOpen] = useState(false);
  const [selectedModel, setSelectedModel] = useState<string | undefined>(undefined);
  const [muted, setMutedState] = useState(false);
  const prefsRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const pref = getPreferredModel();
    setSelectedModel(pref === AUTO_MODEL ? undefined : pref);
    setMutedState(isMuted());
  }, []);

  useEffect(() => {
    if (!prefsOpen) return;
    const onDown = (e: MouseEvent) => {
      if (prefsRef.current && !prefsRef.current.contains(e.target as Node)) {
        setPrefsOpen(false);
      }
    };
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setPrefsOpen(false);
    };
    document.addEventListener('mousedown', onDown);
    document.addEventListener('keydown', onKey);
    return () => {
      document.removeEventListener('mousedown', onDown);
      document.removeEventListener('keydown', onKey);
    };
  }, [prefsOpen]);

  const undigestedCount = captures.filter(
    (c) => c.status === 'inbox' && c.enrichStatus !== 'done'
  ).length;
  const dustyCount = captures.filter((c) => isCaptureDusty(c)).length;

  const isFloatingGlass = skin === 'prism' || skin === 'velvet' || skin === 'porcelain';
  const isX = skin === 'x';

  const pickModel = (id?: string) => {
    setSelectedModel(id);
    setPreferredModel(id ?? AUTO_MODEL);
  };

  const toggleSound = () => {
    const next = !muted;
    applyMute(next);
    setMutedState(next);
  };

  return (
    <header
      className={
        isFloatingGlass
          ? 'sticky top-0 z-40 px-3 pt-3 sm:px-6'
          : 'chrome sticky top-0 z-40 border-b border-line'
      }
    >
      <div
        className={`mx-auto flex h-14 w-full items-center justify-between gap-2 ${
          isFloatingGlass
            ? 'chrome max-w-[1160px] rounded-full border border-line px-3.5 shadow-[var(--shadow-float)] sm:px-5'
            : 'max-w-[1120px] px-4 sm:px-6'
        }`}
      >
        {/* Left — Living Pearl Emblem + OpenRunde Wordmark */}
        <button
          type="button"
          onClick={() => {
            setView('stream');
            setActiveDrawer(null);
          }}
          className="flex h-10 shrink-0 items-center gap-2 rounded-full pr-0.5 text-left sm:gap-2.5 sm:pr-1"
          aria-label="Nexus — Stream"
        >
          <span
            aria-hidden
            className="inline-block h-5 w-5 shrink-0 rounded-full sm:h-4 sm:w-4"
            style={
              skin === 'prism'
                ? {
                    background:
                      'radial-gradient(circle at 30% 28%, #ffffff 0%, #99f3ff 34%, #d8b4fe 68%, #ff99d6 100%)',
                    boxShadow:
                      '0 2px 10px rgba(168, 85, 247, 0.35), inset 0 1px 2px rgba(255,255,255,0.95)',
                  }
                : skin === 'velvet'
                  ? {
                      background:
                        'radial-gradient(circle at 30% 28%, #ffffff 0%, #6ff7ff 38%, #c06cff 72%, #24123a 100%)',
                      boxShadow: '0 0 14px rgba(125, 243, 255, 0.5)',
                    }
                  : skin === 'x'
                    ? { background: '#ffffff' }
                    : { background: '#295ca8' }
            }
          />
          <span className="hidden font-display text-[17.5px] font-bold tracking-[-0.03em] text-ink min-[440px]:inline">
            Nexus
          </span>
        </button>

        {/* Center — 3 Spatial Views */}
        <nav
          aria-label="Workspace view"
          className={`flex shrink-0 items-center ${
            isFloatingGlass
              ? 'gap-0.5 rounded-full border border-line/60 bg-elevated/45 p-0.5 sm:p-1'
              : 'h-full gap-1 sm:gap-6'
          }`}
        >
          {VIEWS.map((item) => {
            const active = view === item.id;
            const mobileLabel = item.id === 'constellation' ? 'Map' : item.label;
            return (
              <button
                key={item.id}
                type="button"
                aria-current={active ? 'page' : undefined}
                onClick={() => {
                  setView(item.id);
                  if (item.id !== 'cupboard') setActiveDrawer(null);
                }}
                className={`relative flex shrink-0 items-center text-[12.5px] font-semibold transition-colors sm:text-[13.5px] ${
                  isFloatingGlass
                    ? `h-8 rounded-full px-2.5 sm:px-3.5 ${
                        active ? 'text-ink' : 'text-ink-secondary hover:text-ink'
                      }`
                    : `h-14 px-2 sm:px-2.5 ${
                        active ? 'text-ink' : 'text-ink-muted hover:text-ink'
                      }`
                }`}
              >
                {active && isFloatingGlass && (
                  <motion.span
                    layoutId="studio-nav-pill"
                    transition={reduced ? { duration: 0 } : spring}
                    className="absolute inset-0 rounded-full bg-elevated shadow-xs"
                    style={{ boxShadow: 'var(--nx-specular-top), 0 2px 10px -4px rgba(0,0,0,0.18)' }}
                  />
                )}
                <span className="relative z-10 sm:hidden">{mobileLabel}</span>
                <span className="relative z-10 hidden sm:inline">{item.label}</span>
                {active && isX && (
                  <motion.span
                    layoutId="studio-nav-underline"
                    transition={reduced ? { duration: 0 } : spring}
                    className="absolute inset-x-1 bottom-0 h-[3px] rounded-full bg-accent"
                  />
                )}
              </button>
            );
          })}
        </nav>

        {/* Right — 4 Jewel Skin Swatches + Search + Tidy + Settings */}
        <div className="flex shrink-0 items-center gap-1 sm:gap-2">
          <div
            role="radiogroup"
            aria-label="Choose visual skin"
            className="hidden items-center gap-1.5 rounded-full px-1 py-1 sm:flex"
          >
            {SKINS.map((s) => {
              const active = skin === s.id;
              return (
                <button
                  key={s.id}
                  type="button"
                  role="radio"
                  aria-checked={active}
                  title={`${s.name} — ${s.tagline}`}
                  aria-label={s.name}
                  onClick={() => setSkin(s.id)}
                  className={`relative flex h-6 w-6 items-center justify-center rounded-full transition-transform ${
                    active ? 'scale-110' : 'opacity-75 hover:scale-105 hover:opacity-100'
                  }`}
                >
                  {active && (
                    <span
                      aria-hidden
                      className="absolute inset-0 rounded-full border-[1.5px] border-accent"
                    />
                  )}
                  <span
                    aria-hidden
                    className="h-3.5 w-3.5 rounded-full border border-white/40 shadow-xs"
                    style={{ background: s.swatchCss }}
                  />
                </button>
              );
            })}
          </div>

          <button
            type="button"
            onClick={() => setCommandOpen(true, 'search')}
            title="Search or Ask Nexus (⌘K)"
            aria-label="Search or Ask Nexus"
            className="flex h-8 w-8 items-center justify-center rounded-full text-ink-secondary hover:bg-elevated/80 hover:text-ink sm:h-9 sm:w-9"
          >
            <Search size={15} />
          </button>

          {undigestedCount > 0 ? (
            <button
              type="button"
              disabled={digesting}
              onClick={() => void digestBatch()}
              title="Run batch Tidy & Digest over unsorted captures"
              className={`hidden h-8 items-center gap-1.5 rounded-full px-3.5 text-[12.5px] font-semibold disabled:opacity-50 md:flex ${
                isX
                  ? 'bg-accent text-accent-ink hover:bg-accent-strong'
                  : 'crystal-surface border border-line-strong text-ink hover:border-accent/60'
              }`}
            >
              <Sparkles
                size={13}
                className={`${isX ? 'text-accent-ink' : 'text-accent'} ${digesting ? 'animate-spin' : ''}`}
              />
              <span>{digesting ? 'Tidying…' : `Tidy ${undigestedCount}`}</span>
            </button>
          ) : dustyCount > 0 ? (
            <button
              type="button"
              onClick={() => setSweepOpen(true)}
              title="Review untouched captures older than 30 days"
              className="crystal-surface hidden h-8 items-center gap-1.5 rounded-full border border-line px-3 text-[12.5px] font-medium text-ink-secondary hover:border-line-strong hover:text-ink md:flex"
            >
              <Wind size={13} />
              <span>Sweep {dustyCount}</span>
            </button>
          ) : null}

          {/* Compact Preferences Popover (mobile skins + AI model + audio + sweep) */}
          <div ref={prefsRef} className="relative">
            <button
              type="button"
              onClick={() => setPrefsOpen((o) => !o)}
              aria-expanded={prefsOpen}
              aria-haspopup="menu"
              title="Skins, AI model & sound"
              aria-label="Studio settings"
              className={`flex h-8 w-8 items-center justify-center rounded-full sm:h-9 sm:w-9 ${
                prefsOpen
                  ? 'bg-elevated text-ink'
                  : 'text-ink-secondary hover:bg-elevated/80 hover:text-ink'
              }`}
            >
              <SlidersHorizontal size={15} />
            </button>

            {prefsOpen && (
              <div
                role="menu"
                style={{ transformOrigin: 'top right' }}
                className="glass-panel absolute right-0 top-11 z-50 w-64 max-w-[calc(100vw-1.5rem)] rounded-2xl border border-line p-2.5"
              >
                <p className="px-2 pb-1.5 pt-1 font-mono text-[10px] uppercase tracking-[0.12em] text-ink-muted">
                  Visual World
                </p>
                <div className="grid grid-cols-2 gap-1.5 px-1 pb-2">
                  {SKINS.map((s) => {
                    const active = skin === s.id;
                    return (
                      <button
                        key={s.id}
                        type="button"
                        onClick={() => setSkin(s.id)}
                        className={`flex items-center gap-2 rounded-xl border px-2.5 py-2 text-left text-[12px] font-medium ${
                          active
                            ? 'border-accent bg-elevated text-ink'
                            : 'border-line bg-surface/60 text-ink-secondary hover:border-line-strong hover:text-ink'
                        }`}
                      >
                        <span
                          className="h-3.5 w-3.5 shrink-0 rounded-full border border-white/30"
                          style={{ background: s.swatchCss }}
                        />
                        <span className="truncate">{s.name.split(' ')[0]}</span>
                      </button>
                    );
                  })}
                </div>

                {models.length > 0 && (
                  <>
                    <div className="my-1.5 border-t border-line" />
                    <p className="px-2 pb-1 pt-1 font-mono text-[10px] uppercase tracking-[0.12em] text-ink-muted">
                      Digest Model
                    </p>
                    <button
                      type="button"
                      onClick={() => pickModel(undefined)}
                      className={`flex w-full items-center justify-between rounded-lg px-2.5 py-1.5 text-left text-[12.5px] ${
                        !selectedModel
                          ? 'bg-elevated font-medium text-ink'
                          : 'text-ink-secondary hover:bg-elevated/60 hover:text-ink'
                      }`}
                    >
                      <span>Auto (Ollama → Flash)</span>
                      {!selectedModel && <Check size={13} className="text-accent" />}
                    </button>
                    {models.map((m) => {
                      const active = selectedModel === m.id;
                      return (
                        <button
                          key={m.id}
                          type="button"
                          onClick={() => pickModel(m.id)}
                          className={`flex w-full items-center justify-between rounded-lg px-2.5 py-1.5 text-left text-[12.5px] ${
                            active
                              ? 'bg-elevated font-medium text-ink'
                              : 'text-ink-secondary hover:bg-elevated/60 hover:text-ink'
                          }`}
                        >
                          <span className="truncate">{m.name}</span>
                          <span className="flex items-center gap-1.5">
                            {m.free && (
                              <span className="font-mono text-[10px] text-ink-muted">$0</span>
                            )}
                            {active && <Check size={13} className="text-accent" />}
                          </span>
                        </button>
                      );
                    })}
                  </>
                )}

                <div className="my-1.5 border-t border-line" />

                {undigestedCount > 0 && (
                  <button
                    type="button"
                    disabled={digesting}
                    onClick={() => {
                      setPrefsOpen(false);
                      void digestBatch();
                    }}
                    className="flex w-full items-center justify-between rounded-lg px-2.5 py-2 text-[12.5px] font-medium text-ink hover:bg-elevated/60"
                  >
                    <span className="flex items-center gap-2">
                      <Sparkles size={14} className="text-accent" />
                      Tidy unsorted batch
                    </span>
                    <span className="font-mono text-[11px] text-accent">
                      {undigestedCount}
                    </span>
                  </button>
                )}

                <button
                  type="button"
                  onClick={toggleSound}
                  className="flex w-full items-center justify-between rounded-lg px-2.5 py-2 text-[12.5px] text-ink-secondary hover:bg-elevated/60 hover:text-ink"
                >
                  <span className="flex items-center gap-2">
                    {muted ? <VolumeX size={14} /> : <Volume2 size={14} />}
                    Tactile sound
                  </span>
                  <span className="font-mono text-[11px] text-ink-muted">
                    {muted ? 'off' : 'on'}
                  </span>
                </button>

                <button
                  type="button"
                  onClick={() => {
                    setPrefsOpen(false);
                    setSweepOpen(true);
                  }}
                  className="flex w-full items-center justify-between rounded-lg px-2.5 py-2 text-[12.5px] text-ink-secondary hover:bg-elevated/60 hover:text-ink"
                >
                  <span className="flex items-center gap-2">
                    <Wind size={14} />
                    Dusty sweep (30d+)
                  </span>
                  <span className="font-mono text-[11px] text-ink-muted">
                    {dustyCount}
                  </span>
                </button>
              </div>
            )}
          </div>
        </div>
      </div>
    </header>
  );
}
