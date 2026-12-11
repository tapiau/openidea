import { afterEach, describe, expect, it } from "vitest";
import { normalizeServer, savedServer, serverLabel, takeLaunchServer } from "./server";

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
