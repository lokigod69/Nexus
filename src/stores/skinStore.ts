'use client';

import { create } from 'zustand';
import type { SkinId } from '@/types';

export interface SkinMeta {
  id: SkinId;
  name: string;
  tagline: string;
  /** CSS background (gradient or solid) rendered on the jewel swatch orb */
  swatchCss: string;
  dark: boolean;
}

export const SKINS: SkinMeta[] = [
  {
    id: 'prism',
    name: 'Liquid Prism',
    tagline: 'Color-expressionist pastel liquid pour · glossy crystal glass',
    swatchCss:
      'conic-gradient(from 30deg, #8cf0ff, #d8b4fe, #ff99d6, #ffb5a7, #a8f5e0, #8cf0ff)',
    dark: false,
  },
  {
    id: 'velvet',
    name: 'Velvet Pour',
    tagline: 'Midnight liquid obsidian · iridescent pastel glass gloss',
    swatchCss:
      'radial-gradient(circle at 30% 30%, #6ff7ff 0%, #c06cff 48%, #0a0a14 95%)',
    dark: true,
  },
  {
    id: 'x',
    name: 'X Signal',
    tagline: 'Pure OLED #000000 feed · crisp X.com timeline velocity',
    swatchCss: '#000000',
    dark: true,
  },
  {
    id: 'porcelain',
    name: 'Porcelain Glass',
    tagline: 'Gallery alabaster micro-dot · optical sapphire glass',
    swatchCss: 'linear-gradient(135deg, #ffffff 10%, #c8dbf6 55%, #295ca8 100%)',
    dark: false,
  },
];

const STORAGE_KEY = 'nexus-skin-v2';

function isValidSkin(val: string | null): val is SkinId {
  return val === 'prism' || val === 'velvet' || val === 'x' || val === 'porcelain';
}

function readStoredSkin(): SkinId {
  if (typeof window === 'undefined') return 'prism';
  try {
    const val = window.localStorage.getItem(STORAGE_KEY);
    if (isValidSkin(val)) return val;
  } catch {
    // private mode
  }
  return 'prism';
}

interface SkinState {
  skin: SkinId;
  hydrated: boolean;
  pulseNonce: number;
  hydrate: () => void;
  setSkin: (skin: SkinId) => void;
  triggerLiquidPulse: () => void;
}

export const useSkinStore = create<SkinState>((set) => ({
  skin: 'prism',
  hydrated: false,
  pulseNonce: 0,
  hydrate: () => {
    const saved = readStoredSkin();
    if (typeof document !== 'undefined') {
      document.documentElement.dataset.skin = saved;
    }
    set({ skin: saved, hydrated: true });
  },
  setSkin: (skin) => {
    if (typeof document !== 'undefined') {
      document.documentElement.dataset.skin = skin;
    }
    try {
      window.localStorage.setItem(STORAGE_KEY, skin);
    } catch {
      // ignore
    }
    set({ skin });
  },
  triggerLiquidPulse: () => set((s) => ({ pulseNonce: s.pulseNonce + 1 })),
}));
