// Shared by the web harness (web_entry.ts) and read by the Flutter test (via poses.json written by run.mjs).
export const W = 390;
export const H = 844;
export const FRAMES = 60;
export const FRAME_MS = 1000 / 60;
// star: index into golden.layout.stars to aim at (null = center, dist multiplied by WS)
// made-up galaxy stars for the warp (as if projected on the galaxy page): a tilted disc around the page's center
export function warpPoints() {
  let a = 987654321;
  const r = () => ((a = (Math.imul(a, 1664525) + 1013904223) >>> 0) / 4294967296);
  const pal = [[255, 255, 255], [183, 216, 255], [255, 231, 176], [255, 183, 183]];
  return Array.from({ length: 3000 }, () => {
    const rad = Math.pow(r(), 0.6) * 170;
    const th = r() * Math.PI * 2;
    return { x: W / 2 + Math.cos(th) * rad, y: H * 0.52 + Math.sin(th) * rad * 0.45, col: pal[Math.floor(r() * 4)], a: 0.3 + r() * 0.7, s: 0.4 + r() * 1.2 };
  });
}
// group: start at the pose, then selectGroup(index into golden.groups) and run GROUP_FRAMES (the fly takes 1.2 s)
// back: instead, put the camera straight behind that constellation (looking along its normal, dist = 3.2 x its size) and run FRAMES
type Pose = { name: string; star: number | null; yaw: number; pitch: number; dist: number; warp?: 'in' | 'out'; u?: number; group?: number; back?: boolean };
export const GROUP_FRAMES = 120;
export const POSES: Pose[] = [
  { name: 'overview', star: null as number | null, yaw: 0.6, pitch: 0.12, dist: 105 },
  { name: 'close', star: 12, yaw: 0.6, pitch: 0.12, dist: 9 },
  { name: 'mid', star: 3, yaw: 2.2, pitch: -0.3, dist: 30 },
  { name: 'detail', star: 12, yaw: 0.6, pitch: 0.12, dist: 3.2 },
  { name: 'detail2', star: 21, yaw: 1.4, pitch: 0.3, dist: 2.4 },
  { name: 'surface', star: 20, yaw: 0.6, pitch: 0.12, dist: 1.1 },
  { name: 'ring', star: 28, yaw: 0.6, pitch: 0.12, dist: 1.6 },
  { name: 'nebula', star: null, yaw: 0.6, pitch: 0.12, dist: 105, group: 0 },
  { name: 'constellation', star: null, yaw: 0.6, pitch: 0.12, dist: 105, group: 1 },
  { name: 'constellation_back', star: null, yaw: 0, pitch: 0, dist: 0, group: 1, back: true },
  // warp: frames after warpIn / warpOut (u = seconds into the warp); camera stays at the entry pose
  { name: 'warpin_030', warp: 'in', u: 0.3, star: null, yaw: 0, pitch: 0, dist: 0 },
  { name: 'warpin_060', warp: 'in', u: 0.6, star: null, yaw: 0, pitch: 0, dist: 0 },
  { name: 'warpin_090', warp: 'in', u: 0.9, star: null, yaw: 0, pitch: 0, dist: 0 },
  { name: 'warpout_040', warp: 'out', u: 0.4, star: null, yaw: 0, pitch: 0, dist: 0 },
  { name: 'warpout_070', warp: 'out', u: 0.7, star: null, yaw: 0, pitch: 0, dist: 0 },
];
