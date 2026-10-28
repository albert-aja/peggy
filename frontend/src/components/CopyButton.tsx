import {
  useCallback,
  useEffect,
  useRef,
  useState,
  type MouseEvent,
  type KeyboardEvent,
} from "react";
import { Check, Copy, X, Eye, EyeOff, ChevronDown, Link as LinkIcon, Hash } from "lucide-react";
import { useTranslation } from "react-i18next";
import { copyText } from "../lib/clipboard";
import { cn } from "../lib/utils";

export type CopyFormat = "raw" | "hash" | "link";
type CopyState = "idle" | "copied" | "error";

export function handleRowCopyShortcut(
  event: KeyboardEvent<HTMLTableRowElement>,
  id: string | number | undefined,
) {
  if (!event.altKey || !event.shiftKey || event.ctrlKey || event.metaKey ||
      event.key.toLowerCase() !== "c" || event.repeat ||
      event.target !== event.currentTarget || id === undefined) return;
  const button = Array.from(
    event.currentTarget.querySelectorAll<HTMLButtonElement>("button[data-copy-value]"),
  ).find((candidate) => candidate.dataset.copyValue === String(id));
  if (button) {
    event.preventDefault();
    event.stopPropagation();
    button.click();
  }
}

export function formatValueForClipboard(
  value: string,
  format: CopyFormat = "raw",
): string {
  if (!value) return "";
  if (format === "hash") {
    return value.startsWith("#") ? value : `#${value}`;
  }
  if (format === "link") {
    const url = new URL(window.location.href);
    url.searchParams.set("id", value);
    return url.toString();
  }
  return value;
}

export function maskSensitiveValue(value: string): string {
  if (!value) return "";
  // Email masking: al***@domain.com
  if (value.includes("@")) {
    const [local, domain] = value.split("@");
    if (!domain) return value;
    const maskedLocal =
      local.length <= 2
        ? `${local[0] || "*"}***`
        : `${local.slice(0, 2)}***${local.slice(-1)}`;
    return `${maskedLocal}@${domain}`;
  }

  // Token or long UUID masking: 3fa8****afa6
  if (value.length >= 16) {
    return `${value.slice(0, 4)}••••••••${value.slice(-4)}`;
  }

  if (value.length > 6) {
    return `${value.slice(0, 2)}••••${value.slice(-2)}`;
  }

  return "••••••••";
}

export interface CopyButtonProps {
  /** Full value placed on the clipboard (never the truncated display text). */
  value: string;
  /** What is being copied, used for the tooltip and screen readers, e.g. "transaction ID". */
  label?: string;
  /** Format of copied text: raw, # prefixed, or deep-link url */
  format?: CopyFormat;
  /** If true, renders a small format dropdown trigger */
  showFormatOptions?: boolean;
  masked?: boolean;
  className?: string;
}

/**
 * One-click copy button with transient "Copied!" tooltip and format options.
 * Stops click propagation so it is safe inside clickable table rows.
 */
