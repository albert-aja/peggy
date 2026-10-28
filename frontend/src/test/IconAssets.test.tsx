import { act, fireEvent, render, screen, waitFor } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { apiFetch } from "../lib/apiClient";
import { checkIconRendering, iconPreviewSource, prepareIcon, readIconFile, sanitizeIcon } from "../lib/iconAssets";
import { IconAssetPicker } from "../components/masterdata/IconAssetPicker";
import { useCategoryStore } from "../stores/categoryStore";
import { useInstitutionStore } from "../stores/institutionStore";
import { Categories } from "../pages/masterdata/Categories";
import { Institutions } from "../pages/masterdata/Institutions";
import { useInstitutionTypeStore } from "../stores/institutionTypeStore";
import { ToastProvider } from "../components/Toast";

vi.mock("../lib/apiClient", () => ({ apiFetch: vi.fn() }));
vi.mock("../components/masterdata/SmartphoneMockupPreview", () => ({ SmartphoneMockupPreview: () => null }));
vi.mock("react-i18next", () => ({
  useTranslation: () => ({ t: (key: string, options?: { name?: string; items?: string; defaultValue?: string }) =>
    options?.name ? `${key} ${options.name}` : options?.items ? `${key} ${options.items}` : options?.defaultValue ?? key }),
}));

const svg = '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"><circle cx="12" cy="12" r="10"></circle></svg>';
const result = { svg, removed: ["element:script"], profile: "flutter-svg-static-v1" };
let imageFails = false;
let imagePending = false;
let width = 24;
const loadedSources: string[] = [];

beforeEach(() => {
  imageFails = false;
  imagePending = false;
  width = 24;
  loadedSources.length = 0;
  vi.stubGlobal("Image", class {
    naturalWidth = width;
    naturalHeight = 24;
    onload: (() => void) | null = null;
    onerror: (() => void) | null = null;
    set src(value: string) {
      loadedSources.push(value);
      if (!imagePending) queueMicrotask(() => imageFails ? this.onerror?.() : this.onload?.());
    }
  });
  vi.mocked(apiFetch).mockImplementation(async path => {
    if (path === "/api/masterdata/icons") return [{ id: "bank", name: "bank", svg }];
    if (path === "/api/masterdata/icons/sanitize") return result;
    throw new Error("Unexpected API path");
  });
});
afterEach(() => { vi.unstubAllGlobals(); vi.clearAllMocks(); vi.useRealTimers(); });

describe("icon validation", () => {
  it("only sends canonical sanitized SVG to image decoding", async () => {
    const raw = "<svg><script>unsafe()</script></svg>";
    expect(await prepareIcon(raw)).toBe(svg);
    expect(apiFetch).toHaveBeenCalledWith("/api/masterdata/icons/sanitize", { method: "POST", body: { svg: raw } });
    expect(loadedSources).toEqual([iconPreviewSource(svg)]);
    expect(loadedSources[0]).not.toContain("unsafe");
  });
  it("blocks malformed responses and excessive SVG size", async () => {
    vi.mocked(apiFetch).mockResolvedValue({ svg: "<svg/>", profile: "other", removed: [] });
    await expect(sanitizeIcon("<svg/>")).rejects.toThrow("iconAssets.invalidResponse");
    await expect(sanitizeIcon("x".repeat(131073))).rejects.toThrow("iconAssets.tooLarge");
    expect(loadedSources).toEqual([]);
  });
  it("blocks image decode failures and oversized raster dimensions", async () => {
    imageFails = true;
    await expect(prepareIcon("<svg/>")).rejects.toThrow("iconAssets.renderFailed");
    imageFails = false;
    width = 1025;
    await expect(prepareIcon("data:image/png;base64,AAAA")).rejects.toThrow("iconAssets.renderFailed");
  });
  it("times out failed browser image loading", async () => {
    vi.useFakeTimers();
    imagePending = true;
    const check = expect(checkIconRendering(svg)).rejects.toThrow("iconAssets.renderFailed");
    await vi.advanceTimersByTimeAsync(5001);
    await check;
  });
  it("rejects new external SVG links and supports empty/removal", async () => {
    await expect(prepareIcon("https://example.invalid/icon.svg")).rejects.toThrow("iconAssets.importSvg");
    expect(await prepareIcon("")).toBe("");
    expect(apiFetch).not.toHaveBeenCalled();
    expect(await prepareIcon("https://example.invalid/icon.svg", "https://example.invalid/icon.svg")).toBe("https://example.invalid/icon.svg");
  });
  it("reads SVG as text and rejects unsupported or oversized imports", async () => {
    expect(await readIconFile(new File([svg], "icon.svg", { type: "image/svg+xml" }))).toBe(svg);
    await expect(readIconFile(new File(["x"], "icon.gif", { type: "image/gif" }))).rejects.toThrow("iconAssets.fileType");
    await expect(readIconFile(new File(["x".repeat(131073)], "icon.svg"))).rejects.toThrow("iconAssets.tooLarge");
  });
});

