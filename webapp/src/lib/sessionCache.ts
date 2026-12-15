/**
 * ログイン中の人のデータをメモリに置いている場所(プロフィール・銀河の数字・星の一覧・チャットの入力途中など)を、
 * ログアウトやユーザーが変わったときにまとめて空にするための登録所。
 *
 * Webはページを読み直さずに画面だけが切り替わるので、モジュール変数に置いた値は、ログアウトしても残る。
 * そのままだと、ログインし直したときに前の情報が見えてしまう。メモリに人のデータを置く場所は、
 * ここに onSessionReset で「空にする処理」を登録する。呼ぶのは AuthProvider だけ。
 */
const resetters = new Set<() => void>();

/** 空にする処理を登録する(モジュールの読み込み時に1回)。 */
export function onSessionReset(fn: () => void): void {
  resetters.add(fn);
}

/** 登録されたキャッシュを全部空にする。1つが失敗しても、残りは続ける。 */
export function resetSessionCaches(): void {
  for (const fn of resetters) {
    try {
      fn();
    } catch (err) {
      console.error('session cache reset failed', err);
    }
  }
}
