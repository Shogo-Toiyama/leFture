export const GALAXY_STARS_CHANGED = 'lefture:galaxy-stars-changed';

export function notifyGalaxyStarsChanged(): void {
  window.dispatchEvent(new Event(GALAXY_STARS_CHANGED));
}
