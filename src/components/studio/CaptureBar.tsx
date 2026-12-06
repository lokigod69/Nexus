'use client';

import { useCallback, useEffect, useRef, useState } from 'react';
import { ArrowRight, Sparkles } from 'lucide-react';
import { useNexusStore } from '@/stores/nexusStore';
import { useSkinStore } from '@/stores/skinStore';

const URL_RE = /^https?:\/\/\S+$/i;

/**
 * Dual-personality Capture Bar:
 * - Liquid Prism / Velvet Pour / Porcelain: floating glossy crystal glass pill bar
 *   that fires a physical WebGL liquid ripple (`triggerLiquidPulse`) on capture!
 * - X Signal: authentic X.com inline composer at top of the 640px bordered feed column
 *   with circular avatar dot, 0-tokens switch, and crisp white rounded `Capture` pill.
 */
export function CaptureBar({ initialText = '' }: { initialText?: string }) {
  const [value, setValue] = useState(initialText);
  const [autoAi, setAutoAi] = useState(false);
  const [focused, setFocused] = useState(false);
  const inputRef = useRef<HTMLTextAreaElement>(null);

  const capture = useNexusStore((s) => s.capture);
  const skin = useSkinStore((s) => s.skin);
  const triggerLiquidPulse = useSkinStore((s) => s.triggerLiquidPulse);

  const autosize = useCallback(() => {
    const el = inputRef.current;
    if (!el) return;
    el.style.height = 'auto';
    el.style.height = `${Math.min(Math.max(el.scrollHeight, 44), 260)}px`;
  }, []);

  useEffect(() => {
    autosize();
  }, [value, autosize]);

  const submit = useCallback(
    async (text: string) => {
      const trimmed = text.trim();
      if (!trimmed) return;
      setValue('');
      triggerLiquidPulse();
      const ok = await capture(trimmed, autoAi);
      if (!ok) setValue(trimmed);
    },
    [capture, autoAi, triggerLiquidPulse]
  );

  const handleKeyDown = (e: React.KeyboardEvent<HTMLTextAreaElement>) => {
    if ((e.metaKey || e.ctrlKey) && e.key === 'Enter') {
      e.preventDefault();
      void submit(value);
      return;
    }
    if (e.key === 'Enter' && !e.shiftKey && !value.includes('\n')) {
      e.preventDefault();
      void submit(value);
    }
  };

  const handlePaste = (e: React.ClipboardEvent<HTMLTextAreaElement>) => {
    const pasted = e.clipboardData.getData('text').trim();
    if (!value.trim() && URL_RE.test(pasted)) {
      e.preventDefault();
      void submit(pasted);
    }
  };

  const isX = skin === 'x';
  const hasValue = value.trim().length > 0;

  if (isX) {
    return (
      <form
        onSubmit={(e) => {
          e.preventDefault();
          void submit(value);
        }}
        className="border-b border-line px-4 py-3.5"
      >
        <div className="flex items-start gap-3">
          <span
            aria-hidden
            className="mt-1 flex h-10 w-10 shrink-0 items-center justify-center rounded-full bg-elevated font-display text-[15px] font-bold text-ink ring-1 ring-line"
          >
            N
          </span>
          <div className="min-w-0 flex-1">
            <label htmlFor="nexus-capture-input" className="sr-only">
              Drop a link, X post, or thought
            </label>
            <textarea
              ref={inputRef}
              id="nexus-capture-input"
              rows={2}
              value={value}
              onFocus={() => setFocused(true)}
              onBlur={() => setFocused(false)}
              onChange={(e) => setValue(e.target.value)}
              onKeyDown={handleKeyDown}
              onPaste={handlePaste}
              placeholder="Drop a link, X post, or thought…"
              className="min-h-[52px] w-full resize-none overflow-hidden bg-transparent pt-1.5 text-[17px] leading-snug text-ink placeholder:text-ink-muted"
            />
            <div className="mt-2 flex items-center justify-end gap-3 border-t border-line/60 pt-2.5">
              <button
                type="button"
                role="switch"
                aria-checked={autoAi}
                onClick={() => setAutoAi((v) => !v)}
                className={`inline-flex h-8 items-center gap-2 rounded-full border px-3 font-mono text-[11.5px] transition-colors ${
                  autoAi
                    ? 'border-accent/60 bg-accent/15 text-accent'
                    : 'border-line text-ink-muted hover:border-line-strong hover:text-ink-secondary'
                }`}
              >
                <span
                  aria-hidden
                  className={`h-2.5 w-2.5 rounded-full transition-colors ${
                    autoAi ? 'bg-accent' : 'bg-ink-muted/60'
                  }`}
                />
                <span>{autoAi ? 'AI enrich' : '0 tokens'}</span>
              </button>

              <button
                type="submit"
                disabled={!hasValue}
                data-cuelume-press
                data-cuelume-release
                className="h-9 rounded-full bg-[#eff3f4] px-5 text-[14px] font-bold text-black hover:bg-white disabled:opacity-45"
              >
                Capture
              </button>
            </div>
          </div>
        </div>
      </form>
    );
  }

  return (
    <form
      onSubmit={(e) => {
        e.preventDefault();
        void submit(value);
      }}
      className="mx-auto w-full max-w-[680px]"
    >
      <div
        className={`crystal-surface relative flex items-start gap-2 rounded-[22px] border px-4 py-2 transition-all duration-200 ${
          focused
            ? 'border-accent/60 shadow-[var(--nx-shadow-row)]'
            : 'border-line hover:border-line-strong'
        }`}
      >
        <label htmlFor="nexus-capture-input" className="sr-only">
          Drop a link, X post, or thought
        </label>
        <textarea
          ref={inputRef}
          id="nexus-capture-input"
          rows={1}
          value={value}
          onFocus={() => setFocused(true)}
          onBlur={() => setFocused(false)}
          onChange={(e) => setValue(e.target.value)}
          onKeyDown={handleKeyDown}
          onPaste={handlePaste}
          placeholder="Drop a link, X post, or thought…"
          className="min-h-[44px] flex-1 resize-none overflow-hidden bg-transparent py-2.5 text-[15px] leading-snug text-ink placeholder:text-ink-muted sm:text-[15.5px]"
        />

        <div className="flex shrink-0 items-center gap-1.5 pt-1.5 sm:gap-2">
          <button
            type="button"
            role="switch"
            aria-checked={autoAi}
            onClick={() => setAutoAi((v) => !v)}
            title={
              autoAi
                ? 'Immediate AI enrichment on save — click to switch to free auto-harvest'
                : 'Free deterministic harvest (0 LLM tokens) — click to enable instant AI enrichment'
            }
            className={`flex h-8 items-center gap-1.5 rounded-full px-2.5 font-mono text-[11px] transition-colors ${
              autoAi
                ? 'bg-[var(--nx-accent-soft)] text-accent'
                : 'text-ink-muted hover:bg-elevated/70 hover:text-ink-secondary'
            }`}
          >
            {autoAi && <Sparkles size={11} />}
            {autoAi ? (
              <span>AI enrich</span>
            ) : (
              <span>
                0 tokens<span className="hidden sm:inline"> · auto-harvest</span>
              </span>
            )}
          </button>

          {hasValue && (
            <button
              type="submit"
              data-cuelume-press
              data-cuelume-release
              aria-label="Capture"
              className="flex h-8 w-8 items-center justify-center rounded-full bg-accent text-accent-ink hover:bg-accent-strong"
            >
              <ArrowRight size={15} />
            </button>
          )}
        </div>
      </div>
    </form>
  );
}
