import type { ScrapedContent } from '@/types';
import { scrapeTwitter, isTwitterUrl } from './twitter';
import { scrapeGitHub, isGitHubRepoUrl } from './github';
import { scrapeWithFirecrawl } from './firecrawl';
import { scrapeWithJina } from './jina';
import { scrapeFallback } from './fallback';

export interface ScrapeOptions {
  /** When true (default for instant zero-LLM harvest), prefers free zero-credit
   *  harvesters (FixTweet, GitHub REST API, fast HTML OpenGraph, Jina) and
   *  skips paid Firecrawl credits. */
  freeOnly?: boolean;
}

export async function scrape(
  url: string,
  opts: ScrapeOptions = {}
): Promise<ScrapedContent> {
  // 1. X / Twitter → dedicated FixTweet API (free, structured)
  if (isTwitterUrl(url)) {
    try {
      const tweet = await scrapeTwitter(url);
      // Bonus: if the tweet links directly to a GitHub repo, enrich its stars/lang for free!
      const ghLink = tweet.meta?.embeddedUrls?.find((u) => isGitHubRepoUrl(u));
      if (ghLink) {
        try {
          const gh = await scrapeGitHub(ghLink);
          tweet.meta = {
            ...tweet.meta,
            repoFullName: gh.meta?.repoFullName,
            stars: gh.meta?.stars,
            language: gh.meta?.language,
            topics: gh.meta?.topics,
          };
          tweet.content += `\n\n## Embedded GitHub Repo\n${gh.content.substring(0, 2000)}`;
        } catch {
          // Non-fatal
        }
      }
      return tweet;
    } catch (error) {
      console.warn('[scraper] FixTweet failed, falling back to Jina:', error);
    }
    try {
      const og = await scrapeFallback(url);
      if (og.ogImage || (og.description && og.description.length > 10)) {
        const handleMatch = url.match(/(?:x\.com|twitter\.com)\/([^/]+)\/status\//i);
        const handle = handleMatch ? `@${handleMatch[1]}` : undefined;
        return {
          ...og,
          author: handle || og.author,
          meta: { sourceType: 'x', ...(handle ? { handle } : {}), ...og.meta },
        };
      }
    } catch (error) {
      console.warn('[scraper] OG fallback failed for X, trying Jina:', error);
    }
    try {
      return await scrapeWithJina(url);
    } catch (error) {
      console.warn('[scraper] Jina scrape failed, falling back to HTML:', error);
    }
    return await scrapeFallback(url);
  }

  // 2. GitHub repo → dedicated GitHub REST API (free, stars/lang/topics/README)
  if (isGitHubRepoUrl(url)) {
    try {
      return await scrapeGitHub(url);
    } catch (error) {
      console.warn('[scraper] GitHub API failed, falling back to HTML/Jina:', error);
    }
  }

  // 3. Free-first fast path for instant deterministic harvest
  if (opts.freeOnly) {
    try {
      const og = await scrapeFallback(url);
      if (og.title && og.title !== 'Untitled') {
        return { ...og, meta: { sourceType: 'web', ...og.meta } };
      }
    } catch {
      // fall through to Jina
    }
    try {
      const jina = await scrapeWithJina(url);
      return { ...jina, meta: { sourceType: 'web', ...jina.meta } };
    } catch {
      return await scrapeFallback(url);
    }
  }

  // 4. Full scrape path (used during deep AI enrichment)
  try {
    return await scrapeWithFirecrawl(url);
  } catch (error) {
    console.warn('[scraper] Firecrawl failed, falling back to Jina:', error);
  }

  try {
    return await scrapeWithJina(url);
  } catch (error) {
    console.warn('[scraper] Jina failed, falling back to HTML:', error);
  }

  return await scrapeFallback(url);
}
