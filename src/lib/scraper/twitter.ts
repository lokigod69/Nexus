import type { ScrapedContent } from '@/types';

export function isTwitterUrl(url: string): boolean {
  return /(?:x\.com|twitter\.com)\/[^/]+\/status\/\d+/.test(url);
}

const URL_IN_TEXT_RE = /https?:\/\/[^\s)>"']+/gi;

function extractEmbeddedUrls(text: string, selfUrl: string): string[] {
  const matches = text.match(URL_IN_TEXT_RE) || [];
  const cleaned = matches
    .map((u) => u.replace(/[.,;:!?]+$/, ''))
    .filter((u) => u !== selfUrl && !/(?:t\.co|x\.com|twitter\.com)\//i.test(u));
  return [...new Set(cleaned)].slice(0, 5);
}

export async function scrapeTwitter(url: string): Promise<ScrapedContent> {
  const match = url.match(/(?:x\.com|twitter\.com)\/([^/]+)\/status\/(\d+)/);
  if (!match) throw new Error('Not a valid X/Twitter URL');

  const [, username, tweetId] = match;
  const apiUrl = `https://api.fxtwitter.com/${username}/status/${tweetId}`;

  let response: Response | undefined;
  let attempt = 0;
  const maxAttempts = 3;

  while (attempt < maxAttempts) {
    attempt++;
    response = await fetch(apiUrl, { signal: AbortSignal.timeout(8000) });
    if (response.ok) break;
    if (attempt >= maxAttempts) throw new Error(`FixTweet API error: ${response.status}`);
    await new Promise((r) => setTimeout(r, 800 * attempt));
  }

  const data = await response!.json();
  const tweet = data.tweet;

  if (!tweet) throw new Error('Tweet not found');

  let ogImage: string | null = null;
  if (tweet.media?.photos?.length > 0) {
    ogImage = tweet.media.photos[0].url;
  } else if (tweet.media?.videos?.length > 0) {
    ogImage = tweet.media.videos[0].thumbnail_url;
  }

  const tweetText: string = tweet.text || '';
  const quotedText: string | undefined = tweet.quote?.text || undefined;
  const quotedAuthor: string | undefined = tweet.quote?.author?.screen_name || undefined;

  // Collect expanded URLs from both tweet text, facets/entities if present, and quote
  const embeddedUrls = extractEmbeddedUrls(
    `${tweetText}\n${quotedText || ''}`,
    url
  );

  const authorName: string = tweet.author?.name || username;
  const handle: string = tweet.author?.screen_name || username;

  const content = [
    `# ${authorName} (@${handle})`,
    '',
    tweetText,
    '',
    tweet.media?.photos?.length
      ? `Images: ${tweet.media.photos.map((p: { url: string }) => p.url).join(', ')}`
      : '',
    '',
    `Posted: ${tweet.created_at || 'unknown'}`,
    `Likes: ${tweet.likes || 0} | Retweets: ${tweet.retweets || 0} | Replies: ${tweet.replies || 0}`,
    '',
    quotedText
      ? `> Quoted @${quotedAuthor || 'unknown'}: ${quotedText}`
      : '',
    embeddedUrls.length > 0
      ? `\nLinked URLs:\n${embeddedUrls.map((u) => `- ${u}`).join('\n')}`
      : '',
  ]
    .filter(Boolean)
    .join('\n');

  // Clean headline: first line or first ~88 chars of the tweet text without noisy quotes
  const firstSentence = tweetText
    .replace(URL_IN_TEXT_RE, '')
    .replace(/\s+/g, ' ')
    .trim();
  const cleanTitle =
    firstSentence.length > 0
      ? firstSentence.length > 88
        ? `${firstSentence.substring(0, 85).trimEnd()}…`
        : firstSentence
      : `${authorName} (@${handle})`;

  return {
    title: cleanTitle,
    content,
    description: firstSentence.substring(0, 220) || tweetText.substring(0, 220),
    url,
    siteName: 'X',
    ogImage: ogImage || tweet.author?.avatar_url || undefined,
    favicon: tweet.author?.avatar_url || undefined,
    author: `@${handle}`,
    publishedDate: tweet.created_at || undefined,
    meta: {
      sourceType: 'x',
      handle: `@${handle}`,
      likes: typeof tweet.likes === 'number' ? tweet.likes : undefined,
      retweets: typeof tweet.retweets === 'number' ? tweet.retweets : undefined,
      quotedAuthor: quotedAuthor ? `@${quotedAuthor}` : undefined,
      quotedText: quotedText?.substring(0, 400),
      embeddedUrls: embeddedUrls.length > 0 ? embeddedUrls : undefined,
    },
  };
}
