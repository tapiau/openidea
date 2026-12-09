import { describe, expect, it } from "vitest";
import { normalizeServer } from "./server";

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
