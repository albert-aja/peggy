import { apiFetch } from "./apiClient";

export interface IconAsset { id: string; name: string; svg: string }
export interface SanitizedIcon { svg: string; removed: string[]; profile: string }
export const MAX_SVG_BYTES = 131072;

export function iconPreviewSource(value: string): string {
  return value.trim().startsWith("<svg")
    ? `data:image/svg+xml;charset=utf-8,${encodeURIComponent(value)}`
    : value;
}

export async function sanitizeIcon(svg: string): Promise<SanitizedIcon> {
  if (new TextEncoder().encode(svg).length > MAX_SVG_BYTES) throw new Error("iconAssets.tooLarge");
  const result = await apiFetch("/api/masterdata/icons/sanitize", { method: "POST", body: { svg } });
  if (!result || typeof result !== "object" || !("svg" in result) || typeof result.svg !== "string" ||
      !("profile" in result) || result.profile !== "flutter-svg-static-v1" ||
      !("removed" in result) || !Array.isArray(result.removed) || !result.removed.every(item => typeof item === "string")) {
    throw new Error("iconAssets.invalidResponse");
  }
  return { svg: result.svg, profile: result.profile, removed: result.removed };
}

export async function loadIconAssets(): Promise<IconAsset[]> {
  const data = await apiFetch("/api/masterdata/icons");
  if (!Array.isArray(data) || !data.every(item => item && typeof item === "object" &&
      typeof item.id === "string" && typeof item.name === "string" && typeof item.svg === "string")) {
    throw new Error("iconAssets.invalidResponse");
  }
  return data;
}

export function checkIconRendering(value: string): Promise<void> {
  return new Promise((resolve, reject) => {
    const image = new Image();
    const timer = setTimeout(() => {
      image.onload = null;
      image.onerror = null;
      reject(new Error("iconAssets.renderFailed"));
    }, 5000);
    image.onload = () => {
      clearTimeout(timer);
      if (!image.naturalWidth || !image.naturalHeight ||
          (value.startsWith("data:image/") && !value.startsWith("data:image/svg") &&
            (image.naturalWidth > 1024 || image.naturalHeight > 1024))) reject(new Error("iconAssets.renderFailed"));
      else resolve();
    };
    image.onerror = () => {
      clearTimeout(timer);
      reject(new Error("iconAssets.renderFailed"));
    };
    image.src = iconPreviewSource(value);
  });
}

export async function prepareIcon(value: string, original?: string): Promise<string> {
  if (!value.trim()) return "";
  if (value.trim().startsWith("<")) {
    const result = await sanitizeIcon(value);
    await checkIconRendering(result.svg);
    return result.svg;
  }
  if (value !== original && !/^data:image\/(?:png|jpeg);base64,/.test(value) &&
      !/^(?:https:\/\/|\/(?!\/)).+\.(?:png|jpe?g)(?:\?[^<>"']*)?$/i.test(value)) {
    throw new Error("iconAssets.importSvg");
  }
  await checkIconRendering(value);
  return value;
}

export async function readIconFile(file: File): Promise<string> {
  const svg = file.type === "image/svg+xml" || file.name.toLowerCase().endsWith(".svg");
  if (file.size > (svg ? MAX_SVG_BYTES : 524288)) throw new Error("iconAssets.tooLarge");
  if (!svg && !["image/png", "image/jpeg"].includes(file.type)) throw new Error("iconAssets.fileType");
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => typeof reader.result === "string" ? resolve(reader.result) : reject(new Error("iconAssets.fileReadFailed"));
    reader.onerror = () => reject(new Error("iconAssets.fileReadFailed"));
    if (svg) reader.readAsText(file);
    else reader.readAsDataURL(file);
  });
}
