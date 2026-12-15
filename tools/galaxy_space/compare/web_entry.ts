// Renders the web SpaceEngine with the made-up golden data at fixed camera poses (for comparing with Flutter).
import golden from '../../../user_interface/test/core/galaxy_space/golden.json';
import { SpaceEngine } from '../../../webapp/src/lib/space/spaceEngine';
import { POSES, W, H, FRAMES, FRAME_MS, GROUP_FRAMES, warpPoints } from './poses';

(window as any).requestAnimationFrame = () => 0;
// the engine reads performance.now() for label timing; follow the frame time instead of the real clock
let clock = 0;
performance.now = () => clock;
const g = golden as any;
const pose = POSES[Number(new URLSearchParams(location.search).get('pose') ?? 0)];
const cv = document.getElementById('c') as HTMLCanvasElement;
const e: any = new SpaceEngine(cv, {
  onSelect() {}, onRequestExit() {}, onExited() {}, onEntered() {},
  viewRect: () => ({ left: 0, top: 0, right: W, bottom: H }),
  blockedRects: () => [],
  now: () => g.now,
});
e.setStars(g.stars, g.groups);
e.last = 0;
let frame = 0;
const step = () => {
  frame++;
  clock = frame * FRAME_MS;
  e.frame(clock);
};
if (pose.warp) {
  // warp: the canvas is transparent where the galaxy page would show; paint it black like the Flutter test
  if (pose.warp === 'in') e.warpIn(warpPoints());
  else {
    e.warpIn(warpPoints());
    while (e.mode !== 'space') step();
    e.warpOut();
  }
  e.VC = { x: W / 2, y: H / 2 };
  const n = Math.round((pose.u ?? 0) / (FRAME_MS / 1000));
  for (let i = 0; i < n; i++) step();
} else {
  e.mode = 'space';
  e.VC = { x: W / 2, y: H / 2 };
  const target = pose.star == null ? [0, 0, 0] : g.layout.stars[pose.star].pos;
  Object.assign(e.CAM, { target, yaw: pose.yaw, pitch: pose.pitch, dist: pose.dist * (pose.star == null ? g.layout.WS : 1) });
  if (pose.group != null && pose.back) {
    const sg = e.groupById.get(g.groups[pose.group].id);
    const n = sg.normal;
    Object.assign(e.CAM, { target: sg.center, yaw: Math.atan2(n[0], n[2]), pitch: Math.asin(Math.max(-1, Math.min(1, n[1]))), dist: sg.S * 3.2 });
    for (let i = 0; i < FRAMES; i++) step();
  } else if (pose.group != null) {
    step();
    e.selectGroup(g.groups[pose.group].id, true);
    for (let i = 1; i < GROUP_FRAMES; i++) step();
  } else for (let i = 0; i < FRAMES; i++) step();
}
{
  // flatten onto black (the warp leaves the canvas partly transparent)
  const ctx = cv.getContext('2d')!;
  ctx.save();
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.globalCompositeOperation = 'destination-over';
  ctx.fillStyle = '#000';
  ctx.fillRect(0, 0, cv.width, cv.height);
  ctx.restore();
}
// headless --screenshot comes out black for this canvas, so the page writes the pixels into the DOM
const pre = document.createElement('pre');
pre.id = 'png';
pre.textContent = cv.toDataURL('image/png');
document.body.appendChild(pre);
