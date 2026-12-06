import { NexusStudio } from '@/components/studio/NexusStudio';

type SearchParams = Promise<{ text?: string; url?: string; title?: string }>;

/** Combine URL/share parameters into a clean initial capture string. */
function buildInitialText(params: { text?: string; url?: string; title?: string }): string {
  const parts = [params.url, params.text, params.title]
    .map((p) => (typeof p === 'string' ? p.trim() : ''))
    .filter(Boolean);
  return [...new Set(parts)].join('\n');
}

export default async function HomePage({
  searchParams,
}: {
  searchParams: SearchParams;
}) {
  const params = await searchParams;
  const initialText = buildInitialText(params);
  return <NexusStudio initialView="stream" initialText={initialText} />;
}
