// Entry for make_golden.mjs: computes reference values with the web code (webapp/src/lib/space) for the Dart tests.
import { hashStr, mulberry32, rngFor, kelvin, pickSpikes, P, DEF, PRESETS } from '../../webapp/src/lib/space/starForgeCore';
import { lookFor, sizeRanks, type GalaxyStar } from '../../webapp/src/lib/space/starLook';
import { groupCenter, layoutSpace } from '../../webapp/src/lib/space/spaceLayout';
import { nebulaCloud } from '../../webapp/src/lib/space/nebulaCloud';
import { nebulaMaskAt } from '../../webapp/src/lib/space/nebulaSprites';
import type { GalaxyGroup } from '../../webapp/src/lib/space/galaxyGroups';

// made-up data (no real user): ids from a fixed generator, titles in Japanese and English
const rid = mulberry32(12345);
const hex = (n: number) => Array.from({ length: n }, () => Math.floor(rid() * 16).toString(16)).join('');
const uuid = () => `${hex(8)}-${hex(4)}-4${hex(3)}-a${hex(3)}-${hex(12)}`;
const kinds = ['experience', 'trait', 'value', 'interest', 'idea', 'aspiration', 'insight'];
const strengths = ['weak', 'medium', 'strong'];
const stars: GalaxyStar[] = Array.from({ length: 40 }, (_, i) => {
  const lecture = i % 4 === 0;
  const nk = lecture ? 1 + (i % 3) : 1 + (i % 4);
  return {
    id: uuid(),
    title: i % 2 ? `星の名前 ${i}` : `Star title ${i} ✨`,
    description: '',
    source: lecture ? 'lecture' : 'chat',
    sourceId: null,
    occurredAt: new Date(Date.UTC(2026, 10, 1 + (i % 30), (i * 7) % 24, 0, 0)).toISOString(),
    children: Array.from({ length: nk }, (_, k) => ({
      kind: lecture ? 'topic' : kinds[(i + k) % kinds.length],
      title: 'c',
      attributes: lecture ? {} : { strength: strengths[(i + k) % 3] as 'weak' | 'medium' | 'strong' },
    })),
    color: i % 5 === 0 ? null : ((i * 37) % 100) / 100,
  };
});
const nebMembers = stars.slice(1, 10);
const conMembers = stars.slice(10, 15);
const groups: GalaxyGroup[] = [
  { id: uuid(), kind: 'nebula', slot: 0, name: 'n', summary: '', story: null, shape: null, art: null, layout: null, bornAt: '',
    members: nebMembers.map((s, k) => ({ starId: s.id, role: k === 0 ? 'turn' : 'member' })) },
  { id: uuid(), kind: 'constellation', slot: 0, name: 'c', summary: '', story: null, shape: null, art: { art: [], dots: [] },
    layout: {
      points: conMembers.map((s, k) => ({ star_id: s.id, name: 'p', x: 150 + k * 170, y: 200 + ((k * 260) % 600) })),
      lines: conMembers.slice(1).map((s, k) => ({ a: conMembers[k].id, b: s.id, part: '' })),
    },
    bornAt: '', members: conMembers.map((s, k) => ({ starId: s.id, role: k === 0 ? 'core' : 'member' })) },
];
const NOW = Date.UTC(2026, 11, 3, 12, 0, 0);

const strings = ['', 'a', 'abc', 'base:12345678-aaaa', '星', '星の名前', '😀 emoji', 'color:' + stars[3].id];
const out = {
  hashStr: strings.map((s) => [s, hashStr(s)]),
  mulberry32: [0, 1, 42, 2166136261, 4294967295, hashStr('base:x')].map((seed) => {
    const r = mulberry32(seed);
    return [seed, Array.from({ length: 6 }, () => r())];
  }),
  rngFor: [[0, 0], [123456789, 2], [4000000000, 7], [hashStr('id'), 5]].map(([seed, stream]) => {
    const r = rngFor(seed, stream);
    return [seed, stream, Array.from({ length: 4 }, () => r())];
  }),
  kelvin: [2000, 5800, 12000, 26000, 45000].map((k) => [k, kelvin(k)]),
  pickSpikes: [0, 0.29, 0.31, 0.5, 0.99, 1].map((u) => [u, pickSpikes(u)]),
  params: Object.values(P).map((x: any) => [x.key, x.min, x.max, x.def]),
  def: DEF,
  presets: PRESETS.map((x: any) => [x.id, x.o]),
  now: NOW,
  stars,
  groups,
  sizeRanks: Object.fromEntries(sizeRanks(stars)),
  looks: stars.map((s) => {
    const L = lookFor(s, sizeRanks(stars).get(s.id) ?? 0.5, NOW);
    return { id: s.id, p: L.p, base: L.base, seed: L.seed, newborn: L.newborn, level: L.level, comps: L.comps };
  }),
  groupCenters: [0, 1, 5, 31, 32, 70].flatMap((slot) => (['nebula', 'constellation'] as const).map((kind) => [kind, slot, groups[0].id, 1.3, groupCenter(kind, slot, groups[0].id, 1.3)])),
};
const L = layoutSpace(stars, groups, NOW);
Object.assign(out, {
  layout: {
    WS: L.WS,
    stars: L.stars.map((s) => ({ id: s.id, pos: s.pos, worldR: s.worldR, strong: s.strong, neb: s.neb?.g.id ?? null, con: s.con?.g.id ?? null, p: s.look.p })),
    groups: L.groups.map((g) => ({ id: g.g.id, center: g.center, spread: g.spread, normal: g.normal, right: g.right, up: g.up, S: g.S,
      uv: Object.fromEntries(g.uv), edges: g.edges, puffs: g.puffs })),
  },
});
// 星空の中の星雲(繊維状のモヤ + 暗黒帯)の形と、ノイズのモヤ絵の値
const MASK_POINTS = [[0, 0], [0.3, -0.2], [-0.5, 0.4], [0.7, 0.1], [-0.1, -0.8], [0.45, 0.45], [-0.65, -0.3], [0.05, 0.6], [0.9, 0.2], [-0.2, 0.15]];
Object.assign(out, {
  nebula: L.groups.filter((g) => g.g.kind === 'nebula').map((g) => {
    const c = nebulaCloud(g.g.id, g.center, g.puffs, g.spread);
    return { id: g.g.id, axis: c.axis, lobes: c.lobes, lanes: c.lanes };
  }),
  // 広がり(spread)が1より大きい星雲: 位置・大きさ・暗黒帯が広がりに合わせて拡大されることを確かめる
  nebulaWide: (() => {
    const src = L.groups.find((g) => g.g.kind === 'nebula')!;
    const center: [number, number, number] = [5, -3, 8];
    const wide = src.puffs.map((p) => ({ ...p, pos: [center[0] + (p.pos[0] - src.center[0]) * 1.6, center[1] + (p.pos[1] - src.center[1]) * 1.6, center[2] + (p.pos[2] - src.center[2]) * 1.6] as [number, number, number], rad: p.rad * 1.6 }));
    const c = nebulaCloud('wide-test', center, wide, 1.6);
    return { id: 'wide-test', center, spread: 1.6, puffs: wide, axis: c.axis, lobes: c.lobes, lanes: c.lanes };
  })(),
  nebulaMask: [0, 1, 2, 3, 4, 5].flatMap((shape) => [false, true].flatMap((dust) => MASK_POINTS.map(([u, v]) => [shape, dust, u, v, nebulaMaskAt(shape, dust, u, v)]))),
});
console.log(JSON.stringify(out));
