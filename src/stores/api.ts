import type {
  AskResponse,
  BrainProject,
  Capture,
  CaptureStatus,
  ContextResponse,
  CreateCaptureRequest,
  CreateCaptureResponse,
  DigestReport,
  DigestRequest,
  EnrichRequest,
  EnrichResponse,
  HarvestResponse,
  ListCapturesResponse,
  ListModelsResponse,
  ListProjectsResponse,
  ModelOption,
  NoosphereResponse,
  SweepListResponse,
  SweepRequest,
  SweepResponse,
  UpdateCaptureRequest,
  UpdateCaptureResponse,
} from '@/types';

async function request<T>(path: string, init?: RequestInit): Promise<T> {
  const res = await fetch(path, {
    ...init,
    headers: {
      'content-type': 'application/json',
      ...init?.headers,
    },
  });
  if (res.status === 401 && typeof window !== 'undefined') {
    window.location.assign('/');
    throw new Error('Session expired — please sign in again');
  }
  const data = await res.json().catch(() => null);
  if (!res.ok) {
    throw new Error(data?.error || `Request failed (${res.status})`);
  }
  return data as T;
}

export async function listCaptures(opts?: {
  status?: CaptureStatus | 'all';
  q?: string;
  project?: string;
  tag?: string;
  limit?: number;
}): Promise<Capture[]> {
  const params = new URLSearchParams();
  params.set('status', opts?.status ?? 'all');
  params.set('limit', String(opts?.limit ?? 160));
  if (opts?.q?.trim()) params.set('q', opts.q.trim());
  if (opts?.project?.trim()) params.set('project', opts.project.trim());
  if (opts?.tag?.trim()) params.set('tag', opts.tag.trim());
  const data = await request<ListCapturesResponse>(`/api/captures?${params}`);
  return data.captures;
}

export async function createCapture(
  content: string,
  opts?: { skipEnrich?: boolean; projects?: string[]; note?: string }
): Promise<Capture> {
  const body: CreateCaptureRequest = { content };
  if (opts?.skipEnrich) body.skipEnrich = true;
  if (opts?.projects?.length) body.projects = opts.projects;
  if (opts?.note) body.note = opts.note;
  const data = await request<CreateCaptureResponse>('/api/captures', {
    method: 'POST',
    body: JSON.stringify(body),
  });
  return data.capture;
}

export async function harvestCapture(id: string): Promise<Capture> {
  const data = await request<HarvestResponse>(`/api/captures/${id}/harvest`, {
    method: 'POST',
  });
  return data.capture;
}

export async function enrichCapture(id: string, modelId?: string): Promise<Capture> {
  const body: EnrichRequest = modelId ? { modelId } : {};
  const data = await request<EnrichResponse>(`/api/captures/${id}/enrich`, {
    method: 'POST',
    body: JSON.stringify(body),
  });
  return data.capture;
}

export async function runDigest(opts?: DigestRequest): Promise<DigestReport> {
  return request<DigestReport>('/api/digest', {
    method: 'POST',
    body: JSON.stringify(opts ?? {}),
  });
}

export async function listModels(): Promise<ModelOption[]> {
  const data = await request<ListModelsResponse>('/api/models');
  return data.models;
}

export async function updateCapture(
  id: string,
  patch: UpdateCaptureRequest
): Promise<Capture> {
  const data = await request<UpdateCaptureResponse>(`/api/captures/${id}`, {
    method: 'PATCH',
    body: JSON.stringify(patch),
  });
  return data.capture;
}

export async function deleteCapture(id: string): Promise<void> {
  await request<{ ok: true }>(`/api/captures/${id}`, { method: 'DELETE' });
}

export async function listProjects(): Promise<BrainProject[]> {
  const data = await request<ListProjectsResponse>('/api/projects');
  return data.projects;
}

export async function askNexus(question: string): Promise<AskResponse> {
  return request<AskResponse>('/api/ask', {
    method: 'POST',
    body: JSON.stringify({ question }),
  });
}

export async function fetchDusty(days = 30): Promise<SweepListResponse> {
  return request<SweepListResponse>(`/api/captures/sweep?days=${days}`);
}

export async function runSweep(req: SweepRequest): Promise<SweepResponse> {
  return request<SweepResponse>('/api/captures/sweep', {
    method: 'POST',
    body: JSON.stringify(req),
  });
}

export async function fetchContextDrop(opts?: {
  q?: string;
  project?: string;
  ids?: string[];
  recent?: number;
}): Promise<ContextResponse> {
  const params = new URLSearchParams({ format: 'json' });
  if (opts?.q) params.set('q', opts.q);
  if (opts?.project) params.set('project', opts.project);
  if (opts?.ids?.length) params.set('ids', opts.ids.join(','));
  if (opts?.recent) params.set('recent', String(opts.recent));
  return request<ContextResponse>(`/api/context?${params}`);
}

export async function sendToNoosphere(id: string): Promise<NoosphereResponse> {
  return request<NoosphereResponse>(`/api/captures/${id}/noosphere`, {
    method: 'POST',
  });
}
