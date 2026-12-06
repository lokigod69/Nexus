'use client';

import { create } from 'zustand';
import toast from 'react-hot-toast';
import type {
  AskResponse,
  BrainProject,
  Capture,
  CaptureStatus,
  DigestReport,
  ModelOption,
} from '@/types';
import * as api from './api';
import { AUTO_MODEL, getPreferredModel } from './modelPreference';
import { playCue } from '@/components/sound/sound';

export type StudioView = 'stream' | 'cupboard' | 'constellation';
export type StreamFilter = 'active' | 'all' | CaptureStatus;

const DUSTY_SECONDS = 30 * 86400;

export function isCaptureDusty(c: Capture, nowSec = Math.floor(Date.now() / 1000)): boolean {
  if (c.status === 'archived' || c.status === 'delivered') return false;
  const ref = c.touchedAt || c.createdAt;
  return nowSec - ref >= DUSTY_SECONDS;
}

interface NexusState {
  captures: Capture[];
  projects: BrainProject[];
  models: ModelOption[];
  loaded: boolean;
  projectsLoaded: boolean;

  view: StudioView;
  streamFilter: StreamFilter;
  activeDrawer: string | null; // null = Cupboard overview, 'unsorted' | 'dusty' | 'general' | slug
  selectedId: string | null;

  /** IDs currently running zero-LLM harvest or AI enrich */
  harvestingIds: Record<string, true>;
  enrichingIds: Record<string, true>;

  /** Batch Tidy & Digest state */
  digesting: boolean;
  lastDigest: DigestReport | null;

  /** Command Palette / Quick Search / Ask Nexus */
  commandOpen: boolean;
  commandTab: 'search' | 'ask';
  searchQuery: string;
  asking: boolean;
  askResult: AskResponse | null;
  askError: string | null;

  /** Sweep modal */
  sweepOpen: boolean;
  sweeping: boolean;

  // Actions
  setView: (view: StudioView) => void;
  setStreamFilter: (filter: StreamFilter) => void;
  setActiveDrawer: (slug: string | null) => void;
  setSelectedId: (id: string | null) => void;
  setCommandOpen: (open: boolean, tab?: 'search' | 'ask') => void;
  setCommandTab: (tab: 'search' | 'ask') => void;
  setSearchQuery: (q: string) => void;
  setSweepOpen: (open: boolean) => void;
  dismissDigest: () => void;

  hydrate: () => Promise<void>;
  refreshCaptures: () => Promise<void>;

  /** Create a capture. Default: zero-LLM instant harvest ($0). Pass autoAi=true for instant AI enrich. */
  capture: (content: string, autoAi?: boolean, initialProjects?: string[]) => Promise<boolean>;
  enrich: (id: string, modelId?: string) => Promise<void>;
  digestBatch: (opts?: { ids?: string[]; autoRoute?: boolean }) => Promise<void>;
  route: (id: string, projectSlugs: string[]) => Promise<void>;
  archive: (id: string) => Promise<void>;
  restore: (id: string) => Promise<void>;
  remove: (id: string) => Promise<void>;
  sweepDusty: (action: 'archive' | 'delete', ids?: string[]) => Promise<void>;
  ask: (question: string) => Promise<void>;
  clearAsk: () => void;
}