describe("asset picker", () => {
  it("browses and filters library, sanitizes selection, checks rendering and exposes removals", async () => {
    const onChange = vi.fn();
    render(<IconAssetPicker value="" onChange={onChange} onBusyChange={vi.fn()} />);
    await screen.findByRole("button", { name: "iconAssets.select bank" }, { timeout: 5000 });
    fireEvent.change(screen.getByRole("textbox", { name: "iconAssets.search" }), { target: { value: "food" } });
    expect(screen.queryByRole("button", { name: "iconAssets.select bank" })).not.toBeInTheDocument();
    fireEvent.change(screen.getByRole("textbox", { name: "iconAssets.search" }), { target: { value: "" } });
    await act(async () => fireEvent.click(screen.getByRole("button", { name: "iconAssets.select bank" })));
    await waitFor(() => expect(onChange).toHaveBeenCalledWith(svg));
    expect(screen.getByRole("status")).toHaveTextContent("element:script");
  });
  it("blocks parent save while draft is unvalidated and retains old icon after failure", async () => {
    const onChange = vi.fn();
    const onBusyChange = vi.fn();
    render(<IconAssetPicker value={svg} onChange={onChange} onBusyChange={onBusyChange} />);
    await screen.findByRole("button", { name: "iconAssets.select bank" }, { timeout: 5000 });
    fireEvent.change(screen.getByRole("textbox", { name: "iconAssets.markup" }), { target: { value: "<broken/>" } });
    expect(onBusyChange).toHaveBeenLastCalledWith(true);
    vi.mocked(apiFetch).mockRejectedValue(new Error("Invalid SVG XML"));
    fireEvent.click(screen.getByRole("button", { name: "iconAssets.sanitize" }));
    await screen.findByRole("alert");
    expect(onChange).not.toHaveBeenCalled();
    expect(onBusyChange).toHaveBeenLastCalledWith(true);
    fireEvent.click(screen.getByRole("button", { name: "iconAssets.clear" }));
    expect(onChange).toHaveBeenCalledWith("");
    await waitFor(() => expect(onBusyChange).toHaveBeenLastCalledWith(false));
  });
  it("reports library network errors and supports retry", async () => {
    vi.mocked(apiFetch).mockRejectedValueOnce(new Error("Offline"));
    render(<IconAssetPicker value="" onChange={vi.fn()} onBusyChange={vi.fn()} />);
    expect(await screen.findByRole("alert")).toHaveTextContent("Offline");
    fireEvent.click(screen.getByRole("button", { name: "iconAssets.retry" }));
    expect(await screen.findByRole("button", { name: "iconAssets.select bank" }, { timeout: 5000 })).toBeInTheDocument();
  });
});

