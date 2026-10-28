import { describe, it, expect, vi, beforeEach, afterEach } from "vitest";
import { copyText } from "../lib/clipboard";

describe("clipboard utility", () => {
  const originalClipboard = navigator.clipboard;
  const originalSecureContext = window.isSecureContext;
  const originalExecCommand = document.execCommand;

  beforeEach(() => {
    vi.restoreAllMocks();
  });

  afterEach(() => {
    document.execCommand = originalExecCommand;
    Object.defineProperty(window, "isSecureContext", { value: originalSecureContext, configurable: true });
    Object.defineProperty(navigator, "clipboard", {
      value: originalClipboard,
      writable: true,
      configurable: true,
    });
  });

  it("uses navigator.clipboard.writeText when secure context is available", async () => {
    const writeTextMock = vi.fn().mockResolvedValue(undefined);
    Object.defineProperty(navigator, "clipboard", {
      value: { writeText: writeTextMock },
      writable: true,
      configurable: true,
    });
    Object.defineProperty(window, "isSecureContext", {
      value: true,
      writable: true,
      configurable: true,
    });

    const success = await copyText("sample-token-123");
    expect(success).toBe(true);
    expect(writeTextMock).toHaveBeenCalledWith("sample-token-123");
  });

  it("falls back to document.execCommand when clipboard API fails or is insecure", async () => {
    Object.defineProperty(window, "isSecureContext", {
      value: false,
      writable: true,
      configurable: true,
    });

    const execCommandMock = vi.fn().mockReturnValue(true);
    document.execCommand = execCommandMock;

    const success = await copyText("fallback-text");
    expect(success).toBe(true);
    expect(execCommandMock).toHaveBeenCalledWith("copy");
  });

  it("falls back after async permission rejection and restores focus", async () => {
    const writeText = vi.fn().mockRejectedValue(new Error("NotAllowedError"));
    Object.defineProperty(navigator, "clipboard", { value: { writeText }, configurable: true });
    Object.defineProperty(window, "isSecureContext", { value: true, configurable: true });
    document.execCommand = vi.fn().mockReturnValue(true);
    const button = document.createElement("button");
    document.body.appendChild(button);
    button.focus();
    expect(await copyText("full-uuid")).toBe(true);
    expect(writeText).toHaveBeenCalledWith("full-uuid");
    expect(document.execCommand).toHaveBeenCalledWith("copy");
    expect(document.activeElement).toBe(button);
    expect(document.querySelector("textarea")).toBeNull();
    button.remove();
  });

  it.each(["false", "throw"])("cleans up after legacy copy failure: %s", async (failure) => {
    Object.defineProperty(window, "isSecureContext", { value: false, configurable: true });
    document.execCommand = vi.fn(() => {
      if (failure === "throw") throw new Error("Copy denied");
      return false;
    });
    expect(await copyText("sensitive-reference")).toBe(false);
    expect(document.querySelector("textarea")).toBeNull();
  });
});
