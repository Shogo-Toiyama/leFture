/**
 * 画面のどこに銀河があるか(背景の星を、銀河の後ろに隠すための目安)。
 *
 * 画面を小さな格子に分け、銀河の星の位置と強さを足していく。背景の星の見え方は、次の2つの小さいほうにする:
 *  1. 詰まり具合: 星が詰まっているマスほど薄くする(exp(-strength × 詰まり))。
 *  2. 広がり: 星が1つでもあるマスの周り(reach px 以内)は、星の少ない腕のすき間まで含めて、完全に消す。
 *     星が少ない銀河(集めた星が少ない人)でも、銀河のある所では背景の星が消えるようにするため。
 * 毎フレーム作り直すので、ズーム・回転・パンのどれにもついてくる。縁は少しなじませて、急に消えないようにする。
 */
export class GalaxyStarCoverage {
  private readonly cols: number;
  private readonly rows: number;
  private readonly sum: Float32Array;
  private blurred: Float32Array | null = null;
  private reachMask: Float32Array | null = null;
  private readonly reachCells: number;

  constructor(
    width: number,
    height: number,
    private readonly cell = 12,
    private readonly strength = 0.9,
    /** 星の周りを完全に消す距離(px) */
    reach = 30,
    /** このくらいの強さが足されたマスを「星がある」とみなす */
    private readonly presence = 0.12,
  ) {
    this.cols = Math.max(1, Math.ceil(width / cell));
    this.rows = Math.max(1, Math.ceil(height / cell));
    this.sum = new Float32Array(this.cols * this.rows);
    this.reachCells = Math.max(0, Math.round(reach / cell));
  }

  /** 画面上の (x, y) に、強さ weight の星を足す。画面の外は無視する。 */
  add(x: number, y: number, weight: number): void {
    const c = Math.floor(x / this.cell);
    const r = Math.floor(y / this.cell);
    if (c < 0 || c >= this.cols || r < 0 || r >= this.rows) return;
    this.sum[r * this.cols + c] += weight;
  }

  /** 足し終わったあとに呼ぶ。 */
  finish(): void {
    const { cols, rows, sum } = this;

    // 1. 詰まり具合: 周りの8マスの半分の重みをなじませる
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

    // 2. 広がり: 星があるマスの周りを円形に広げ、縁を1マスぶんなじませる
    const R = this.reachCells;
    const grown = new Float32Array(sum.length);
    for (let r = 0; r < rows; r++) {
      for (let c = 0; c < cols; c++) {
        if (sum[r * cols + c] < this.presence) continue;
        for (let dr = -R; dr <= R; dr++) {
          const rr = r + dr;
          if (rr < 0 || rr >= rows) continue;
          for (let dc = -R; dc <= R; dc++) {
            if (dr * dr + dc * dc > R * R) continue;
            const cc = c + dc;
            if (cc < 0 || cc >= cols) continue;
            grown[rr * cols + cc] = 1;
          }
        }
      }
    }
    const soft = new Float32Array(sum.length);
    for (let r = 0; r < rows; r++) {
      for (let c = 0; c < cols; c++) {
        let total = 0;
        let n = 0;
        for (let dr = -1; dr <= 1; dr++) {
          for (let dc = -1; dc <= 1; dc++) {
            const rr = r + dr;
            const cc = c + dc;
            if (rr < 0 || rr >= rows || cc < 0 || cc >= cols) continue;
            total += grown[rr * cols + cc];
            n++;
          }
        }
        soft[r * cols + c] = total / n;
      }
    }
    this.reachMask = soft;
  }

  /** (x, y) の背景の星をどれだけ残すか(1 = そのまま、0 = 消える)。finish() の後に呼ぶ。 */
  visibilityAt(x: number, y: number): number {
    if (!this.blurred || !this.reachMask) return 1;
    const c = Math.floor(x / this.cell);
    const r = Math.floor(y / this.cell);
    if (c < 0 || c >= this.cols || r < 0 || r >= this.rows) return 1;
    const i = r * this.cols + c;
    return Math.min(Math.exp(-this.strength * this.blurred[i]), 1 - this.reachMask[i]);
  }
}
