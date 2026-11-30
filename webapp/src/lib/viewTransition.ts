/**
 * 画面の切り替えを、ブラウザの View Transitions でなめらかにつなぐ(Home の銀河 ⇄ 銀河ページ)。
 * 同じ view-transition-name(index.css の `galaxy`)を持つ要素が、前の位置・大きさから次の位置・大きさへ広がる。
 *
 * - 切り替え後の画面は、ready() が true になるまで待ってから撮る(ページは遅延読み込みで、銀河の絵ができるまで少しかかるため)。
 *   待つのは最長 timeoutMs まで。
 * - 対応していないブラウザ・動きを減らす設定では、普通に切り替えるだけ。
 */
export function navigateWithViewTransition(update: () => void, ready: () => boolean, timeoutMs = 1200): void {
  const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  if (typeof document.startViewTransition !== 'function' || reduced) {
    update();
    return;
  }
  document.startViewTransition(
    () =>
      new Promise<void>((resolve) => {
        update();
        const start = performance.now();
        const check = () => {
          if (ready() || performance.now() - start > timeoutMs) resolve();
          else window.setTimeout(check, 16);
        };
        check();
      }),
  );
}

/** 銀河が描き終わって見えているか(GalaxyView は星の数が分かると canvas の opacity を 1 にする)。 */
export function galaxyShownIn(containerSelector: string): () => boolean {
  return () => {
    const canvas = document.querySelector<HTMLCanvasElement>(`${containerSelector} .galaxy-view canvas`);
    return !!canvas && canvas.style.opacity === '1';
  };
}
