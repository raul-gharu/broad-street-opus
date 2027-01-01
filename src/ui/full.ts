/** Full screen where the browser allows it, and a plain explanation where it does not. */
interface OldEl { webkitRequestFullscreen?: () => void }
interface OldDoc { webkitFullscreenElement?: Element | null; webkitFullscreenEnabled?: boolean; webkitExitFullscreen?: () => void }
type Turn = { lock?: (o: string) => Promise<void> };

const doc = document as Document & OldDoc;
const root = document.documentElement as HTMLElement & OldEl;

export const isFull = (): boolean => !!(doc.fullscreenElement ?? doc.webkitFullscreenElement);
/** Opened from the home screen, so it already has the whole screen. */
export const installed = (): boolean => (navigator as Navigator & { standalone?: boolean }).standalone === true || ['fullscreen', 'standalone'].some((m) => window.matchMedia(`(display-mode: ${m})`).matches && !isFull());
export const canFull = (): boolean => !!(doc.fullscreenEnabled || doc.webkitFullscreenEnabled) && !!(root.requestFullscreen || root.webkitRequestFullscreen);
/** An iPhone says no to every web page; anything else that says no is usually a browser inside another app. */
export const isPhoneOfApples = (): boolean => /iPhone|iPod/.test(navigator.userAgent);

/** Returns false when this browser will not do it, so the caller can explain. */
export async function toggleFull(): Promise<boolean> {
  try {
    if (isFull()) {
      if (doc.exitFullscreen) await doc.exitFullscreen();
      else doc.webkitExitFullscreen?.();
      return true;
    }
    if (!canFull()) return false;
    if (root.requestFullscreen) await root.requestFullscreen({ navigationUI: 'hide' });
    else root.webkitRequestFullscreen!();
    // turn an Android phone on its side; everything else refuses, which is fine
    await (screen.orientation as unknown as Turn | undefined)?.lock?.('landscape').catch(() => {});
    return true;
  } catch {
    return false;
  }
}
export function onFull(f: () => void): void {
  for (const n of ['fullscreenchange', 'webkitfullscreenchange']) document.addEventListener(n, f);
}
