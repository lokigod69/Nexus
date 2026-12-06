'use client';

import { useMemo, useState } from 'react';
import { Archive, Check, Trash2, Wind, X } from 'lucide-react';
import { isCaptureDusty, useNexusStore } from '@/stores/nexusStore';

/**
 * Calm 30-day Decay & Sweep modal — surfaces untouched captures so old links
 * and superseded tools disappear cleanly without cluttering Nexus.
 */
export function SweepModal() {
  const open = useNexusStore((s) => s.sweepOpen);
  const setSweepOpen = useNexusStore((s) => s.setSweepOpen);
  const captures = useNexusStore((s) => s.captures);
  const sweeping = useNexusStore((s) => s.sweeping);
  const sweepDusty = useNexusStore((s) => s.sweepDusty);
  const restore = useNexusStore((s) => s.restore);

  const dusty = useMemo(() => captures.filter((c) => isCaptureDusty(c)), [captures]);
  const [selected, setSelected] = useState<Record<string, boolean>>({});

  if (!open) return null;

  const chosenIds = dusty.filter((c) => selected[c.id] !== false).map((c) => c.id);

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label="Sweep dusty captures"
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/45 px-4 backdrop-blur-xs"
      onClick={() => setSweepOpen(false)}
    >
      <div
        className="glass-panel w-full max-w-[540px] overflow-hidden rounded-2xl border border-line"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-center justify-between border-b border-line px-5 py-4">
          <div className="flex items-center gap-2">
            <Wind size={15} className="text-accent" />
            <h2 className="text-[16px] font-semibold text-ink">
              Dusty Sweep · 30d+
            </h2>
          </div>
          <button
            type="button"
            onClick={() => setSweepOpen(false)}
            aria-label="Close"
            className="flex h-7 w-7 items-center justify-center rounded-lg text-ink-muted hover:bg-elevated hover:text-ink"
          >
            <X size={14} />
          </button>
        </div>

        <div className="max-h-[360px] overflow-y-auto px-5 py-4">
          {dusty.length === 0 ? (
            <p className="py-10 text-center text-[14px] text-ink-secondary">
              No dusty captures. Everything has been touched within the last 30 days.
            </p>
          ) : (
            <ul className="space-y-2">
              {dusty.map((c) => {
                const checked = selected[c.id] !== false;
                const ageDays = Math.floor(
                  (Math.floor(Date.now() / 1000) - (c.touchedAt || c.createdAt)) / 86400
                );
                return (
                  <li
                    key={c.id}
                    className="flex items-center justify-between gap-3 rounded-xl border border-line bg-surface/70 px-3.5 py-2.5"
                  >
                    <button
                      type="button"
                      onClick={() =>
                        setSelected((s) => ({ ...s, [c.id]: !checked }))
                      }
                      className="flex min-w-0 flex-1 items-center gap-2.5 text-left"
                    >
                      <span
                        className={`flex h-4 w-4 shrink-0 items-center justify-center rounded border ${
                          checked
                            ? 'border-accent bg-accent text-accent-ink'
                            : 'border-line-strong'
                        }`}
                      >
                        {checked && <Check size={11} />}
                      </span>
                      <span className="truncate text-[13.5px] text-ink">
                        {c.title || c.content.slice(0, 64)}
                      </span>
                    </button>

                    <div className="flex shrink-0 items-center gap-2">
                      <span className="font-mono text-[11px] text-ink-muted">
                        {ageDays}d
                      </span>
                      <button
                        type="button"
                        onClick={() => void restore(c.id)}
                        className="rounded-md border border-line px-2 py-0.5 text-[11px] text-ink-secondary hover:border-line-strong hover:text-ink"
                      >
                        Keep
                      </button>
                    </div>
                  </li>
                );
              })}
            </ul>
          )}
        </div>

        {dusty.length > 0 && (
          <div className="flex items-center justify-between gap-3 border-t border-line px-5 py-3.5">
            <span className="font-mono text-[11.5px] text-ink-muted">
              {chosenIds.length} selected
            </span>
            <div className="flex items-center gap-2">
              <button
                type="button"
                disabled={sweeping || chosenIds.length === 0}
                onClick={() => void sweepDusty('archive', chosenIds)}
                className="inline-flex h-9 items-center gap-1.5 rounded-lg border border-line-strong bg-surface px-3.5 text-[12.5px] font-medium text-ink hover:border-accent disabled:opacity-40"
              >
                <Archive size={13} />
                Archive ({chosenIds.length})
              </button>
              <button
                type="button"
                disabled={sweeping || chosenIds.length === 0}
                onClick={() => void sweepDusty('delete', chosenIds)}
                className="inline-flex h-9 items-center gap-1.5 rounded-lg bg-danger/15 px-3.5 text-[12.5px] font-medium text-danger hover:bg-danger/25 disabled:opacity-40"
              >
                <Trash2 size={13} />
                Prune permanently
              </button>
            </div>
          </div>
        )}
      </div>
    </div>
  );
}