describe("icon persistence API contracts", () => {
  it("maps category snake-case fields to canonical backend JSON and restores SVG", async () => {
    vi.mocked(apiFetch).mockResolvedValue({ id: 2, name: "Food", type: "expense", svgPath: svg, sortOrder: 3 });
    const category = await useCategoryStore.getState().createCategory({ name: "Food", type: "expense", svg_path: svg, sort_order: 3 });
    expect(category.svg_path).toBe(svg);
    expect(category.sort_order).toBe(3);
    expect(apiFetch).toHaveBeenLastCalledWith("/api/categories", expect.objectContaining({
      body: { name: "Food", type: "expense", svgPath: svg, sortOrder: 3 },
    }));
  });

  describe("master data dialogs", () => {
    beforeEach(() => {
      useCategoryStore.setState({ categories: [], error: null, loading: false });
      useInstitutionStore.setState({ items: [], error: null, loading: false });
      useInstitutionTypeStore.setState({ items: [], error: null });
      vi.mocked(apiFetch).mockImplementation(async (path, options) => {
        if (path === "/api/masterdata/icons") return [{ id: "bank", name: "bank", svg }];
        if (path === "/api/masterdata/icons/sanitize") return result;
        if (options?.method === "POST") return { id: 1, ...(options.body as object) };
        return [];
      });
    });
    it("category form blocks unvalidated drafts and persists canonical SVG only", async () => {
      render(<ToastProvider><Categories /></ToastProvider>);
      fireEvent.click(screen.getByRole("button", { name: "common.add menu.categories" }));
      fireEvent.change(screen.getByPlaceholderText("categories.form.namePlaceholder"), { target: { value: "Food" } });
      fireEvent.change(screen.getByRole("textbox", { name: "iconAssets.markup" }), { target: { value: "<svg><script/></svg>" } });
      expect(screen.getByRole("button", { name: "common.create" })).toBeDisabled();
      fireEvent.click(screen.getByRole("button", { name: "iconAssets.sanitize" }));
      await waitFor(() => expect(screen.getByRole("button", { name: "common.create" })).toBeEnabled());
      fireEvent.submit(screen.getByRole("button", { name: "common.create" }).closest("form")!);
      await waitFor(() => expect(apiFetch).toHaveBeenCalledWith("/api/categories", expect.objectContaining({
        method: "POST", body: { name: "Food", type: "expense", svgPath: svg, sortOrder: 0 },
      })));
    });
    it("institution form persists selected asset and blocks saves if final render fails", async () => {
      render(<ToastProvider><Institutions /></ToastProvider>);
      fireEvent.click(screen.getByRole("button", { name: "common.add menu.institutions" }));
      fireEvent.change(screen.getByPlaceholderText("Enter institution name (e.g. Bank Central Asia)"), { target: { value: "My Bank" } });
      fireEvent.click(await screen.findByRole("button", { name: "iconAssets.select bank" }));
      await waitFor(() => expect(screen.getByRole("button", { name: "common.create" })).toBeEnabled());
      imageFails = true;
      fireEvent.submit(screen.getByRole("button", { name: "common.create" }).closest("form")!);
      await screen.findByText("iconAssets.renderFailed");
      expect(vi.mocked(apiFetch).mock.calls.filter(([path, options]) => path === "/api/institutions" && options?.method === "POST")).toHaveLength(0);
      imageFails = false;
      fireEvent.submit(screen.getByRole("button", { name: "common.create" }).closest("form")!);
      await waitFor(() => expect(apiFetch).toHaveBeenCalledWith("/api/institutions", expect.objectContaining({
        method: "POST", body: { name: "My Bank", code: "my-bank", type: "bank", itemOrder: 0, iconLogo: svg },
      })));
    });
  });
  it("persists institution icons as JSON rather than unsupported multipart", async () => {
    vi.mocked(apiFetch).mockResolvedValue({ id: 4, name: "Bank", code: "bank", type: "bank", iconLogo: svg });
    const body = { name: "Bank", code: "bank", type: "bank", itemOrder: 1, iconLogo: svg };
    const institution = await useInstitutionStore.getState().createItem(body);
    expect(institution.icon_logo).toBe(svg);
    expect(apiFetch).toHaveBeenLastCalledWith("/api/institutions", expect.objectContaining({ body }));
    expect(body).not.toBeInstanceOf(FormData);
  });
});