export function CopyButton({
  value,
  label = "ID",
  format = "raw",
  showFormatOptions = false,
  masked = false,
  className,
}: CopyButtonProps) {
  const { t } = useTranslation();
  const [state, setState] = useState<CopyState>("idle");
  const [activeFormat, setActiveFormat] = useState<CopyFormat>(format);
  const [isMenuOpen, setIsMenuOpen] = useState(false);
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const containerRef = useRef<HTMLSpanElement>(null);

  useEffect(() => {
    setState("idle");
    setIsMenuOpen(false);
    if (timer.current) clearTimeout(timer.current);
  }, [value]);

  useEffect(() => {
    setActiveFormat(format);
  }, [format]);

  useEffect(() => {
    return () => {
      if (timer.current) clearTimeout(timer.current);
    };
  }, []);

  useEffect(() => {
    if (!isMenuOpen) return;
    const dismiss = (event: PointerEvent) => {
      if (event.target instanceof Node && !containerRef.current?.contains(event.target)) {
        setIsMenuOpen(false);
      }
    };
    document.addEventListener("pointerdown", dismiss);
    return () => document.removeEventListener("pointerdown", dismiss);
  }, [isMenuOpen]);

  const performCopy = useCallback(
    async (fmt: CopyFormat = activeFormat) => {
      const formatted = formatValueForClipboard(value, fmt);
      const ok = await copyText(formatted);
      setState(ok ? "copied" : "error");
      if (timer.current) clearTimeout(timer.current);
      timer.current = setTimeout(() => setState("idle"), 1500);
      setIsMenuOpen(false);
    },
    [value, activeFormat],
  );

  const handleClick = useCallback(
    async (e: MouseEvent<HTMLButtonElement>) => {
      e.stopPropagation();
      e.preventDefault();
      await performCopy();
    },
    [performCopy],
  );

  const handleKeyDown = useCallback(
    async (e: KeyboardEvent<HTMLButtonElement>) => {
      if (e.key === "Enter" || e.key === " ") {
        e.stopPropagation();
        e.preventDefault();
        await performCopy();
      }
    },
    [performCopy],
  );

  if (!value) return null;

  const tooltip =
    state === "copied"
      ? t("copy.copied", { defaultValue: "Copied!" })
      : state === "error"
      ? t("copy.copyFailed", { defaultValue: "Copy failed" })
      : masked
      ? t("copy.maskedTooltip", { defaultValue: "Masked sensitive reference - click to copy full value" })
      : t("copy.copyLabel", { label, defaultValue: `Copy ${label}` });

  return (
    <span ref={containerRef} className="relative inline-flex items-center gap-0.5"
      onKeyDown={(event) => {
        event.stopPropagation();
        if (event.key === "Escape") setIsMenuOpen(false);
      }}>
      <button
        type="button"
        onClick={handleClick}
        onKeyDown={handleKeyDown}
        aria-label={t("copy.copyLabel", { label, defaultValue: `Copy ${label}` })}
        data-copy-value={value}
        title={state === "idle" && !isMenuOpen ? tooltip : undefined}
        className={cn(
          "inline-flex items-center justify-center rounded p-0.5 text-muted-foreground transition-colors",
          "hover:bg-accent hover:text-foreground focus:outline-none focus-visible:ring-1 focus-visible:ring-primary",
          state === "copied" && "text-emerald-500 font-semibold",
          state === "error" && "text-rose-500",
          className,
        )}
      >
        {state === "copied" ? (
          <Check size={12} className="text-emerald-500" />
        ) : state === "error" ? (
          <X size={12} className="text-rose-500" />
        ) : (
          <Copy size={12} />
        )}
      </button>

      {/* Format options menu toggle if enabled */}
      {showFormatOptions && (
        <div className="relative">
          <button
            type="button"
            onClick={(e) => {
              e.stopPropagation();
              e.preventDefault();
              setIsMenuOpen((prev) => !prev);
            }}
            title={t("copy.chooseFormat", { defaultValue: "Choose copy format" })}
            aria-label={t("copy.chooseFormat", { defaultValue: "Choose copy format" })}
            aria-expanded={isMenuOpen}
            className="p-0.5 rounded text-muted-foreground hover:bg-accent hover:text-foreground transition-colors"
          >
            <ChevronDown size={10} />
          </button>

          {isMenuOpen && (
            <div
              className="absolute right-0 top-full mt-1 z-50 min-w-[140px] rounded-md border border-border bg-popover p-1 shadow-md text-xs"
              onClick={(e) => e.stopPropagation()}
            >
              <button
                type="button"
                onClick={() => {
                  setActiveFormat("raw");
                  performCopy("raw");
                }}
                className={cn(
                  "flex w-full items-center gap-2 rounded px-2 py-1 text-left text-xs transition-colors hover:bg-accent",
                  activeFormat === "raw" && "font-semibold text-primary",
                )}
              >
                <Copy size={11} />
                <span>{t("copy.copyRaw", { defaultValue: "Copy raw" })}</span>
              </button>
              <button
                type="button"
                onClick={() => {
                  setActiveFormat("hash");
                  performCopy("hash");
                }}
                className={cn(
                  "flex w-full items-center gap-2 rounded px-2 py-1 text-left text-xs transition-colors hover:bg-accent",
                  activeFormat === "hash" && "font-semibold text-primary",
                )}
              >
                <Hash size={11} />
                <span>{t("copy.copyHash", { defaultValue: "Copy with # prefix" })}</span>
              </button>
              <button
                type="button"
                onClick={() => {
                  setActiveFormat("link");
                  performCopy("link");
                }}
                className={cn(
                  "flex w-full items-center gap-2 rounded px-2 py-1 text-left text-xs transition-colors hover:bg-accent",
                  activeFormat === "link" && "font-semibold text-primary",
                )}
              >
                <LinkIcon size={11} />
                <span>{t("copy.copyLink", { defaultValue: "Copy record link" })}</span>
              </button>
            </div>
          )}
        </div>
      )}

      {/* Transient Tooltip */}
      {state !== "idle" && (
        <span
          role="status"
          aria-live="polite"
          className={cn(
            "pointer-events-none absolute -top-7 left-1/2 z-50 -translate-x-1/2 whitespace-nowrap rounded px-2 py-0.5 text-[10px] font-medium text-white shadow",
            state === "copied" ? "bg-emerald-600" : "bg-rose-600",
          )}
        >
          {tooltip}
        </span>
      )}
    </span>
  );
}

