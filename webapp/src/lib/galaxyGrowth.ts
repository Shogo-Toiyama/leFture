interface GalaxyStage {
  earned: number;
  totalStars: number;
  bulgeShare: number;
  radius: number;
  bulgeRadiusNorm: number;
  glow: number;
  starScale: number;
  nebulaCount: number;
}

// Keep these stages in sync with Flutter's galaxy_growth.dart.
const newborn = { earned: 0, totalStars: 500, bulgeShare: 0.25, radius: 0.4, bulgeRadiusNorm: 0.1, glow: 0.1, starScale: 3, nebulaCount: 0 };
const small = { earned: 140, totalStars: 1000, bulgeShare: 0.25, radius: 0.5, bulgeRadiusNorm: 0.15, glow: 0.2, starScale: 2.2, nebulaCount: 5 };
const medium = { earned: 540, totalStars: 5000, bulgeShare: 0.20, radius: 0.7, bulgeRadiusNorm: 0.2, glow: 0.4, starScale: 1.5, nebulaCount: 20 };
const large = { earned: 7300, totalStars: 20000, bulgeShare: 0.15, radius: 1, bulgeRadiusNorm: 0.2, glow: 1, starScale: 1, nebulaCount: 40 };
const huge = { earned: 18000, totalStars: 30000, bulgeShare: 0.10, radius: 1.6, bulgeRadiusNorm: 0.3, glow: 1.5, starScale: 1, nebulaCount: 80 };
const stages: readonly GalaxyStage[] = [newborn, small, medium, large, huge];

const mediumDrawn = medium.totalStars - newborn.totalStars;
const hugeDrawn = huge.totalStars - newborn.totalStars;
const exponent = Math.log(hugeDrawn / mediumDrawn) / Math.log(huge.earned / medium.earned);
const coefficient = mediumDrawn / Math.pow(medium.earned, exponent);
const FIRST_STAR_LIMIT = 10;
// Flutter: newbornBackgroundStars / GalaxyLook.bgStarCount
const NEWBORN_BACKGROUND_STARS = 660;
const BACKGROUND_STARS = 3200;

export function galaxyDrawnStarsForEarned(earned: number): number {
  return Math.round(coefficient * Math.pow(Math.max(0, earned), exponent));
}

export function galaxyLookForEarnedStars(earned: number) {
  const n = Math.max(0, Math.min(earned, huge.earned));
  const upperIndex = stages.findIndex((stage, index) => index > 0 && n <= stage.earned);
  const lower = stages[upperIndex - 1];
  const upper = stages[upperIndex];
  const t = (Math.log1p(n) - Math.log1p(lower.earned)) / (Math.log1p(upper.earned) - Math.log1p(lower.earned));
  const lerp = (from: number, to: number) => from + (to - from) * t;
  const target = galaxyDrawnStarsForEarned(earned);
  const firstStars = Math.min(n, FIRST_STAR_LIMIT);
  const progress = Math.min(1, Math.log(Math.max(n, FIRST_STAR_LIMIT) / FIRST_STAR_LIMIT) /
    Math.log(small.earned / FIRST_STAR_LIMIT));
  const dustBlend = progress * progress * (3 - 2 * progress);

  return {
    totalStars: firstStars + Math.round((target - firstStars) * dustBlend),
    firstStars,
    dustBlend,
    bulgeShare: lerp(lower.bulgeShare, upper.bulgeShare),
    bulgeRadiusNorm: lerp(lower.bulgeRadiusNorm, upper.bulgeRadiusNorm),
    radius: earned <= huge.earned ? lerp(lower.radius, upper.radius) : huge.radius * Math.sqrt(target / hugeDrawn),
    glow: lerp(lower.glow, upper.glow),
    starScale: lerp(lower.starScale, upper.starScale),
    nebulaCount: Math.round(Math.round(lerp(lower.nebulaCount, upper.nebulaCount)) * dustBlend),
    bgStarCount: Math.round(NEWBORN_BACKGROUND_STARS + (BACKGROUND_STARS - NEWBORN_BACKGROUND_STARS) * dustBlend),
    dustOpacity: 0.35 + 0.65 * dustBlend,
  };
}

/**
 * 既定の画角(カメラの倍率)= k × 半径^(−p)。Flutter の GalaxyZoomRule(defaultGalaxyZoomRule)と同じ値。
 * ズームで引ける・寄れる限界は、既定の画角の 0.25 倍・2 倍。
 */
const ZOOM_K = 5.18;
const ZOOM_P = 1.16;
export function galaxyZoomForRadius(radius: number): number {
  return ZOOM_K * Math.pow(Math.max(radius, 0.05), -ZOOM_P);
}
export function galaxyZoomRangeForRadius(radius: number): { min: number; max: number } {
  const zoom = galaxyZoomForRadius(radius);
  return { min: zoom * 0.25, max: zoom * 2 };
}

export function galaxySeedForUser(userId?: string): number {
  if (!userId) return 42;
  let hash = 0x811c9dc5;
  for (let index = 0; index < userId.length; index++) {
    hash = Math.imul(hash ^ userId.charCodeAt(index), 0x01000193);
  }
  return hash & 0x7fffffff;
}
