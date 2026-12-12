import { afterEach, describe, expect, it, vi } from "vitest";
import { canStartServer, normalizeServer, savedServer, serverLabel, startServer, takeLaunchServer } from "./server";

describe("normalizeServer", () => {
  it("adds http:// to a bare host and port", () => {
    expect(normalizeServer(" 127.0.0.1:8080 ")).toBe("http://127.0.0.1:8080/");
  });
  it("keeps an http(s) URL with its path", () => {
    expect(normalizeServer("https://box.lan/ide/")).toBe("https://box.lan/ide/");
  });
  it("rejects empty text and other schemes", () => {
    expect(normalizeServer("  ")).toBeNull();
    expect(normalizeServer("file:///sdcard")).toBeNull();
    expect(normalizeServer("javascript://x")).toBeNull();
  });
});

describe("takeLaunchServer", () => {
  afterEach(() => {
    delete (window as { OpenIdeaAndroid?: unknown }).OpenIdeaAndroid;
    localStorage.clear();
  });
  it("takes the address the app was started with once, and saves it", () => {
    let pending = "http://127.0.0.1:8080/?token=abc";
    (window as { OpenIdeaAndroid?: unknown }).OpenIdeaAndroid = {
      openServer: () => {},
      takeLaunchUrl: () => [pending, (pending = "")][0],
    };
    expect(takeLaunchServer()).toBe("http://127.0.0.1:8080/?token=abc");
    expect(savedServer()).toBe("http://127.0.0.1:8080/?token=abc");
    expect(takeLaunchServer()).toBeNull();
    expect(savedServer()).toBe("http://127.0.0.1:8080/?token=abc");
  });
  it("is nothing outside the Android app", () => {
    expect(takeLaunchServer()).toBeNull();
    expect(savedServer()).toBeNull();
  });
});

describe("serverLabel", () => {
  it("shows where the server is, without its token", () => {
    expect(serverLabel("http://127.0.0.1:8080/?token=secret")).toBe("127.0.0.1:8080");
    expect(serverLabel("https://box.lan/ide/?token=secret")).toBe("box.lan/ide");
  });
});

describe("startServer", () => {
  afterEach(() => {
    delete (window as { OpenIdeaAndroid?: unknown }).OpenIdeaAndroid;
    vi.unstubAllGlobals();
  });
  const android = (result: string) => {
    const start = vi.fn(() => result);
    (window as { OpenIdeaAndroid?: unknown }).OpenIdeaAndroid = { openServer: () => {}, startTermuxServer: start };
    return start;
  };
  it("starts only a server on this device, and only in the Android app", () => {
    expect(canStartServer("http://127.0.0.1:8080/?token=a")).toBe(false);
    android("started");
    expect(canStartServer("http://127.0.0.1:8080/?token=a")).toBe(true);
    expect(canStartServer("http://localhost/")).toBe(true);
    expect(canStartServer("http://box.lan:8080/")).toBe(false);
    expect(canStartServer("http://127.0.0.1.evil.com/")).toBe(false);
    expect(canStartServer("https://127.0.0.1:8080/")).toBe(false);
  });
  it("waits for the server Termux starts", async () => {
    const start = android("started");
    let up = false;
    vi.stubGlobal(
      "fetch",
      vi.fn(async () => (up ? new Response() : Promise.reject(new TypeError("refused")))),
    );
    setTimeout(() => (up = true), 1500);
    expect(await startServer("http://127.0.0.1:8080/", 5000)).toBe(true);
    expect(start).toHaveBeenCalledOnce();
  });
  it("gives up without Termux", async () => {
    android("no-termux");
    const fetch = vi.fn();
    vi.stubGlobal("fetch", fetch);
    expect(await startServer("http://127.0.0.1:8080/", 5000)).toBe(false);
    expect(fetch).not.toHaveBeenCalled();
  });
});
