import { useCallback, useEffect, useState } from 'react';
import { getProfile } from '../lib/profile';
import type { UserProfile } from '../types/profile';
import { useLanguage } from '../i18n/LanguageContext';
import { useAuth } from '../auth/AuthProvider';
import { onSessionReset } from '../lib/sessionCache';

// Shared module-level cache and subscriber listeners to keep all instances (Header, Account, etc.) in sync
let cachedProfile: UserProfile | null = null;
let isFetched = false;
const listeners = new Set<(p: UserProfile | null) => void>();

// ログアウト・ユーザーが変わったときは空にして、次に使うときに取り直す
onSessionReset(() => {
  cachedProfile = null;
  isFetched = false;
  listeners.forEach((fn) => fn(null));
});

export async function mutateProfile(): Promise<UserProfile | null> {
  const fresh = await getProfile();
  cachedProfile = fresh ? { ...fresh } : null;
  isFetched = true;
  listeners.forEach((fn) => fn(cachedProfile));
  return cachedProfile;
}

export function notifyProfileUpdate(updated: UserProfile) {
  cachedProfile = { ...updated };
  isFetched = true;
  listeners.forEach((fn) => fn(cachedProfile));
}

export function useProfile() {
  const { t } = useLanguage();
  const { user } = useAuth();
  const userId = user?.id ?? null;
  const [profile, setProfile] = useState<UserProfile | null>(cachedProfile);
  const [loading, setLoading] = useState(!isFetched);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    const listener = (p: UserProfile | null) => {
      setProfile(p);
      setLoading(false);
    };
    listeners.add(listener);

    // ユーザーがいるときだけ取る(ログアウト直後に取りに行って失敗するのを避ける)。
    // ずっと表示されている画面でも、ログインし直したら userId が変わるので取り直される
    if (!isFetched && userId) {
      setLoading(true);
      mutateProfile()
        .then((p) => {
          setProfile(p);
          setError(null);
        })
        .catch((err) => {
          setError(err instanceof Error ? err.message : t('failedToLoadProfile'));
        })
        .finally(() => {
          setLoading(false);
        });
    }

    return () => {
      listeners.delete(listener);
    };
  }, [t, userId]);

  const refetch = useCallback(async () => {
    setLoading(true);
    try {
      await mutateProfile();
      setError(null);
    } catch (err) {
      setError(err instanceof Error ? err.message : t('failedToLoadProfile'));
      throw err;
    } finally {
      setLoading(false);
    }
  }, [t]);

  return { profile, loading, error, refetch, setProfile };
}