export interface CopyableIdProps {
  value: string | number | null | undefined;
  /** Show only the first N characters followed by an ellipsis; the full value is still copied. */
  truncate?: number;
  /** Text before the value (e.g. "#"). */
  prefix?: string;
  label?: string;
  /** Format of copied value */
  format?: CopyFormat;
  /** Show format selector dropdown */
  showFormatOptions?: boolean;
  /** Mask sensitive value with audit-safe toggle */
  mask?: boolean;
  className?: string;
}

/** Monospace identifier with a copy button and optional masking/format beside it. */
export function CopyableId({
  value,
  truncate,
  prefix,
  label = "ID",
  format = "raw",
  showFormatOptions = false,
  mask = false,
  className,
}: CopyableIdProps) {
  const { t } = useTranslation();
  const [revealedValue, setRevealedValue] = useState<string | null>(null);
  const isUnmasked = !mask || revealedValue === String(value);

  if (value === null || value === undefined || value === "") {
    return <span className="text-muted-foreground">—</span>;
  }
  const full = String(value);

  const displayString = mask && !isUnmasked ? maskSensitiveValue(full) : full;
  const shown =
    truncate && displayString.length > truncate
      ? `${displayString.slice(0, truncate)}…`
      : displayString;

  return (
    <span
      className={cn(
        "inline-flex items-center gap-1 text-xs font-mono text-muted-foreground",
        className,
      )}
    >
      <span title={mask && !isUnmasked ? undefined : full} className="truncate">
        {prefix}
        {shown}
      </span>

      {/* Mask toggle button if mask mode is enabled */}
      {mask && (
        <button
          type="button"
          onClick={(e) => {
            e.stopPropagation();
            e.preventDefault();
            setRevealedValue(isUnmasked ? null : full);
          }}
          title={
            isUnmasked
              ? t("copy.hideSensitive", { defaultValue: "Mask sensitive reference" })
              : t("copy.revealSensitive", {
                  defaultValue: "Masked sensitive reference - click to reveal",
                })
          }
          aria-label={isUnmasked
            ? t("copy.hideSensitive", { defaultValue: "Mask sensitive reference" })
            : t("copy.revealSensitive", { defaultValue: "Masked sensitive reference - click to reveal" })}
          className="p-0.5 text-muted-foreground hover:text-foreground transition-colors"
        >
          {isUnmasked ? <EyeOff size={11} /> : <Eye size={11} />}
        </button>
      )}

      <CopyButton
        value={full}
        label={label}
        format={format}
        showFormatOptions={showFormatOptions}
        masked={mask && !isUnmasked}
      />
    </span>
  );
}

export interface CopyAllButtonProps<T> {
  items: T[];
  idKey?: keyof T;
  label?: string;
  className?: string;
}

/**
 * Table action button to copy all currently visible IDs to clipboard, newline-delimited.
 */
export function CopyAllButton<T extends object>({
  items,
  idKey = "id" as keyof T,
  label = "IDs",
  className,
}: CopyAllButtonProps<T>) {
  const { t } = useTranslation();
  const [state, setState] = useState<CopyState>("idle");
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);

  useEffect(() => {
    return () => {
      if (timer.current) clearTimeout(timer.current);
    };
  }, []);

  const ids = items
    .map((item) => item[idKey])
    .filter((value) => typeof value === "string" || typeof value === "number")
    .map(String)
    .filter(Boolean);
  const text = ids.join("\n");
  useEffect(() => {
    setState("idle");
    if (timer.current) clearTimeout(timer.current);
  }, [text]);

  const handleCopyAll = async (e: MouseEvent<HTMLButtonElement>) => {
    e.stopPropagation();
    e.preventDefault();
    const ok = await copyText(text);
    setState(ok ? "copied" : "error");
    if (timer.current) clearTimeout(timer.current);
    timer.current = setTimeout(() => setState("idle"), 2000);
  };

  if (ids.length === 0) return null;
  const copied = state === "copied";
  const message = state === "error"
    ? t("copy.copyFailed", { defaultValue: "Copy failed" })
    : copied
    ? t("copy.allCopied", { count: ids.length, label, defaultValue: `Copied ${ids.length} ${label}!` })
    : t("copy.copyAll", { count: ids.length, label, defaultValue: `Copy all ${ids.length} ${label}` });

  return (
    <div className="relative inline-flex">
      <button
        type="button"
        onClick={handleCopyAll}
        className={cn(
          "inline-flex items-center gap-1.5 px-2.5 py-1 text-xs font-medium rounded-md border border-border/80 bg-background hover:bg-accent text-foreground transition-colors shadow-xs",
          copied && "text-emerald-600 border-emerald-500/40 bg-emerald-500/10",
          state === "error" && "text-rose-500",
          className,
        )}
        title={message}
      >
        {copied ? (
          <Check size={12} className="text-emerald-500" />
        ) : (
          <Copy size={12} />
        )}
        <span>{message}</span>
      </button>
      {state !== "idle" && <span role="status" aria-live="polite" className="sr-only">{message}</span>}
    </div>
  );
}

export default CopyButton;
