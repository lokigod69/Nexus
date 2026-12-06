'use client';

import { useEffect, useMemo, useRef, useState } from 'react';
import { ArrowRight, Search, Sparkles, X } from 'lucide-react';
import { useNexusStore } from '@/stores/nexusStore';
import { SourceGlyph } from './SourceGlyph';

/**
 * Calm ⌘K Command Palette unifying Instant SQL Search and Ask Nexus (one-shot
 * grounded Q&A over capture history, zero embeddings, zero chat bloat).
 */
export function CommandOverlay() {
  const open = useNexusStore((s) => s.commandOpen);
  const tab = useNexusStore((s) => s.commandTab);
  const setCommandOpen = useNexusStore((s) => s.setCommandOpen);
  const setCommandTab = useNexusStore((s) => s.setCommandTab);
  const searchQuery = useNexusStore((s) => s.searchQuery);
  const setSearchQuery = useNexusStore((s) => s.setSearchQuery);
  const captures = useNexusStore((s) => s.captures);
  const projects = useNexusStore((s) => s.projects);
  const setView = useNexusStore((s) => s.setView);
  const setSelectedId = useNexusStore((s) => s.setSelectedId);
  const setStreamFilter = useNexusStore((s) => s.setStreamFilter);

  const ask = useNexusStore((s) => s.ask);
  const asking = useNexusStore((s) => s.asking);
  const askResult = useNexusStore((s) => s.askResult);
  const askError = useNexusStore((s) => s.askError);
  const clearAsk = useNexusStore((s) => s.clearAsk);

  const [question, setQuestion] = useState('');
  const inputRef = useRef<HTMLInputElement>(null);

  useEffect(() => {
    if (open) {
      requestAnimationFrame(() => inputRef.current?.focus());
    }
  }, [open, tab]);

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setCommandOpen(false);
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open, setCommandOpen]);

  const projectMap = useMemo(
    () => new Map(projects.map((p) => [p.slug, p.name])),
    [projects]
  );

  const matches = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    if (!q) return captures.slice(0, 8);
    return captures
      .filter((c) => {
        const hay = [
          c.title,
          c.summary,
          c.takeaway,
          c.content,
          c.source,
          c.author,
          c.tags.join(' '),
          c.projects.join(' '),
        ]
          .filter(Boolean)
          .join(' ')
          .toLowerCase();
        return hay.includes(q);
      })
      .slice(0, 14);
  }, [captures, searchQuery]);

  if (!open) return null;

  const jumpToCapture = (id: string) => {
    setCommandOpen(false);
    setStreamFilter('all');
    setView('stream');
    setSelectedId(id);
    requestAnimationFrame(() => {
      document.getElementById(`capture-${id}`)?.scrollIntoView({
        block: 'center',
        behavior: 'smooth',
      });
    });
  };

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label="Search or Ask Nexus"
      className="fixed inset-0 z-50 flex items-start justify-center bg-black/45 px-4 pt-[12vh] backdrop-blur-xs"
      onClick={() => setCommandOpen(false)}
    >
      <div
        className="glass-panel w-full max-w-[600px] overflow-hidden rounded-2xl border border-line"
        onClick={(e) => e.stopPropagation()}
      >
        {/* Mode switcher + close */}
        <div className="flex items-center justify-between border-b border-line px-3 py-2">
          <div className="flex items-center gap-1">
            <button
              type="button"
              onClick={() => setCommandTab('search')}
              className={`flex h-8 items-center gap-1.5 rounded-lg px-2.5 text-[12.5px] font-medium ${
                tab === 'search'
                  ? 'bg-elevated text-ink'
                  : 'text-ink-muted hover:text-ink-secondary'
              }`}
            >
              <Search size={13} />
              Search
            </button>
            <button
              type="button"
              onClick={() => setCommandTab('ask')}
              className={`flex h-8 items-center gap-1.5 rounded-lg px-2.5 text-[12.5px] font-medium ${
                tab === 'ask'
                  ? 'bg-elevated text-ink'
                  : 'text-ink-muted hover:text-ink-secondary'
              }`}
            >
              <Sparkles size={13} className="text-accent" />
              Ask Nexus
            </button>
          </div>

          <button
            type="button"
            onClick={() => setCommandOpen(false)}
            aria-label="Close"
            className="flex h-7 w-7 items-center justify-center rounded-lg text-ink-muted hover:bg-elevated hover:text-ink"
          >
            <X size={14} />
          </button>
        </div>

        {tab === 'search' ? (
          <div>
            <div className="flex items-center gap-2.5 border-b border-line/70 px-4 py-3">
              <Search size={15} className="text-ink-muted" />
              <input
                ref={inputRef}
                type="search"
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                placeholder="Search titles, summaries, tags, drawers…"
                className="w-full bg-transparent text-[15px] text-ink placeholder:text-ink-muted"
              />
            </div>

            <ul className="max-h-[360px] divide-y divide-line/50 overflow-y-auto p-2">
              {matches.length === 0 ? (
                <li className="px-3 py-10 text-center text-[13.5px] text-ink-muted">
                  No captures match &ldquo;{searchQuery}&rdquo;. Try Ask Nexus.
                </li>
              ) : (
                matches.map((c) => (
                  <li key={c.id}>
                    <button
                      type="button"
                      onClick={() => jumpToCapture(c.id)}
                      className="flex w-full items-center justify-between gap-3 rounded-xl px-3 py-2.5 text-left hover:bg-elevated/80"
                    >
                      <div className="flex min-w-0 items-center gap-2.5">
                        <SourceGlyph capture={c} size={13} className="shrink-0 text-ink-muted" />
                        <span className="truncate text-[14px] text-ink">
                          {c.title || c.content.slice(0, 72)}
                        </span>
                      </div>
                      <span className="shrink-0 font-mono text-[11px] text-ink-muted">
                        {c.projects[0]
                          ? projectMap.get(c.projects[0]) || c.projects[0]
                          : c.status}
                      </span>
                    </button>
                  </li>
                ))
              )}
            </ul>
          </div>
        ) : (
          <div className="p-4">
            <form
              onSubmit={(e) => {
                e.preventDefault();
                void ask(question);
              }}
              className="flex items-center gap-2"
            >
              <input
                ref={inputRef}
                type="text"
                value={question}
                onChange={(e) => setQuestion(e.target.value)}
                placeholder="Where did that shader repo or lighting list end up?"
                className="h-10 flex-1 rounded-xl border border-line bg-surface px-3.5 text-[14px] text-ink placeholder:text-ink-muted focus:border-accent/55"
              />
              <button
                type="submit"
                disabled={asking || !question.trim()}
                className="flex h-10 items-center gap-1.5 rounded-xl bg-accent px-4 text-[13px] font-semibold text-accent-ink hover:bg-accent-strong disabled:opacity-40"
              >
                {asking ? 'Thinking…' : 'Ask'}
                <ArrowRight size={14} />
              </button>
            </form>

            {askError && (
              <p className="mt-3 rounded-xl border border-danger/30 bg-danger/10 px-3.5 py-2.5 text-[13px] text-danger">
                {askError}
              </p>
            )}

            {askResult && (
              <div className="mt-4 space-y-3">
                <p className="text-pretty text-[14.5px] leading-relaxed text-ink">
                  {askResult.answer}
                </p>
                {askResult.references.length > 0 && (
                  <div className="space-y-1.5 border-t border-line pt-3">
                    <p className="font-mono text-[10.5px] uppercase tracking-wider text-ink-muted">
                      Grounded in
                    </p>
                    {askResult.references.map((r) => (
                      <button
                        key={r.id}
                        type="button"
                        onClick={() => jumpToCapture(r.id)}
                        className="flex w-full items-center justify-between gap-3 rounded-lg border border-line bg-surface/70 px-3 py-2 text-left text-[13px] text-ink-secondary hover:border-line-strong hover:text-ink"
                      >
                        <span className="truncate">{r.title || r.id}</span>
                        <span className="shrink-0 font-mono text-[11px] text-ink-muted">
                          {r.projects[0] || r.status}
                        </span>
                      </button>
                    ))}
                  </div>
                )}
                <button
                  type="button"
                  onClick={() => {
                    clearAsk();
                    setQuestion('');
                  }}
                  className="font-mono text-[11px] text-ink-muted hover:text-ink"
                >
                  Clear answer
                </button>
              </div>
            )}
          </div>
        )}
      </div>
    </div>
  );
}
