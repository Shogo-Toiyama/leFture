import { useCallback, useSyncExternalStore } from 'react';

/**
 * チャットの色テーマ(設定シートで選ぶ)。端末ごとに覚える(localStorage)。
 *   page  = 開いているページに合わせる(読書画面ではライト、それ以外はダーク。全画面チャットはライト)
 *   light = 常にライト(紙)
 *   dark  = 常にダーク
 */
export type ChatThemePref = 'page' | 'light' | 'dark';

export const CHAT_THEME_OPTIONS: readonly ChatThemePref[] = ['page', 'light', 'dark'];

const STORAGE_KEY = 'chat_theme';
const CHANGE_EVENT = 'chat-theme-change';

export function loadChatTheme(): ChatThemePref {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    return raw === 'light' || raw === 'dark' ? raw : 'page';
  } catch {
    return 'page';
  }
}

export function saveChatTheme(pref: ChatThemePref): void {
  try {
    if (pref === 'page') localStorage.removeItem(STORAGE_KEY);
    else localStorage.setItem(STORAGE_KEY, pref);
  } catch {
    // 保存できなくても、このタブの中では反映する(下の通知は送る)
  }
  window.dispatchEvent(new Event(CHANGE_EVENT));
}

/** 設定とページの都合から、ライト(紙)にするかどうか。pageIsPaper は「ページに合わせる」のときの答え。 */
export function resolveChatPaper(pref: ChatThemePref, pageIsPaper: boolean): boolean {
  if (pref === 'light') return true;
  if (pref === 'dark') return false;
  return pageIsPaper;
}

function subscribe(onChange: () => void): () => void {
  window.addEventListener(CHANGE_EVENT, onChange);
  window.addEventListener('storage', onChange);
  return () => {
    window.removeEventListener(CHANGE_EVENT, onChange);
    window.removeEventListener('storage', onChange);
  };
}

/** 現在の設定と、変更用の関数。パネル・全画面チャット・設定シートが同じ値を見る。 */
export function useChatTheme(): [ChatThemePref, (pref: ChatThemePref) => void] {
  const pref = useSyncExternalStore(subscribe, loadChatTheme, () => 'page' as ChatThemePref);
  const set = useCallback((next: ChatThemePref) => saveChatTheme(next), []);
  return [pref, set];
}
