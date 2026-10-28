import React from "react";
import { describe, it, expect, vi, beforeEach, afterEach } from "vitest";
import { render, screen, fireEvent, act } from "@testing-library/react";
import {
  CopyButton,
  CopyableId,
  CopyAllButton,
  formatValueForClipboard,
  maskSensitiveValue,
} from "../components/CopyButton";
import * as clipboardModule from "../lib/clipboard";

afterEach(() => vi.restoreAllMocks());

// Mock i18n
vi.mock("react-i18next", () => ({
  useTranslation: () => ({
    t: (key: string, opts?: { label?: string; count?: number; defaultValue?: string }) => {
      if (opts?.defaultValue) {
        let text = opts.defaultValue;
        if (opts.label) text = text.replace("{{label}}", opts.label).replace("{label}", opts.label);
        if (opts.count !== undefined) text = text.replace("{{count}}", String(opts.count));
        return text;
      }
      return key;
    },
  }),
}));

describe("formatValueForClipboard and maskSensitiveValue helpers", () => {
  it("formats value correctly for raw, hash, and link formats", () => {
    expect(formatValueForClipboard("abc-123", "raw")).toBe("abc-123");
    expect(formatValueForClipboard("abc-123", "hash")).toBe("#abc-123");
    expect(formatValueForClipboard("#abc-123", "hash")).toBe("#abc-123");
    expect(formatValueForClipboard("abc-123", "link")).toContain("?id=abc-123");
  });

  it("masks sensitive email and token values appropriately", () => {
    expect(maskSensitiveValue("albert@example.com")).toBe("al***t@example.com");
    expect(maskSensitiveValue("3fa85f64-5717-4562-b3fc-2c963f66afa6")).toBe("3fa8••••••••afa6");
    expect(maskSensitiveValue("abcdef")).toBe("••••••••");
    expect(maskSensitiveValue("abcdefgh")).toBe("ab••••gh");
  });

  it("preserves hash route and filters when encoding a record link", () => {
    const original = window.location.href;
    window.history.replaceState(null, "", "/admin?filter=pending#/users");
    const link = new URL(formatValueForClipboard("id /?#&", "link"));
    expect(link.hash).toBe("#/users");
    expect(link.searchParams.get("filter")).toBe("pending");
    expect(link.searchParams.get("id")).toBe("id /?#&");
    window.history.replaceState(null, "", original);
  });
});

describe("CopyButton Component", () => {
  beforeEach(() => {
    vi.useFakeTimers();
  });

  afterEach(() => {
    vi.useRealTimers();
    vi.restoreAllMocks();
  });

  it("copies full value to clipboard and shows transient Copied! tooltip", async () => {
    const copySpy = vi.spyOn(clipboardModule, "copyText").mockResolvedValue(true);

    render(<CopyButton value="9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d" label="Test ID" />);

    const button = screen.getByRole("button", { name: /copy test id/i });
    expect(button).toBeInTheDocument();

    await act(async () => {
      fireEvent.click(button);
    });

    expect(copySpy).toHaveBeenCalledWith("9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d");
    expect(screen.getByRole("status")).toHaveTextContent("Copied!");

    // Advance timer past 1500ms
    act(() => {
      vi.advanceTimersByTime(1600);
    });

    expect(screen.queryByRole("status")).not.toBeInTheDocument();
  });

  it("shows error tooltip if clipboard copy fails", async () => {
    vi.spyOn(clipboardModule, "copyText").mockResolvedValue(false);

    render(<CopyButton value="failing-id" label="Ticket" />);
    const button = screen.getByRole("button", { name: /copy ticket/i });

    await act(async () => {
      fireEvent.click(button);
    });

    expect(screen.getByRole("status")).toHaveTextContent("Copy failed");
  });

  it("isolates click events so parent row click is not triggered", async () => {
    vi.spyOn(clipboardModule, "copyText").mockResolvedValue(true);
    const parentClick = vi.fn();

    render(
      <div onClick={parentClick} data-testid="parent-row">
        <CopyButton value="row-123" label="Row ID" />
      </div>
    );

    const button = screen.getByRole("button", { name: /copy row id/i });
    await act(async () => {
      fireEvent.click(button);
    });

    expect(parentClick).not.toHaveBeenCalled();
  });

  it.each(["Enter", " "])("supports keyboard copy without row activation: %s", async (key) => {
    const copySpy = vi.spyOn(clipboardModule, "copyText").mockResolvedValue(true);
    const parentKey = vi.fn();
    render(<div onKeyDown={parentKey}><CopyButton value="keyboard-id" /></div>);
    await act(async () => fireEvent.keyDown(screen.getByRole("button"), { key }));
    expect(copySpy).toHaveBeenCalledTimes(1);
    expect(copySpy).toHaveBeenCalledWith("keyboard-id");
    expect(parentKey).not.toHaveBeenCalled();
  });

  it("copies selected formats, retains format, and dismisses menu on Escape", async () => {
    const copySpy = vi.spyOn(clipboardModule, "copyText").mockResolvedValue(true);
    const parentClick = vi.fn();
    render(<div onClick={parentClick}><CopyButton value="record-id" showFormatOptions /></div>);
    fireEvent.click(screen.getByRole("button", { name: "Choose copy format" }));
    await act(async () => fireEvent.click(screen.getByRole("button", { name: "Copy with # prefix" })));
    expect(copySpy).toHaveBeenLastCalledWith("#record-id");
    await act(async () => fireEvent.click(screen.getByRole("button", { name: "Copy ID" })));
    expect(copySpy).toHaveBeenLastCalledWith("#record-id");
    expect(parentClick).not.toHaveBeenCalled();
    fireEvent.click(screen.getByRole("button", { name: "Choose copy format" }));
    fireEvent.keyDown(screen.getByRole("button", { name: "Copy raw" }), { key: "Escape" });
    expect(screen.queryByRole("button", { name: "Copy raw" })).not.toBeInTheDocument();
  });

  it("dismisses format menu on outside interaction", () => {
    render(<CopyButton value="record-id" showFormatOptions />);
    fireEvent.click(screen.getByRole("button", { name: "Choose copy format" }));
    fireEvent.pointerDown(document.body);
    expect(screen.queryByRole("button", { name: "Copy raw" })).not.toBeInTheDocument();
  });
});

