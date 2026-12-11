/**
 * An OpenIDEA server (`openidea-server --web`) in place of a paired desktop: on Samsung DeX it
 * runs in Termux on the same device, or on any machine the phone reaches. Its own web workbench,
 * which talks to it over its WebSocket, opens in an Android activity of its own
 * (`ServerActivity.kt`): this webview's Tauri IPC would stop the page installing its bridge.
 */
interface AndroidBridge {
  openServer(url: string): void;
  takeLaunchUrl?(): string;
}

const bridge = (): AndroidBridge | undefined =>
  (window as unknown as { OpenIdeaAndroid?: AndroidBridge }).OpenIdeaAndroid;

/** Whether this app can open a server's workbench (Android only). */
export const canOpenServer = (): boolean => bridge() !== undefined;
const SERVER_KEY = "openidea.phone.server";
export const DEFAULT_SERVER = "http://127.0.0.1:8080";

export const savedServer = (): string | null => localStorage.getItem(SERVER_KEY);
export const forgetServer = () => localStorage.removeItem(SERVER_KEY);

/**
 * The server address the app was started with, once: `openidea-dex` in Termux starts the app
 * with its URL and token. It becomes the saved server.
 */
export function takeLaunchServer(): string | null {
  const url = bridge()?.takeLaunchUrl?.() || null;
  if (url) localStorage.setItem(SERVER_KEY, url);
  return url;
}

/** Fired when the running app is started again with a server address (`MainActivity.kt`). */
export const LAUNCH_EVENT = "openidea:android-launch";

/** `127.0.0.1:8080` → `http://127.0.0.1:8080/`; `null` for what isn't an http(s) URL. */
export function normalizeServer(text: string): string | null {
  const raw = text.trim();
  if (!raw) return null;
  try {
    const url = new URL(/^[a-z][a-z0-9+.-]*:\/\//i.test(raw) ? raw : `http://${raw}`);
    return url.protocol === "http:" || url.protocol === "https:" ? url.href : null;
  } catch {
    return null;
  }
}

/** `http://127.0.0.1:8080/?token=…` → `127.0.0.1:8080`: where the server is, without its token. */
export function serverLabel(url: string): string {
  try {
    const u = new URL(url);
    return u.host + u.pathname.replace(/\/$/, "");
  } catch {
    return url;
  }
}

/** Whether something answers at `url`; the server's page is cross-origin, so only reachability is known. */
export async function reachable(url: string, timeoutMs = 4000): Promise<boolean> {
  try {
    await fetch(url, { mode: "no-cors", cache: "no-store", signal: AbortSignal.timeout(timeoutMs) });
    return true;
  } catch {
    return false;
  }
}

/** Opens the server's workbench over this screen, and again on the next start. */
export function openServer(url: string) {
  localStorage.setItem(SERVER_KEY, url);
  bridge()?.openServer(url);
}
