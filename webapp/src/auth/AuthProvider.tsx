import React, { createContext, useContext, useEffect, useRef, useState } from 'react';
import type { Session, User } from '@supabase/supabase-js';
import { supabase } from '../lib/supabase';
import { startActivityPing } from '../lib/activityPing';
import { resetSessionCaches } from '../lib/sessionCache';

interface AuthContextValue {
  session: Session | null;
  user: User | null;
  loading: boolean;
}

const AuthContext = createContext<AuthContextValue | undefined>(undefined);

export const AuthProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [session, setSession] = useState<Session | null>(null);
  const [loading, setLoading] = useState(true);
  // いま画面が前提にしているユーザー。ログアウト・別のユーザーのログインを見分けるのに使う
  const lastUserId = useRef<string | null>(null);

  useEffect(() => {
    supabase.auth.getSession().then(({ data }) => {
      lastUserId.current = data.session?.user.id ?? null;
      setSession(data.session);
      setLoading(false);
    });

    const { data: subscription } = supabase.auth.onAuthStateChange((event, newSession) => {
      const uid = newSession?.user.id ?? null;
      // ログアウトしたとき、またはユーザーが変わった(ログインし直した)とき、前の人のデータを残さない。
      // タブに戻ったときなど、同じユーザーのままの SIGNED_IN では空にしない。
      // (注: このコールバックの中で supabase の非同期APIは呼ばない。ここは同期の処理だけ)
      if (event !== 'INITIAL_SESSION' && (event === 'SIGNED_OUT' || uid !== lastUserId.current)) {
        resetSessionCaches();
      }
      lastUserId.current = uid;
      setSession(newSession);
    });

    return () => subscription.subscription.unsubscribe();
  }, []);

  // ログイン中だけ、利用状況のping(user_activity_hours)を送る。
  // ここに置いているのは、AuthProviderが全ページの外側で常に生きていて
  // セッションの有無を知っている唯一の場所だから。詳細はlib/activityPing.ts。
  useEffect(() => {
    if (!session) return;
    return startActivityPing();
  }, [session?.user.id]);

  return (
    <AuthContext.Provider value={{ session, user: session?.user ?? null, loading }}>
      {children}
    </AuthContext.Provider>
  );
};

export function useAuth(): AuthContextValue {
  const ctx = useContext(AuthContext);
  if (!ctx) {
    throw new Error('useAuth must be used within an AuthProvider');
  }
  return ctx;
}