export const useNexusStore = create<NexusState>((set, get) => ({
  captures: [],
  projects: [],
  models: [],
  loaded: false,
  projectsLoaded: false,

  view: 'stream',
  streamFilter: 'active',
  activeDrawer: null,
  selectedId: null,

  harvestingIds: {},
  enrichingIds: {},

  digesting: false,
  lastDigest: null,

  commandOpen: false,
  commandTab: 'search',
  searchQuery: '',
  asking: false,
  askResult: null,
  askError: null,

  sweepOpen: false,
  sweeping: false,

  setView: (view) => set({ view, selectedId: null }),
  setStreamFilter: (streamFilter) => set({ streamFilter }),
  setActiveDrawer: (activeDrawer) => set({ activeDrawer }),
  setSelectedId: (selectedId) => set({ selectedId }),
  setCommandOpen: (open, tab) =>
    set((s) => ({ commandOpen: open, commandTab: tab ?? s.commandTab })),
  setCommandTab: (commandTab) => set({ commandTab }),
  setSearchQuery: (searchQuery) => set({ searchQuery }),
  setSweepOpen: (sweepOpen) => set({ sweepOpen }),
  dismissDigest: () => set({ lastDigest: null }),

  hydrate: async () => {
    try {
      const [captures, projects, models] = await Promise.all([
        api.listCaptures({ status: 'all', limit: 200 }),
        api.listProjects(),
        api.listModels().catch(() => [] as ModelOption[]),
      ]);
      set({
        captures,
        projects,
        models,
        loaded: true,
        projectsLoaded: true,
      });
    } catch (err) {
      toast.error(err instanceof Error ? err.message : 'Failed to load Nexus');
      set({ loaded: true, projectsLoaded: true });
    }
  },

  refreshCaptures: async () => {
    try {
      const captures = await api.listCaptures({ status: 'all', limit: 200 });
      set({ captures, loaded: true });
    } catch (err) {
      toast.error(err instanceof Error ? err.message : 'Failed to refresh');
    }
  },

  capture: async (content, autoAi = false, initialProjects) => {
    const trimmed = content.trim();
    if (!trimmed) return false;

    const looksLikeUrl = !/\s/.test(trimmed) && /^https?:\/\//i.test(trimmed);
    let source: string | null = null;
    if (looksLikeUrl) {
      try {
        source = new URL(trimmed).hostname.replace(/^www\./, '');
      } catch {
        source = null;
      }
    }

    const tempId = `temp-${Date.now()}`;
    const nowSec = Math.floor(Date.now() / 1000);
    const optimistic: Capture = {
      id: tempId,
      kind: looksLikeUrl ? 'url' : 'text',
      content,
      url: looksLikeUrl ? trimmed : null,
      title: looksLikeUrl ? null : trimmed.split(/\r?\n/)[0]?.slice(0, 90) || null,
      summary: null,
      takeaway: null,
      tags: [],
      suggestedProject: null,
      suggestedReason: null,
      projects: initialProjects || [],
      status: initialProjects?.length ? 'routed' : 'inbox',
      enrichStatus: autoAi ? 'pending' : 'skipped',
      extract: null,
      source,
      author: null,
      ogImage: null,
      meta: {},
      createdAt: nowSec,
      touchedAt: nowSec,
      routedAt: initialProjects?.length ? nowSec : null,
      deliveredAt: null,
    };

    set((s) => ({
      captures: [optimistic, ...s.captures],
      harvestingIds: { ...s.harvestingIds, [tempId]: true },
    }));

    try {
      const created = await api.createCapture(content, {
        skipEnrich: !autoAi,
        projects: initialProjects,
      });

      set((s) => {
        const nextHarvest = { ...s.harvestingIds };
        delete nextHarvest[tempId];
        return {
          captures: s.captures.map((c) => (c.id === tempId ? created : c)),
          harvestingIds: { ...nextHarvest, [created.id]: true },
        };
      });

      // Stage 1: Instant, free zero-LLM harvest (<1s) — always runs!
      api
        .harvestCapture(created.id)
        .then((harvested) => {
          set((s) => {
            const nextH = { ...s.harvestingIds };
            delete nextH[created.id];
            return {
              captures: s.captures.map((c) => (c.id === created.id ? harvested : c)),
              harvestingIds: nextH,
            };
          });
          if (autoAi) {
            void get().enrich(created.id);
          } else {
            playCue('success');
          }
        })
        .catch(() => {
          set((s) => {
            const nextH = { ...s.harvestingIds };
            delete nextH[created.id];
            return { harvestingIds: nextH };
          });
          if (autoAi) void get().enrich(created.id);
        });

      return true;
    } catch (err) {
      set((s) => {
        const nextH = { ...s.harvestingIds };
        delete nextH[tempId];
        return {
          captures: s.captures.filter((c) => c.id !== tempId),
          harvestingIds: nextH,
        };
      });
      toast.error(err instanceof Error ? err.message : 'Failed to capture');
      return false;
    }
  },

  enrich: async (id, explicitModelId) => {
    const pref = getPreferredModel();
    const modelId = explicitModelId ?? (pref === AUTO_MODEL ? undefined : pref);
    set((s) => ({ enrichingIds: { ...s.enrichingIds, [id]: true } }));
    try {
      const updated = await api.enrichCapture(id, modelId);
      set((s) => {
        const next = { ...s.enrichingIds };
        delete next[id];
        return {
          captures: s.captures.map((c) => (c.id === id ? updated : c)),
          enrichingIds: next,
        };
      });
      if (updated.enrichStatus === 'done') playCue('success');
    } catch (err) {
      set((s) => {
        const next = { ...s.enrichingIds };
        delete next[id];
        return { enrichingIds: next };
      });
      toast.error(err instanceof Error ? err.message : 'Enrichment failed');
    }
  },

  digestBatch: async (opts) => {
    if (get().digesting) return;
    set({ digesting: true });
    try {
      const pref = getPreferredModel();
      const modelId = pref === AUTO_MODEL ? undefined : pref;
      const report = await api.runDigest({
        ids: opts?.ids,
        autoRoute: opts?.autoRoute,
        limit: 10,
        ...(modelId ? { modelId } : {}),
      });
      const updatedById = new Map(report.captures.map((c) => [c.id, c]));
      set((s) => ({
        digesting: false,
        lastDigest: report,
        captures: s.captures.map((c) => updatedById.get(c.id) ?? c),
      }));
      if (report.succeeded > 0) playCue('success');
    } catch (err) {
      set({ digesting: false });
      toast.error(err instanceof Error ? err.message : 'Digest failed');
    }
  },

  route: async (id, projectSlugs) => {
    if (projectSlugs.length === 0) return;
    const prev = get().captures;
    const nowSec = Math.floor(Date.now() / 1000);
    set((s) => ({
      captures: s.captures.map((c) =>
        c.id === id
          ? { ...c, projects: projectSlugs, status: 'routed', routedAt: nowSec, touchedAt: nowSec }
          : c
      ),
    }));
    playCue('tick');
    try {
      const updated = await api.updateCapture(id, { projects: projectSlugs });
      set((s) => ({
        captures: s.captures.map((c) => (c.id === id ? updated : c)),
      }));
    } catch (err) {
      set({ captures: prev });
      toast.error(err instanceof Error ? err.message : 'Could not move to drawer');
    }
  },

  archive: async (id) => {
    const prev = get().captures;
    set((s) => ({
      captures: s.captures.map((c) => (c.id === id ? { ...c, status: 'archived' } : c)),
    }));
    try {
      const updated = await api.updateCapture(id, { status: 'archived' });
      set((s) => ({
        captures: s.captures.map((c) => (c.id === id ? updated : c)),
      }));
    } catch (err) {
      set({ captures: prev });
      toast.error(err instanceof Error ? err.message : 'Failed to archive');
    }
  },

  restore: async (id) => {
    const prev = get().captures;
    set((s) => ({
      captures: s.captures.map((c) => (c.id === id ? { ...c, status: 'inbox' } : c)),
    }));
    try {
      const updated = await api.updateCapture(id, { status: 'inbox', touch: true });
      set((s) => ({
        captures: s.captures.map((c) => (c.id === id ? updated : c)),
      }));
    } catch (err) {
      set({ captures: prev });
      toast.error(err instanceof Error ? err.message : 'Failed to restore');
    }
  },

  remove: async (id) => {
    const prev = get().captures;
    set((s) => ({
      captures: s.captures.filter((c) => c.id !== id),
      selectedId: s.selectedId === id ? null : s.selectedId,
    }));
    try {
      await api.deleteCapture(id);
    } catch (err) {
      set({ captures: prev });
      toast.error(err instanceof Error ? err.message : 'Failed to delete');
    }
  },

  sweepDusty: async (action, ids) => {
    set({ sweeping: true });
    try {
      const res = await api.runSweep({ action, ids, olderThanDays: 30 });
      await get().refreshCaptures();
      set({ sweeping: false, sweepOpen: false });
      if (res.affected > 0) playCue('tick');
    } catch (err) {
      set({ sweeping: false });
      toast.error(err instanceof Error ? err.message : 'Sweep failed');
    }
  },

  ask: async (question) => {
    const q = question.trim();
    if (!q) return;
    set({ asking: true, askError: null });
    try {
      const askResult = await api.askNexus(q);
      set({ asking: false, askResult });
    } catch (err) {
      set({
        asking: false,
        askError: err instanceof Error ? err.message : 'Ask unavailable right now',
      });
    }
  },

  clearAsk: () => set({ askResult: null, askError: null }),
}));
