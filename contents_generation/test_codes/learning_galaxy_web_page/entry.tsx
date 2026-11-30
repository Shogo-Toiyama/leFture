import React from 'react';
import { createRoot } from 'react-dom/client';
import { MemoryRouter } from 'react-router-dom';
import { LanguageProvider } from '../../../webapp/src/i18n/LanguageContext';
import { GalaxyPage } from '../../../webapp/src/pages/galaxy/GalaxyPage';

const lang = new URLSearchParams(location.search).get('lang');
if (lang) localStorage.setItem('orbit_app_language', lang);
createRoot(document.getElementById('root')!).render(
  <LanguageProvider>
    <MemoryRouter>
      <GalaxyPage />
    </MemoryRouter>
  </LanguageProvider>,
);
