/**
 * 画面のどこを銀河の星がどれだけ覆っているか(背景の星を、銀河の後ろに隠すための目安)。
 * Flutter の galaxy_star_coverage.dart と同じ処理。
 *
 * 画面を小さな格子に分け、銀河の星の位置と強さを足していく。背景の星は、そのマスの詰まり具合に応じて薄くする
 * (詰まっているほど消え、すき間では残る)。毎フレーム、銀河の星の画面上の位置から作り直すので、
 * ズーム・回転のどちらにもついてくる。マスの境目が目立たないよう、足したあとに周りのマスへなじませる。
 */
export class GalaxyStarCoverage {
  private readonly cols: number;
  private readonly rows: number;
  private readonly sum: Float32Array;
  private blurred: Float32Array | null = null;

  constructor(
    width: number,
    height: number,
    /** 1マスの大きさ(px) */
    private readonly cell = 16,
    /** 消えやすさ。大きいほど、少ない星で背景の星が消える */
    private readonly strength = 0.6,
  ) {
    this.cols = Math.max(1, Math.ceil(width / cell));
    this.rows = Math.max(1, Math.ceil(height / cell));
    this.sum = new Float32Array(this.cols * this.rows);
  }

  /** 画面上の (x, y) に、強さ weight の星を足す。画面の外は無視する。 */
  add(x: number, y: number, weight: number): void {
    const c = Math.floor(x / this.cell);
    const r = Math.floor(y / this.cell);
    if (c < 0 || c >= this.cols || r < 0 || r >= this.rows) return;
    this.sum[r * this.cols + c] += weight;
  }

  /** 足し終わったあとに呼ぶ。周りの8マスの半分の重みをなじませる。 */
  finish(): void {
    const { cols, rows, sum } = this;
    const out = new Float32Array(sum.length);
    for (let r = 0; r < rows; r++) {
      for (let c = 0; c < cols; c++) {
        let total = sum[r * cols + c];
        for (let dr = -1; dr <= 1; dr++) {
          for (let dc = -1; dc <= 1; dc++) {
            if (dr === 0 && dc === 0) continue;
            const rr = r + dr;
            const cc = c + dc;
            if (rr < 0 || rr >= rows || cc < 0 || cc >= cols) continue;
            total += (0.5 * sum[rr * cols + cc]) / 4;
          }
        }
        out[r * cols + c] = total;
      }
    }
    this.blurred = out;
  }

  /** (x, y) の背景の星をどれだけ残すか(1 = そのまま、0 = 消える)。finish() の後に呼ぶ。 */
  visibilityAt(x: number, y: number): number {
    if (!this.blurred) return 1;
    const c = Math.floor(x / this.cell);
    const r = Math.floor(y / this.cell);
    if (c < 0 || c >= this.cols || r < 0 || r >= this.rows) return 1;
    return Math.exp(-this.strength * this.blurred[r * this.cols + c]);
  }
}
