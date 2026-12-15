// Renders the web SpaceView (index sheet and detail cards) with the made-up golden data, for checking the UI in headless Chromium.
// Built and run by ui_run.mjs. ?step= chooses what to do after the warp: index | star | star_open | group | group_open
import React from 'react';
import { createRoot } from 'react-dom/client';
import { MemoryRouter } from 'react-router-dom';
import golden from '../../../user_interface/test/core/galaxy_space/golden.json';
import { LanguageProvider } from '../../../webapp/src/i18n/LanguageContext';
import { SpaceView } from '../../../webapp/src/components/space/SpaceView';
import '../../../webapp/src/index.css';

const g = golden as any;
(window as any).__stars = g.stars;
(window as any).__groups = g.groups;
localStorage.setItem('orbit_app_language', 'ja');
const step = new URLSearchParams(location.search).get('step') ?? 'index';

createRoot(document.getElementById('root')!).render(
  <LanguageProvider>
    <MemoryRouter>
      <SpaceView userId="harness" warpPoints={[]} onExited={() => {}} />
    </MemoryRouter>
  </LanguageProvider>,
);

const q = (sel: string) => document.querySelector(sel) as HTMLElement | null;
const byText = (sel: string, text: string) => [...document.querySelectorAll(sel)].find((e) => e.textContent?.includes(text)) as HTMLElement | undefined;
const latest = [...g.stars].sort((a: any, b: any) => b.occurredAt.localeCompare(a.occurredAt))[0];
const con = g.groups.find((x: any) => x.kind === 'constellation');
setTimeout(() => {
  if (step === 'star' || step === 'star_open') byText('.space-row', latest.title)?.click();
  if (step === 'group' || step === 'group_open') {
    byText('button', '星座')?.click();
    setTimeout(() => byText('.space-row', con.name)?.click(), 300);
  }
}, 2000);
setTimeout(() => {
  if (step.endsWith('_open')) q('.space-fold-more')?.click();
}, 3500);
setTimeout(() => {
  document.title = 'done';
}, 5000);
