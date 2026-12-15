import React from 'react';
import { Moon, Sun, SunMoon } from 'lucide-react';
import { useLanguage } from '../../i18n/LanguageContext';
import { CHAT_THEME_OPTIONS, useChatTheme, type ChatThemePref } from '../../lib/chatTheme';

const THEME_ICONS: Record<ChatThemePref, React.ReactNode> = {
  page: <SunMoon size={20} />,
  light: <Sun size={20} />,
  dark: <Moon size={20} />,
};

const THEME_LABEL_KEYS = {
  page: 'chatThemePage',
  light: 'chatThemeLight',
  dark: 'chatThemeDark',
} as const;

/** チャットの色(ページに合わせる / ライト / ダーク)の3択と説明。チャット設定シートとAccountのAIチャット設定で共通。 */
export const ChatThemePicker: React.FC = () => {
  const { t } = useLanguage();
  const [themePref, setThemePref] = useChatTheme();
  return (
    <>
      <div className="chat-theme-options" role="radiogroup" aria-label={t('chatThemeSection')}>
        {CHAT_THEME_OPTIONS.map((opt) => (
          <button
            key={opt}
            type="button"
            role="radio"
            aria-checked={themePref === opt}
            className={`chat-theme-option${themePref === opt ? ' is-selected' : ''}`}
            onClick={() => setThemePref(opt)}
          >
            {THEME_ICONS[opt]}
            <span>{t(THEME_LABEL_KEYS[opt])}</span>
          </button>
        ))}
      </div>
      <p className="ai-memo-note">{t('chatThemeNote')}</p>
    </>
  );
};
