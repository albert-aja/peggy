import React, { useState } from "react";
import { iconPreviewSource } from "../../lib/iconAssets";
import {
  Sun,
  Moon,
  Sparkles,
  Smartphone,
  CheckCircle2,
  List,
  LayoutGrid,
  CreditCard,
  Building2,
  Store,
  Tag,
  Wifi,
  Signal,
  Battery,
  ShieldCheck,
  Palette,
  ChevronLeft,
  MoreVertical,
  Search,
  ArrowUpRight,
  ArrowDownLeft,
} from "lucide-react";

export type MockupMode = "category" | "merchant" | "institution";
export type MobileTheme = "light" | "dark" | "midnight";
export type MockupContext = "feed" | "grid" | "detail";

export interface SmartphoneMockupPreviewProps {
  mode: MockupMode;
  name: string;
  icon?: string;
  color?: string;
  onColorChange?: (hex: string) => void;
  type?: "income" | "expense";
  code?: string;
  institutionType?: string;
  description?: string;
  sortOrder?: number;
  className?: string;
}

export const BRAND_COLOR_PRESETS = [
  { name: "Emerald", hex: "#10B981" },
  { name: "Teal", hex: "#0D9488" },
  { name: "Sky", hex: "#0284C7" },
  { name: "Royal", hex: "#2563EB" },
  { name: "Indigo", hex: "#4F46E5" },
  { name: "Purple", hex: "#7C3AED" },
  { name: "Pink", hex: "#DB2777" },
  { name: "Rose", hex: "#E11D48" },
  { name: "Amber", hex: "#D97706" },
  { name: "Orange", hex: "#EA580C" },
  { name: "Slate", hex: "#475569" },
];

function hexToRgb(hex: string): { r: number; g: number; b: number } | null {
  const clean = hex.replace("#", "").trim();
  if (clean.length === 3) {
    return {
      r: parseInt(clean[0] + clean[0], 16),
      g: parseInt(clean[1] + clean[1], 16),
      b: parseInt(clean[2] + clean[2], 16),
    };
  }
  if (clean.length === 6) {
    return {
      r: parseInt(clean.substring(0, 2), 16),
      g: parseInt(clean.substring(2, 4), 16),
      b: parseInt(clean.substring(4, 6), 16),
    };
  }
  return null;
}

function getLuminance(r: number, g: number, b: number): number {
  const a = [r, g, b].map((v) => {
    v /= 255;
    return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
  });
  return 0.2126 * a[0] + 0.7152 * a[1] + 0.0722 * a[2];
}

function getContrastRatio(hex1: string, hex2: string): number {
  const rgb1 = hexToRgb(hex1) || { r: 255, g: 255, b: 255 };
  const rgb2 = hexToRgb(hex2) || { r: 0, g: 0, b: 0 };
  const l1 = getLuminance(rgb1.r, rgb1.g, rgb1.b);
  const l2 = getLuminance(rgb2.r, rgb2.g, rgb2.b);
  const brighter = Math.max(l1, l2);
  const darker = Math.min(l1, l2);
  return (brighter + 0.05) / (darker + 0.05);
}