describe("CopyableId Component", () => {
  it("renders truncated text while copying full underlying value", async () => {
    const copySpy = vi.spyOn(clipboardModule, "copyText").mockResolvedValue(true);
    const fullUuid = "3fa85f64-5717-4562-b3fc-2c963f66afa6";

    render(<CopyableId value={fullUuid} truncate={8} prefix="#" label="Pocket ID" />);

    // Should display truncated text with prefix
    expect(screen.getByText("#3fa85f64…")).toBeInTheDocument();

    // Clicking copy copies full UUID
    const button = screen.getByRole("button", { name: /copy pocket id/i });
    await act(async () => {
      fireEvent.click(button);
    });

    expect(copySpy).toHaveBeenCalledWith(fullUuid);
  });

  it("supports audit-safe masking with reveal toggle", async () => {
    const secretEmail = "audit-officer@peggy.internal";
    render(<CopyableId value={secretEmail} mask={true} label="Email" />);

    // Initially masked
    expect(screen.getByText(/au\*\*\*r@peggy\.internal/)).toBeInTheDocument();

    // Toggle reveal
    const revealBtn = screen.getByTitle(/click to reveal/i);
    fireEvent.click(revealBtn);

    expect(screen.getByText(secretEmail)).toBeInTheDocument();
  });

  it("keeps masked value out of hover text, copies original and masks new records", async () => {
    const copySpy = vi.spyOn(clipboardModule, "copyText").mockResolvedValue(true);
    const { container, rerender } = render(<CopyableId value="first@example.com" mask label="Email" />);
    expect(container.querySelector('[title="first@example.com"]')).toBeNull();
    await act(async () => fireEvent.click(screen.getByRole("button", { name: "Copy Email" })));
    expect(copySpy).toHaveBeenCalledWith("first@example.com");
    fireEvent.click(screen.getByRole("button", { name: /click to reveal/i }));
    expect(screen.getByText("first@example.com")).toBeInTheDocument();
    rerender(<CopyableId value="second@example.com" mask label="Email" />);
    expect(screen.queryByText("second@example.com")).not.toBeInTheDocument();
    expect(container.querySelector('[title="second@example.com"]')).toBeNull();
  });
});

describe("CopyAllButton Component", () => {
  it("copies all visible record IDs newline-delimited", async () => {
    const copySpy = vi.spyOn(clipboardModule, "copyText").mockResolvedValue(true);
    const items = [
      { id: "uuid-1", name: "Alpha" },
      { id: "uuid-2", name: "Beta" },
      { id: "uuid-3", name: "Gamma" },
    ];

    render(<CopyAllButton items={items} idKey="id" label="Visible Items" />);

    const button = screen.getByRole("button", { name: /copy all 3 visible items/i });
    expect(button).toBeInTheDocument();

    await act(async () => {
      fireEvent.click(button);
    });

    expect(copySpy).toHaveBeenCalledWith("uuid-1\nuuid-2\nuuid-3");
  });

  it("counts only valid references and announces failures", async () => {
    const copySpy = vi.spyOn(clipboardModule, "copyText").mockResolvedValue(false);
    render(<CopyAllButton items={[{ id: "" }, { id: null }, { id: 0 }, { id: "uuid" }]} />);
    await act(async () => fireEvent.click(screen.getByRole("button", { name: /copy all 2 IDs/i })));
    expect(copySpy).toHaveBeenCalledWith("0\nuuid");
    expect(screen.getByRole("status")).toHaveTextContent("Copy failed");
  });

  it("hides copy-all when no references exist", () => {
    render(<CopyAllButton items={[{ id: null }, { id: "" }]} />);
    expect(screen.queryByRole("button")).not.toBeInTheDocument();
  });
});
