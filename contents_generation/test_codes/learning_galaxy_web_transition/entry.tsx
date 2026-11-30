import React, { Suspense, lazy } from 'react';
import { createRoot } from 'react-dom/client';
import { MemoryRouter, Route, Routes, useNavigate } from 'react-router-dom';
import { LanguageProvider } from '../../../webapp/src/i18n/LanguageContext';
import { GalaxyView } from '../../../webapp/src/components/GalaxyView';
import { useGalaxyStarCount } from '../../../webapp/src/hooks/useGalaxyStarCount';
import { galaxySeedForUser } from '../../../webapp/src/lib/galaxyGrowth';
import { galaxyShownIn, navigateWithViewTransition } from '../../../webapp/src/lib/viewTransition';
import { useAuth } from '../learning_galaxy_web_page/fixtures';

// 本物のアプリと同じく、銀河ページは遅延読み込み
const GalaxyPage = lazy(() => import('../../../webapp/src/pages/galaxy/GalaxyPage').then((m) => ({ default: m.GalaxyPage })));

/** Home の銀河の枠だけ(HomePage.tsx の .home-hero と同じ class・同じクリック処理) */
const HomeStub: React.FC = () => {
  const navigate = useNavigate();
  const { user } = useAuth();
  const earnedStars = useGalaxyStarCount(user?.id);
  return (
    <div className="home-page" style={{ padding: '1.5rem' }}>
      <div style={{ height: 120, color: '#93a0b5' }}>Home</div>
      <section className="home-hero">
        <GalaxyView earnedStars={earnedStars} seed={galaxySeedForUser(user?.id)} />
        <a
          href="/galaxy"
          className="home-hero-link"
          onClick={(e) => {
            e.preventDefault();
            navigateWithViewTransition(() => navigate('/galaxy'), galaxyShownIn('.galaxy-page'));
          }}
        />
      </section>
    </div>
  );
};

createRoot(document.getElementById('root')!).render(
  <LanguageProvider>
    <MemoryRouter>
      <Suspense fallback={null}>
        <Routes>
          <Route path="/" element={<HomeStub />} />
          <Route path="/galaxy" element={<GalaxyPage />} />
        </Routes>
      </Suspense>
    </MemoryRouter>
  </LanguageProvider>,
);
