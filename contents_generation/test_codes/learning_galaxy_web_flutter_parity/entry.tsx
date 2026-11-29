import React from 'react';
import { createRoot } from 'react-dom/client';
import { GalaxyView } from '../../../webapp/src/components/GalaxyView';

// ?stars=274&w=390&h=844 : 本番の GalaxyView だけを、決まった大きさで描く(カメラは初期の向き・自動回転なし)
const q = new URLSearchParams(location.search);
const w = Number(q.get('w') ?? 390);
const h = Number(q.get('h') ?? 844);
createRoot(document.getElementById('root')!).render(
  <div style={{ width: w, height: h }}>
    <GalaxyView earnedStars={Number(q.get('stars') ?? 274)} seed={Number(q.get('seed') ?? 42)} autoRotate={false} />
  </div>,
);
