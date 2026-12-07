import { ScrapedContent } from '@/types';

function decodeHtmlEntities(input: string): string {
  return input
    .replace(/&amp;/gi, '&')
    .replace(/&quot;/gi, '"')
    .replace(/&#x27;|&#39;|&apos;/gi, "'")
    .replace(/&lt;/gi, '<')
    .replace(/&gt;/gi, '>')
    .replace(/&nbsp;/gi, ' ')
    .replace(/&#(\d+);/g, (_, num) => {
      const code = Number(num);
      return Number.isFinite(code) ? String.fromCodePoint(code) : _;
    })
    .replace(/&#x([0-9a-f]+);/gi, (_, hex) => {
      const code = parseInt(hex, 16);
      return Number.isFinite(code) ? String.fromCodePoint(code) : _;
    });
}

export async function scrapeFallback(url: string): Promise<ScrapedContent> {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 15000);

  try {
    const response = await fetch(url, {
      signal: controller.signal,
      headers: { 'User-Agent': 'Mozilla/5.0 (compatible; Nexus/1.0)' },
    });
    const html = await response.text();

    const getMetaContent = (name: string): string | null => {
      const match =
        html.match(
          new RegExp(
            `<meta[^>]*(?:property|name)=["']${name}["'][^>]*content=["']([^"']*)["']`,
            'i'
          )
        ) ||
        html.match(
          new RegExp(
            `<meta[^>]*content=["']([^"']*?)["'][^>]*(?:property|name)=["']${name}["']`,
            'i'
          )
        );
      return match ? decodeHtmlEntities(match[1]).trim() : null;
    };

    const titleMatch = html.match(/<title[^>]*>([^<]*)<\/title>/i);
    const rawTitle =
      getMetaContent('og:title') ||
      (titleMatch?.[1] ? decodeHtmlEntities(titleMatch[1]).trim() : '') ||
      'Untitled';
    const description =
      getMetaContent('og:description') ||
      getMetaContent('description') ||
      undefined;

    return {
      title: rawTitle,
      content: description || '',
      description,
      url,
      siteName: getMetaContent('og:site_name') || undefined,
      ogImage: getMetaContent('og:image') || undefined,
    };
  } finally {
    clearTimeout(timeout);
  }
}
