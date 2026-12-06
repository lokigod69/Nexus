'use client';

import type { Capture } from '@/types';

/**
 * Minimalist custom SVG glyphs for capture sources — ultra-quiet monochrome
 * symbols matching the Design OS renders (X mark, GitHub mark, Globe,
 * Lexicon lines, Note dot).
 */
export function SourceGlyph({
  capture,
  size = 14,
  className = 'text-ink-muted',
}: {
  capture: Pick<Capture, 'kind' | 'source' | 'url' | 'meta'>;
  size?: number;
  className?: string;
}) {
  const type =
    capture.meta?.sourceType ||
    (capture.source?.includes('x.com') || capture.source?.includes('twitter.com')
      ? 'x'
      : capture.source?.includes('github.com')
        ? 'github'
        : capture.kind === 'url'
          ? 'web'
          : 'note');

  if (type === 'x') {
    return (
      <svg
        width={size}
        height={size}
        viewBox="0 0 16 16"
        fill="currentColor"
        aria-hidden
        className={className}
      >
        <path d="M9.4 6.8 14.5 1h-1.2L8.9 6 5.4 1H1.2l5.3 7.7L1.2 15h1.2l4.7-5.4L10.8 15H15L9.4 6.8Zm-1.7 1.9-.6-.8L2.8 1.9h1.9l3.5 5 .6.8 4.5 6.4h-1.9L7.7 8.7Z" />
      </svg>
    );
  }

  if (type === 'github') {
    return (
      <svg
        width={size}
        height={size}
        viewBox="0 0 16 16"
        fill="currentColor"
        aria-hidden
        className={className}
      >
        <path
          fillRule="evenodd"
          clipRule="evenodd"
          d="M8 1.2a6.8 6.8 0 0 0-2.15 13.25c.34.06.46-.15.46-.33v-1.26c-1.88.41-2.28-.8-2.28-.8-.31-.78-.75-.99-.75-.99-.62-.42.05-.41.05-.41.68.05 1.04.7 1.04.7.61 1.04 1.6.74 1.99.56.06-.44.24-.74.43-.91-1.5-.17-3.08-.75-3.08-3.34 0-.74.26-1.34.7-1.81-.07-.17-.3-.86.07-1.79 0 0 .57-.18 1.87.69a6.5 6.5 0 0 1 3.4 0c1.3-.87 1.87-.69 1.87-.69.37.93.14 1.62.07 1.79.44.47.7 1.07.7 1.81 0 2.6-1.58 3.17-3.09 3.33.24.21.46.63.46 1.27v1.88c0 .18.12.4.47.33A6.8 6.8 0 0 0 8 1.2Z"
        />
      </svg>
    );
  }

  if (type === 'lexicon') {
    return (
      <svg
        width={size}
        height={size}
        viewBox="0 0 16 16"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.4"
        strokeLinecap="round"
        aria-hidden
        className={className}
      >
        <path d="M2.5 4h11M2.5 8h8.5M2.5 12h6.5" />
      </svg>
    );
  }

  if (type === 'web') {
    return (
      <svg
        width={size}
        height={size}
        viewBox="0 0 16 16"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.3"
        aria-hidden
        className={className}
      >
        <circle cx="8" cy="8" r="6" />
        <ellipse cx="8" cy="8" rx="2.7" ry="6" />
        <path d="M2.3 8h11.4" />
      </svg>
    );
  }

  // Note dot
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 16 16"
      fill="currentColor"
      aria-hidden
      className={className}
    >
      <circle cx="8" cy="8" r="3" />
    </svg>
  );
}
