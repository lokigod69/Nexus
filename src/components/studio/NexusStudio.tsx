'use client';

import { useEffect } from 'react';
import { useNexusStore, type StreamFilter, type StudioView } from '@/stores/nexusStore';
import { useSkinStore } from '@/stores/skinStore';
import { LiquidPourCanvas } from './LiquidPourCanvas';
import { StudioHeader } from './StudioHeader';
import { StreamView } from './StreamView';
import { CupboardView } from './CupboardView';
import { ConstellationView } from './ConstellationView';
import { CommandOverlay } from './CommandOverlay';
import { SweepModal } from './SweepModal';

interface NexusStudioProps {
  initialView?: StudioView;
  initialFilter?: StreamFilter;
  initialDrawer?: string | null;
  initialText?: string;
}

/**
 * Single-surface Nexus v3.5 Studio uniting Stream, The Cupboard, and the
 * 2D Constellation Map across 4 radically distinct worlds:
 *   - Liquid Prism (live WebGL2 color-expressionist pastel liquid pour + crystal glass)
 *   - Velvet Pour  (live WebGL2 midnight oil-on-water pastel gloss)
 *   - X Signal     (pure OLED #000000 X.com timeline craft)
 *   - Porcelain    (gallery micro-dot alabaster + sapphire glass)
 */
export function NexusStudio({
  initialView = 'stream',
  initialFilter = 'active',
  initialDrawer = null,
  initialText = '',
}: NexusStudioProps) {
  const hydrateSkin = useSkinStore((s) => s.hydrate);
  const hydrateNexus = useNexusStore((s) => s.hydrate);
  const view = useNexusStore((s) => s.view);
  const setView = useNexusStore((s) => s.setView);
  const setStreamFilter = useNexusStore((s) => s.setStreamFilter);
  const setActiveDrawer = useNexusStore((s) => s.setActiveDrawer);
  const setCommandOpen = useNexusStore((s) => s.setCommandOpen);

  useEffect(() => {
    hydrateSkin();
    setView(initialView);
    setStreamFilter(initialFilter);
    setActiveDrawer(initialDrawer);
    void hydrateNexus();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        setCommandOpen(true, 'search');
        return;
      }

      const target = e.target as HTMLElement | null;
      const typing =
        target &&
        (target.tagName === 'INPUT' ||
          target.tagName === 'TEXTAREA' ||
          target.isContentEditable);
      if (typing || e.metaKey || e.ctrlKey || e.altKey) return;

      if (e.key === '1') setView('stream');
      else if (e.key === '2') setView('cupboard');
      else if (e.key === '3') setView('constellation');
      else if (e.key === '/') {
        e.preventDefault();
        setCommandOpen(true, 'search');
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [setView, setCommandOpen]);

  return (
    <div className="relative min-h-dvh">
      <LiquidPourCanvas />
      <StudioHeader />
      {view === 'stream' && <StreamView initialText={initialText} />}
      {view === 'cupboard' && <CupboardView />}
      {view === 'constellation' && <ConstellationView />}
      <CommandOverlay />
      <SweepModal />
    </div>
  );
}
