// Types for starForgeCore.js (generated from the Star Forge workshop). Keep in step with its export line.
export type RGB = [number, number, number];
/** The workshop's knobs (temp, size, bright, glow, spikes, ring, comp, …). */
export type StarParams = Record<string, number>;
export interface ParamDef {
  group: string;
  key: string;
  label: string;
  min: number;
  max: number;
  step: number;
  def: number;
}
export interface Preset {
  id: string;
  name: string;
  o: Record<string, number>;
}
export declare function drawStar(
  ctx: CanvasRenderingContext2D,
  size: number,
  p: StarParams,
  seed: number,
  t: number,
): void;
export declare namespace drawStar {
  let transparent: boolean;
}
export declare const PARAMS: ParamDef[];
export declare const PRESETS: Preset[];
export declare const DEF: Record<string, number>;
export declare const P: Record<string, ParamDef>;
export declare function kelvin(k: number): RGB;
export declare function mix(a: RGB, b: RGB, t: number): RGB;
export declare function rgba(c: RGB, a: number): string;
export declare function hashStr(s: string): number;
export declare function mulberry32(seed: number): () => number;
export declare function rngFor(seed: number, stream: number): () => number;
export declare function clamp(v: number, a?: number, b?: number): number;
export declare function pickSpikes(u: number): number;
export declare function enforceMotionLimits(o: Record<string, number>, changedKey?: string): void;
export declare const TAU: number;
