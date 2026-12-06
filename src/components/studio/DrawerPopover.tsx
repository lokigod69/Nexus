'use client';

import { useEffect, useRef, useState } from 'react';
import { Check, FolderArchive } from 'lucide-react';
import { GENERAL_PROJECT_SLUG, type BrainProject } from '@/types';

interface DrawerPopoverProps {
  current: string[];
  suggested: string | null;
  projects: BrainProject[];
  onSave: (slugs: string[]) => void;
  onClose: () => void;
}

/**
 * Origin-aware multi-drawer routing popover. Single click selects & saves a
 * drawer immediately; hold Cmd/Shift or toggle multiple to fan out across
 * several project brains at once.
 */
export function DrawerPopover({
  current,
  suggested,
  projects,
  onSave,
  onClose,
}: DrawerPopoverProps) {
  const [selected, setSelected] = useState<string[]>(current);
  const [multiMode, setMultiMode] = useState(current.length > 1);
  const ref = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const onDown = (e: MouseEvent) => {
      if (ref.current && !ref.current.contains(e.target as Node)) onClose();
    };
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    document.addEventListener('mousedown', onDown);
    document.addEventListener('keydown', onKey);
    return () => {
      document.removeEventListener('mousedown', onDown);
      document.removeEventListener('keydown', onKey);
    };
  }, [onClose]);

  const options: Array<{ slug: string; name: string; hint?: boolean }> = [
    ...projects.map((p) => ({
      slug: p.slug,
      name: p.name,
      hint: p.slug === suggested,
    })),
    {
      slug: GENERAL_PROJECT_SLUG,
      name: 'General',
      hint: suggested === GENERAL_PROJECT_SLUG,
    },
  ];

  // Put suggested drawer at the top for zero-hunting ergonomics
  options.sort((a, b) => Number(!!b.hint) - Number(!!a.hint));

  const handlePick = (slug: string) => {
    if (!multiMode) {
      onSave([slug]);
      onClose();
      return;
    }
    setSelected((prev) =>
      prev.includes(slug) ? prev.filter((s) => s !== slug) : [...prev, slug]
    );
  };

  return (
    <div
      ref={ref}
      role="dialog"
      aria-label="Choose drawer"
      style={{ transformOrigin: 'top right' }}
      className="glass-panel absolute right-0 top-9 z-50 w-56 rounded-xl border border-line p-2"
      onClick={(e) => e.stopPropagation()}
    >
      <div className="flex items-center justify-between px-2 pb-1.5 pt-0.5">
        <span className="flex items-center gap-1.5 font-mono text-[10px] uppercase tracking-[0.1em] text-ink-muted">
          <FolderArchive size={11} />
          Move to drawer
        </span>
        <button
          type="button"
          onClick={() => setMultiMode((m) => !m)}
          className={`font-mono text-[10px] ${
            multiMode ? 'text-accent' : 'text-ink-muted hover:text-ink-secondary'
          }`}
        >
          {multiMode ? 'multi' : '+multi'}
        </button>
      </div>

      <div className="max-h-56 overflow-y-auto">
        {options.map((opt) => {
          const active = selected.includes(opt.slug);
          return (
            <button
              key={opt.slug}
              type="button"
              onClick={() => handlePick(opt.slug)}
              className={`flex w-full items-center justify-between gap-2 rounded-lg px-2.5 py-1.5 text-left text-[13px] ${
                active
                  ? 'bg-elevated font-medium text-ink'
                  : 'text-ink-secondary hover:bg-elevated/60 hover:text-ink'
              }`}
            >
              <span className="flex items-center gap-1.5 truncate">
                <span className="truncate">{opt.name}</span>
                {opt.hint && (
                  <span className="rounded bg-[var(--nx-accent-soft)] px-1 py-0.5 font-mono text-[9.5px] text-accent">
                    fit
                  </span>
                )}
              </span>
              {active && <Check size={13} className="shrink-0 text-accent" />}
            </button>
          );
        })}
      </div>

      {projects.length === 0 && (
        <p className="mt-1.5 border-t border-line px-2 pt-1.5 font-mono text-[10.5px] text-ink-muted">
          Run `npm run pull` to sync project brains.
        </p>
      )}

      {multiMode && (
        <div className="mt-1.5 flex justify-end border-t border-line pt-1.5">
          <button
            type="button"
            disabled={selected.length === 0}
            onClick={() => {
              onSave(selected);
              onClose();
            }}
            className="rounded-lg bg-accent px-3 py-1 text-[12px] font-semibold text-accent-ink hover:bg-accent-strong disabled:opacity-40"
          >
            Route ({selected.length})
          </button>
        </div>
      )}
    </div>
  );
}