export function SmartphoneMockupPreview({
  mode,
  name,
  icon = "",
  color = "#2563EB",
  onColorChange,
  type = "expense",
  code = "",
  institutionType = "",
  description = "",
  className = "",
}: SmartphoneMockupPreviewProps) {
  const [theme, setTheme] = useState<MobileTheme>("light");
  const [context, setContext] = useState<MockupContext>("feed");

  const effectiveColor = color || (type === "income" ? "#10B981" : "#2563EB");
  const displayName = name.trim() || (mode === "category" ? "New Category" : mode === "merchant" ? "New Merchant" : "New Institution");

  // Determine fallback monogram (first 2-3 letters)
  const monogram = displayName
    .split(/\s+/)
    .slice(0, 2)
    .map((w) => w[0]?.toUpperCase() || "")
    .join("") || "PG";

  // WCAG contrast check against active phone card background
  const bgHex = theme === "light" ? "#FFFFFF" : theme === "dark" ? "#1E293B" : "#0A0A0A";
  const contrastRatio = getContrastRatio(effectiveColor, bgHex);
  const contrastFormatted = contrastRatio.toFixed(1) + " : 1";
  const isAaa = contrastRatio >= 7.0;
  const isAa = contrastRatio >= 4.5;
  const isLargeAa = contrastRatio >= 3.0;

  // Theme-specific styles for the mobile screen interior
  const screenBg =
    theme === "light"
      ? "bg-slate-50 text-slate-900"
      : theme === "dark"
      ? "bg-slate-950 text-slate-100"
      : "bg-black text-neutral-100";

  const cardBg =
    theme === "light"
      ? "bg-white border-slate-200/80 shadow-sm"
      : theme === "dark"
      ? "bg-slate-900 border-slate-800 shadow-sm"
      : "bg-neutral-900/90 border-neutral-800 shadow-sm";

  const subtextCls =
    theme === "light" ? "text-slate-500" : theme === "dark" ? "text-slate-400" : "text-neutral-400";

  const renderIconBadge = (size: "sm" | "md" | "lg" = "md") => {
    const sizeClasses = {
      sm: "w-8 h-8 rounded-lg text-xs",
      md: "w-10 h-10 rounded-xl text-sm",
      lg: "w-14 h-14 rounded-2xl text-base",
    }[size];

    const isUrl = icon && (icon.trim().startsWith("<svg") || icon.startsWith("/") || icon.startsWith("https://") || icon.startsWith("data:") || icon.startsWith("blob:"));

    return (
      <div
        className={`${sizeClasses} flex items-center justify-center font-bold tracking-wider relative flex-shrink-0 transition-transform duration-200 shadow-sm overflow-hidden`}
        style={{
          backgroundColor: effectiveColor,
          color: getContrastRatio(effectiveColor, "#FFFFFF") >= 2.8 ? "#FFFFFF" : "#0F172A",
        }}
      >
        {isUrl ? (
          <img
            src={iconPreviewSource(icon)}
            alt={displayName}
            className="w-full h-full object-contain p-1.5"
            onError={(e) => {
              // Hide broken image and reveal monogram
              (e.target as HTMLElement).style.display = "none";
            }}
          />
        ) : (
          <span>{monogram}</span>
        )}
      </div>
    );
  };

  return (
    <div className={`flex flex-col items-center w-full max-w-sm select-none ${className}`}>
      {/* Top Preview Controls Toolbar */}
      <div className="w-full bg-card/60 backdrop-blur-sm border border-border/80 rounded-xl p-2.5 mb-3 space-y-2">
        <div className="flex items-center justify-between text-xs font-medium text-muted-foreground">
          <div className="flex items-center gap-1.5">
            <Smartphone size={14} className="text-primary" />
            <span className="font-semibold text-foreground tracking-tight">Mobile Canvas</span>
          </div>

          {/* Theme Selector */}
          <div className="flex items-center bg-muted/60 p-0.5 rounded-lg border border-border/40">
            <button
              type="button"
              onClick={() => setTheme("light")}
              title="Preview in Mobile Light Mode"
              className={`p-1 rounded-md transition-colors ${
                theme === "light" ? "bg-background text-foreground shadow-xs font-semibold" : "text-muted-foreground hover:text-foreground"
              }`}
            >
              <Sun size={13} />
            </button>
            <button
              type="button"
              onClick={() => setTheme("dark")}
              title="Preview in Mobile Dark Mode"
              className={`p-1 rounded-md transition-colors ${
                theme === "dark" ? "bg-background text-foreground shadow-xs font-semibold" : "text-muted-foreground hover:text-foreground"
              }`}
            >
              <Moon size={13} />
            </button>
            <button
              type="button"
              onClick={() => setTheme("midnight")}
              title="Preview in Mobile Midnight NOC Mode"
              className={`p-1 rounded-md transition-colors ${
                theme === "midnight" ? "bg-background text-foreground shadow-xs font-semibold" : "text-muted-foreground hover:text-foreground"
              }`}
            >
              <Sparkles size={13} />
            </button>
          </div>
        </div>

        {/* Context Selector Tabs */}
        <div className="grid grid-cols-3 gap-1 bg-muted/40 p-0.5 rounded-lg border border-border/30 text-[11px]">
          <button
            type="button"
            onClick={() => setContext("feed")}
            className={`flex items-center justify-center gap-1 py-1 rounded-md transition-all ${
              context === "feed" ? "bg-background text-foreground font-semibold shadow-xs" : "text-muted-foreground hover:text-foreground"
            }`}
          >
            <List size={12} />
            <span>Feed Item</span>
          </button>
          <button
            type="button"
            onClick={() => setContext("grid")}
            className={`flex items-center justify-center gap-1 py-1 rounded-md transition-all ${
              context === "grid" ? "bg-background text-foreground font-semibold shadow-xs" : "text-muted-foreground hover:text-foreground"
            }`}
          >
            <LayoutGrid size={12} />
            <span>Quick Pick</span>
          </button>
          <button
            type="button"
            onClick={() => setContext("detail")}
            className={`flex items-center justify-center gap-1 py-1 rounded-md transition-all ${
              context === "detail" ? "bg-background text-foreground font-semibold shadow-xs" : "text-muted-foreground hover:text-foreground"
            }`}
          >
            <CreditCard size={12} />
            <span>Card Detail</span>
          </button>
        </div>

        {/* Accessibility & Color Contrast HUD */}
        <div className="flex items-center justify-between pt-1 border-t border-border/40 text-[11px]">
          <div className="flex items-center gap-1.5">
            <span
              className="w-3 h-3 rounded-full border border-black/20 shadow-xs inline-block"
              style={{ backgroundColor: effectiveColor }}
            />
            <span className="font-mono text-foreground font-medium">{effectiveColor.toUpperCase()}</span>
          </div>
          <div className="flex items-center gap-1.5">
            <span className="text-muted-foreground">Contrast:</span>
            <span
              className={`px-1.5 py-0.5 rounded text-[10px] font-semibold border ${
                isAaa
                  ? "bg-emerald-500/10 text-emerald-700 dark:text-emerald-300 border-emerald-500/30"
                  : isAa
                  ? "bg-teal-500/10 text-teal-700 dark:text-teal-300 border-teal-500/30"
                  : isLargeAa
                  ? "bg-amber-500/10 text-amber-700 dark:text-amber-300 border-amber-500/30"
                  : "bg-rose-500/10 text-rose-700 dark:text-rose-300 border-rose-500/30"
              }`}
            >
              {contrastFormatted} ({isAaa ? "AAA" : isAa ? "AA" : isLargeAa ? "AA Large" : "Low"})
            </span>
          </div>
        </div>

        {/* Quick Swatch Bar */}
        {onColorChange && (
          <div className="flex items-center gap-1 pt-1 overflow-x-auto pb-0.5 scrollbar-none">
            {BRAND_COLOR_PRESETS.map((p) => (
              <button
                key={p.hex}
                type="button"
                onClick={() => onColorChange(p.hex)}
                title={`${p.name} (${p.hex})`}
                className={`w-4 h-4 rounded-full flex-shrink-0 border transition-transform ${
                  effectiveColor.toLowerCase() === p.hex.toLowerCase()
                    ? "scale-125 ring-2 ring-primary ring-offset-1 border-white"
                    : "border-black/20 hover:scale-110"
                }`}
                style={{ backgroundColor: p.hex }}
              />
            ))}
          </div>
        )}
      </div>

      {/* Realistic Smartphone Chassis */}
      <div className="relative w-[300px] h-[540px] bg-slate-900 dark:bg-slate-950 rounded-[44px] p-2.5 shadow-2xl border-[6px] border-slate-800 dark:border-slate-800 ring-1 ring-slate-700/50">
        {/* Physical Button Notches */}
        <div className="absolute -left-[9px] top-20 w-[3px] h-7 bg-slate-700 rounded-l" />
        <div className="absolute -left-[9px] top-32 w-[3px] h-10 bg-slate-700 rounded-l" />
        <div className="absolute -right-[9px] top-24 w-[3px] h-12 bg-slate-700 rounded-r" />

        {/* Screen Bezel & Container */}
        <div className={`relative w-full h-full rounded-[36px] overflow-hidden flex flex-col ${screenBg}`}>
          {/* iOS / Android Status Bar */}
          <div className="h-10 pt-2 px-5 flex items-center justify-between text-[11px] font-semibold tracking-tight z-20">
            <span>09:41</span>

            {/* Dynamic Island Pill */}
            <div className="w-20 h-4 bg-black rounded-full flex items-center justify-between px-2 shadow-inner">
              <div className="w-2 h-2 rounded-full bg-slate-900 border border-slate-800 flex items-center justify-center">
                <div className="w-0.5 h-0.5 rounded-full bg-indigo-500/80" />
              </div>
              <div className="w-1.5 h-1.5 rounded-full bg-emerald-500/90 animate-pulse" />
            </div>

            <div className="flex items-center gap-1.5 text-xs opacity-90">
              <Signal size={11} />
              <Wifi size={11} />
              <Battery size={13} className="text-emerald-500" />
            </div>
          </div>

          {/* App Header Bar */}
          <div className="px-4 py-2 flex items-center justify-between border-b border-border/20">
            <div className="flex items-center gap-1.5">
              <ChevronLeft size={16} className="text-primary" />
              <span className="text-xs font-semibold tracking-tight">
                {context === "feed" ? "Transactions" : context === "grid" ? "Add Transaction" : "Details"}
              </span>
            </div>
            <div className="flex items-center gap-2 text-muted-foreground">
              <Search size={13} />
              <MoreVertical size={13} />
            </div>
          </div>

          {/* Screen Content Viewport */}
          <div className="flex-1 overflow-y-auto px-3.5 py-3 space-y-3 scrollbar-none">
            {/* CONTEXT 1: FEED ITEM VIEW */}
            {context === "feed" && (
              <div className="space-y-3">
                <div className="flex items-center justify-between">
                  <span className="text-[10px] font-bold uppercase tracking-wider text-muted-foreground">
                    Today, 28 Oct
                  </span>
                  <span className="text-[10px] text-muted-foreground">2 records</span>
                </div>

                {/* THE ACTIVE PREVIEW ITEM */}
                <div
                  className={`p-2.5 rounded-xl border transition-all ${cardBg} ring-2 ring-primary/40 shadow-sm`}
                >
                  <div className="flex items-center justify-between gap-2.5">
                    <div className="flex items-center gap-2.5 min-w-0">
                      {renderIconBadge("md")}
                      <div className="min-w-0">
                        <div className="flex items-center gap-1">
                          <p className="text-xs font-semibold truncate leading-tight">{displayName}</p>
                          {mode === "merchant" && (
                            <CheckCircle2 size={11} className="text-emerald-500 flex-shrink-0" />
                          )}
                        </div>
                        <p className={`text-[10px] truncate ${subtextCls}`}>
                          {mode === "category"
                            ? type === "income"
                              ? "Income Category"
                              : "Expense Category"
                            : mode === "merchant"
                            ? description || "Verified Merchant • QRIS"
                            : `${code ? code.toUpperCase() : "BANK"} • Primary Account`}
                        </p>
                      </div>
                    </div>
                    <div className="text-right flex-shrink-0">
                      <span
                        className={`text-xs font-bold ${
                          type === "income" ? "text-emerald-600 dark:text-emerald-400" : "text-rose-600 dark:text-rose-400"
                        }`}
                      >
                        {type === "income" ? "+Rp 3.500.000" : "-Rp 65.000"}
                      </span>
                      <p className={`text-[9px] ${subtextCls}`}>14:20</p>
                    </div>
                  </div>
                </div>

                {/* Neighboring Item 1 (for context) */}
                <div className={`p-2.5 rounded-xl border opacity-75 ${cardBg}`}>
                  <div className="flex items-center justify-between gap-2.5">
                    <div className="flex items-center gap-2.5">
                      <div className="w-10 h-10 rounded-xl bg-amber-500/20 text-amber-600 flex items-center justify-center font-bold text-xs">
                        KK
                      </div>
                      <div>
                        <p className="text-xs font-semibold">Kopi Kenangan</p>
                        <p className={`text-[10px] ${subtextCls}`}>Dining • Pocket Coffee</p>
                      </div>
                    </div>
                    <div className="text-right">
                      <span className="text-xs font-bold text-rose-600 dark:text-rose-400">-Rp 24.000</span>
                      <p className={`text-[9px] ${subtextCls}`}>10:15</p>
                    </div>
                  </div>
                </div>

                {/* Neighboring Item 2 */}
                <div className={`p-2.5 rounded-xl border opacity-75 ${cardBg}`}>
                  <div className="flex items-center justify-between gap-2.5">
                    <div className="flex items-center gap-2.5">
                      <div className="w-10 h-10 rounded-xl bg-blue-500/20 text-blue-600 flex items-center justify-center font-bold text-xs">
                        ID
                      </div>
                      <div>
                        <p className="text-xs font-semibold">Indomaret Point</p>
                        <p className={`text-[10px] ${subtextCls}`}>Groceries • Main Pocket</p>
                      </div>
                    </div>
                    <div className="text-right">
                      <span className="text-xs font-bold text-rose-600 dark:text-rose-400">-Rp 38.500</span>
                      <p className={`text-[9px] ${subtextCls}`}>Yesterday</p>
                    </div>
                  </div>
                </div>
              </div>
            )}

            {/* CONTEXT 2: CATEGORY / MERCHANT QUICK-PICK GRID */}
            {context === "grid" && (
              <div className="space-y-3">
                <div className="p-3 rounded-xl bg-primary/10 border border-primary/20 text-center">
                  <span className={`text-[10px] uppercase font-semibold ${subtextCls}`}>Nominal Amount</span>
                  <p className="text-base font-extrabold tracking-tight mt-0.5 text-foreground">Rp 125.000</p>
                </div>

                <div>
                  <p className="text-[11px] font-bold mb-2">Select {mode === "merchant" ? "Merchant" : "Category"}</p>
                  <div className="grid grid-cols-3 gap-2">
                    {/* THE ACTIVE EDITED ITEM IN GRID */}
                    <div
                      className={`flex flex-col items-center justify-center p-2 rounded-xl border-2 transition-all ${cardBg} shadow-xs`}
                      style={{ borderColor: effectiveColor }}
                    >
                      {renderIconBadge("md")}
                      <span className="text-[10px] font-semibold text-center mt-1.5 truncate max-w-[70px] leading-tight">
                        {displayName}
                      </span>
                      <span
                        className="w-1.5 h-1.5 rounded-full mt-1"
                        style={{ backgroundColor: effectiveColor }}
                      />
                    </div>

                    {/* Standard Neighbor 1 */}
                    <div className={`flex flex-col items-center justify-center p-2 rounded-xl border ${cardBg} opacity-80`}>
                      <div className="w-10 h-10 rounded-xl bg-emerald-500/15 text-emerald-600 flex items-center justify-center font-bold text-xs">
                        FD
                      </div>
                      <span className="text-[10px] font-medium text-center mt-1.5 truncate max-w-[70px]">
                        Dining
                      </span>
                    </div>

                    {/* Standard Neighbor 2 */}
                    <div className={`flex flex-col items-center justify-center p-2 rounded-xl border ${cardBg} opacity-80`}>
                      <div className="w-10 h-10 rounded-xl bg-sky-500/15 text-sky-600 flex items-center justify-center font-bold text-xs">
                        TR
                      </div>
                      <span className="text-[10px] font-medium text-center mt-1.5 truncate max-w-[70px]">
                        Transport
                      </span>
                    </div>

                    {/* Standard Neighbor 3 */}
                    <div className={`flex flex-col items-center justify-center p-2 rounded-xl border ${cardBg} opacity-80`}>
                      <div className="w-10 h-10 rounded-xl bg-purple-500/15 text-purple-600 flex items-center justify-center font-bold text-xs">
                        SH
                      </div>
                      <span className="text-[10px] font-medium text-center mt-1.5 truncate max-w-[70px]">
                        Shopping
                      </span>
                    </div>

                    {/* Standard Neighbor 4 */}
                    <div className={`flex flex-col items-center justify-center p-2 rounded-xl border ${cardBg} opacity-80`}>
                      <div className="w-10 h-10 rounded-xl bg-amber-500/15 text-amber-600 flex items-center justify-center font-bold text-xs">
                        UT
                      </div>
                      <span className="text-[10px] font-medium text-center mt-1.5 truncate max-w-[70px]">
                        Utilities
                      </span>
                    </div>

                    {/* Standard Neighbor 5 */}
                    <div className={`flex flex-col items-center justify-center p-2 rounded-xl border ${cardBg} opacity-80`}>
                      <div className="w-10 h-10 rounded-xl bg-rose-500/15 text-rose-600 flex items-center justify-center font-bold text-xs">
                        HL
                      </div>
                      <span className="text-[10px] font-medium text-center mt-1.5 truncate max-w-[70px]">
                        Health
                      </span>
                    </div>
                  </div>
                </div>
              </div>
            )}

            {/* CONTEXT 3: CARD DETAIL VIEW */}
            {context === "detail" && (
              <div className="space-y-3">
                {mode === "institution" ? (
                  /* Realistic Digital Bank Card */
                  <div
                    className="w-full aspect-[1.58/1] rounded-2xl p-3.5 text-white shadow-lg relative overflow-hidden flex flex-col justify-between transition-transform duration-300"
                    style={{
                      background: `linear-gradient(135deg, ${effectiveColor} 0%, #0F172A 100%)`,
                    }}
                  >
                    <div className="absolute right-0 top-0 w-32 h-32 bg-white/10 rounded-full blur-2xl pointer-events-none" />
                    <div className="flex items-center justify-between z-10">
                      <div className="flex items-center gap-1.5">
                        <Building2 size={16} className="text-white/80" />
                        <span className="text-xs font-bold tracking-wider">{code ? code.toUpperCase() : "PEGGY BANK"}</span>
                      </div>
                      <div className="text-[10px] font-mono tracking-widest uppercase bg-white/20 px-2 py-0.5 rounded-full">
                        {institutionType || "Debit"}
                      </div>
                    </div>

                    <div className="z-10 my-1">
                      <div className="w-7 h-5 rounded-md bg-amber-300/80 border border-amber-200/60 shadow-xs mb-1" />
                      <p className="text-[11px] font-mono tracking-widest text-white/90">•••• •••• •••• 8821</p>
                    </div>

                    <div className="flex items-center justify-between z-10">
                      <div>
                        <p className="text-[9px] uppercase tracking-wider text-white/70">Cardholder</p>
                        <p className="text-[11px] font-semibold tracking-wide truncate max-w-[130px]">{displayName}</p>
                      </div>
                      <div className="text-right">
                        <p className="text-[9px] uppercase tracking-wider text-white/70">Balance</p>
                        <p className="text-[11px] font-bold">Rp 18.450.000</p>
                      </div>
                    </div>
                  </div>
                ) : mode === "category" ? (
                  /* Category Budget Health Card */
                  <div className={`p-3 rounded-2xl border ${cardBg} space-y-3`}>
                    <div className="flex items-center gap-3">
                      {renderIconBadge("lg")}
                      <div className="min-w-0 flex-1">
                        <h4 className="text-xs font-bold truncate">{displayName}</h4>
                        <p className={`text-[10px] ${subtextCls}`}>Monthly Budget Envelope</p>
                      </div>
                    </div>

                    <div className="space-y-1">
                      <div className="flex items-center justify-between text-[10px] font-medium">
                        <span className={subtextCls}>Spent: Rp 1.450.000</span>
                        <span className="font-bold">58%</span>
                      </div>
                      <div className="w-full h-2 rounded-full bg-muted/60 overflow-hidden">
                        <div
                          className="h-full rounded-full transition-all duration-300"
                          style={{
                            width: "58%",
                            backgroundColor: effectiveColor,
                          }}
                        />
                      </div>
                      <div className="flex items-center justify-between text-[9px] text-muted-foreground pt-0.5">
                        <span>Safe to spend: Rp 1.050.000</span>
                        <span>Goal: Rp 2.500.000</span>
                      </div>
                    </div>
                  </div>
                ) : (
                  /* Merchant Sheet Card */
                  <div className={`p-3 rounded-2xl border ${cardBg} space-y-3`}>
                    <div className="flex items-center gap-3">
                      {renderIconBadge("lg")}
                      <div className="min-w-0 flex-1">
                        <div className="flex items-center gap-1">
                          <h4 className="text-xs font-bold truncate">{displayName}</h4>
                          <ShieldCheck size={13} className="text-emerald-500 flex-shrink-0" />
                        </div>
                        <p className={`text-[10px] ${subtextCls}`}>
                          {description || "Verified Lifestyle Merchant"}
                        </p>
                      </div>
                    </div>

                    <div className="grid grid-cols-2 gap-2 text-center">
                      <div className="p-2 rounded-xl bg-muted/40 border border-border/40">
                        <span className={`text-[9px] ${subtextCls}`}>Total Visits</span>
                        <p className="text-xs font-bold mt-0.5">18 times</p>
                      </div>
                      <div className="p-2 rounded-xl bg-muted/40 border border-border/40">
                        <span className={`text-[9px] ${subtextCls}`}>Avg Spend</span>
                        <p className="text-xs font-bold mt-0.5">Rp 48.000</p>
                      </div>
                    </div>
                  </div>
                )}

                {/* Quick Transaction Action Simulation */}
                <div className={`p-2.5 rounded-xl border ${cardBg} flex items-center justify-between text-[11px]`}>
                  <div className="flex items-center gap-2">
                    <div
                      className="w-2 h-2 rounded-full"
                      style={{ backgroundColor: effectiveColor }}
                    />
                    <span className="font-medium">Auto-Categorization</span>
                  </div>
                  <span className="text-[10px] font-semibold text-emerald-600 dark:text-emerald-400">
                    Active (100%)
                  </span>
                </div>
              </div>
            )}
          </div>

          {/* Mobile Bottom Navigation Bar */}
          <div className="h-11 px-4 border-t border-border/20 flex items-center justify-around text-muted-foreground text-[10px] z-10">
            <div className="flex flex-col items-center text-primary font-semibold">
              <div className="w-1.5 h-1.5 rounded-full bg-primary mb-0.5" />
              <span>Feed</span>
            </div>
            <div className="flex flex-col items-center">
              <span>Pockets</span>
            </div>
            <div className="flex flex-col items-center">
              <span>Insights</span>
            </div>
            <div className="flex flex-col items-center">
              <span>More</span>
            </div>
          </div>

          {/* Bottom Home Indicator Bar */}
          <div className="h-4 pb-1 flex items-center justify-center">
            <div className="w-24 h-1 bg-current opacity-30 rounded-full" />
          </div>
        </div>
      </div>
    </div>
  );
}

export default SmartphoneMockupPreview;
