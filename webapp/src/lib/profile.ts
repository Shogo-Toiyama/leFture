import { supabase } from './supabase';
import { apiFetch } from './api';
import type { UserProfile, UserProfileMetadata } from '../types/profile';
import { hasCompletedOnboarding } from '../types/profile';
import { aiConsentPatch, hasAiConsent, type AiConsentKind } from './aiConsent';

export async function getProfile(): Promise<UserProfile> {
  const { data: userData } = await supabase.auth.getUser();
  const userId = userData.user?.id;
  if (!userId) throw new Error('Not signed in');

  const { data, error } = await supabase.from('user_profiles').select('*').eq('id', userId).single();
  if (error) throw error;
  return data as UserProfile;
}

export interface ProfileFieldsInput {
  username?: string;
  bio?: string;
  interests?: string;
  future_goals?: string;
  avatar_url?: string;
}

export async function updateProfileFields(input: ProfileFieldsInput): Promise<UserProfile> {
  const { data: userData } = await supabase.auth.getUser();
  const userId = userData.user?.id;
  if (!userId) throw new Error('Not signed in');

  const { data, error } = await supabase
    .from('user_profiles')
    .update({ ...input, updated_at: new Date().toISOString() })
    .eq('id', userId)
    .select('*')
    .single();
  if (error) throw error;
  return data as UserProfile;
}

async function updateMetadata(
  currentMetadata: UserProfileMetadata | null,
  patch: UserProfileMetadata
): Promise<UserProfile> {
  const { data: userData } = await supabase.auth.getUser();
  const userId = userData.user?.id;
  if (!userId) throw new Error('Not signed in');

  const { data, error } = await supabase
    .from('user_profiles')
    .update({ metadata: { ...currentMetadata, ...patch }, updated_at: new Date().toISOString() })
    .eq('id', userId)
    .select('*')
    .single();
  if (error) throw error;
  return data as UserProfile;
}

export function setLanguagePreferences(
  currentMetadata: UserProfileMetadata | null,
  displayLanguage: string,
  recordingLanguage: string
): Promise<UserProfile> {
  return updateMetadata(currentMetadata, {
    display_language: displayLanguage,
    recording_language: recordingLanguage,
  });
}

/** onboarding_page.dartのDoneステップ相当: onboarding_completed_atを立てる。 */
export async function markOnboardingCompleted(): Promise<UserProfile> {
  const fresh = await getProfile();
  if (hasCompletedOnboarding(fresh)) return fresh;
  return updateMetadata(fresh.metadata, { onboarding_completed_at: new Date().toISOString() });
}

/**
 * AIへのデータ送信への同意を記録する。ほかの端末(アプリ)が書いた値を消さないよう、
 * 手元の古いmetadataではなく、サーバーの最新を読んでから足す。今の版で同意済みなら何もしない。
 */
export async function markAiConsent(kind: AiConsentKind): Promise<UserProfile> {
  const fresh = await getProfile();
  if (hasAiConsent(fresh.metadata, kind)) return fresh;
  return updateMetadata(fresh.metadata, aiConsentPatch(kind));
}

interface RequestAvatarUploadUrlResponse {
  upload_url: string;
  storage_path: string;
}

/** change_avatar_sheet.dart のR2直PUTアップロードと同じ手順。 */
export async function uploadAvatar(file: File): Promise<string> {
  const { upload_url, storage_path } = await apiFetch<RequestAvatarUploadUrlResponse>(
    '/profile/request-avatar-upload-url',
    { method: 'POST', body: JSON.stringify({ file_name: file.name, content_type: file.type || 'image/jpeg' }) }
  );

  const putResponse = await fetch(upload_url, {
    method: 'PUT',
    headers: { 'Content-Type': file.type || 'image/jpeg' },
    body: file,
  });
  if (!putResponse.ok) {
    throw new Error(`Failed to upload avatar (status ${putResponse.status})`);
  }

  await updateProfileFields({ avatar_url: storage_path });
  return storage_path;
}
