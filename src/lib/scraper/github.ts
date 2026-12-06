import type { ScrapedContent } from '@/types';

const GITHUB_REPO_RE =
  /^https?:\/\/(?:www\.)?github\.com\/([A-Za-z0-9_.-]+)\/([A-Za-z0-9_.-]+)(?:\/(?:tree|blob)\/([^/]+)\/(.+))?(?:[/?#].*)?$/i;

const RESERVED_OWNERS = new Set([
  'settings',
  'explore',
  'trending',
  'topics',
  'collections',
  'events',
  'sponsors',
  'notifications',
  'login',
  'signup',
  'pricing',
  'features',
  'enterprise',
  'orgs',
  'search',
]);

export function isGitHubRepoUrl(url: string): boolean {
  const m = url.match(GITHUB_REPO_RE);
  if (!m) return false;
  return !RESERVED_OWNERS.has(m[1].toLowerCase());
}

function cleanRepoName(raw: string): string {
  return raw.replace(/\.git$/i, '');
}

/**
 * Deterministic, zero-LLM, zero-Firecrawl GitHub repository harvester.
 * Uses the public GitHub REST API (+ optional GITHUB_TOKEN for higher rate limit)
 * and fetches a trimmed README excerpt.
 */
export async function scrapeGitHub(url: string): Promise<ScrapedContent> {
  const match = url.match(GITHUB_REPO_RE);
  if (!match) throw new Error('Not a valid GitHub repository URL');

  const owner = match[1];
  const repo = cleanRepoName(match[2]);
  const fullName = `${owner}/${repo}`;

  const headers: Record<string, string> = {
    Accept: 'application/vnd.github+json',
    'User-Agent': 'Nexus-Harvester/3.0',
  };
  if (process.env.GITHUB_TOKEN) {
    headers.Authorization = `Bearer ${process.env.GITHUB_TOKEN}`;
  }

  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 10000);

  try {
    const repoRes = await fetch(`https://api.github.com/repos/${owner}/${repo}`, {
      headers,
      signal: controller.signal,
    });
    if (!repoRes.ok) {
      throw new Error(`GitHub API error: ${repoRes.status}`);
    }
    const data = await repoRes.json();

    const description: string = typeof data.description === 'string' ? data.description.trim() : '';
    const stars: number = typeof data.stargazers_count === 'number' ? data.stargazers_count : 0;
    const language: string | undefined = typeof data.language === 'string' ? data.language : undefined;
    const topics: string[] = Array.isArray(data.topics)
      ? data.topics.filter((t: unknown): t is string => typeof t === 'string').slice(0, 8)
      : [];
    const defaultBranch: string = typeof data.default_branch === 'string' ? data.default_branch : 'main';

    // Best-effort raw README fetch (zero API quota cost)
    let readmeSnippet = '';
    try {
      const readmeRes = await fetch(
        `https://raw.githubusercontent.com/${owner}/${repo}/${defaultBranch}/README.md`,
        { signal: AbortSignal.timeout(5000) }
      );
      if (readmeRes.ok) {
        const text = await readmeRes.text();
        readmeSnippet = text
          .replace(/!\[[^\]]*\]\([^)]*\)/g, '') // strip badge images
          .replace(/<[^>]+>/g, ' ')
          .replace(/\n{3,}/g, '\n\n')
          .trim()
          .substring(0, 5000);
      }
    } catch {
      // README fetch is purely additive
    }

    const title = description
      ? `${repo} — ${description.substring(0, 96)}`
      : fullName;

    const metaLine = [
      `★ ${stars.toLocaleString('en-US')}`,
      language,
      topics.length > 0 ? topics.slice(0, 5).join(', ') : '',
    ]
      .filter(Boolean)
      .join(' · ');

    const content = [
      `# ${fullName}`,
      metaLine ? `> ${metaLine}` : '',
      description,
      readmeSnippet ? `\n## README Excerpt\n\n${readmeSnippet}` : '',
    ]
      .filter(Boolean)
      .join('\n\n');

    return {
      title,
      content,
      description: description || `${fullName}${language ? ` (${language})` : ''}`,
      url,
      siteName: 'GitHub',
      author: owner,
      ogImage: data.owner?.avatar_url || undefined,
      publishedDate: data.pushed_at || data.updated_at || undefined,
      meta: {
        sourceType: 'github',
        repoFullName: fullName,
        stars,
        language,
        topics,
      },
    };
  } finally {
    clearTimeout(timeout);
  }
}
