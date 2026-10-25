import { useState, useRef, useEffect } from "react";
import { Sun, Moon, Sparkles, Laptop, ShieldCheck, Check, ChevronDown, Eye } from "lucide-react";
import { useTranslation } from "react-i18next";
import { useThemeStore, type ThemeMode } from "../stores/themeStore";
import { cn } from "../lib/utils";

interface ThemeToggleProps {
  variant?: "header" | "compact" | "segmented" | "sidebar";
  className?: string;
  showLowLightBadge?: boolean;
}

export function ThemeToggle({
  variant = "header",
  className,
  showLowLightBadge = true,
}: ThemeToggleProps) {
  const { t } = useTranslation();
  const {
    mode,
    resolvedTheme,
    lowLightFilter,
    setMode,
    toggle,
    toggleLowLightFilter,
  } = useThemeStore();

  const [isOpen, setIsOpen] = useState(false);
  const dropdownRef = useRef<HTMLDivElement>(null);

  // Close dropdown on click outside
  useEffect(() => {
    const handleClickOutside = (e: MouseEvent) => {
      if (dropdownRef.current && !dropdownRef.current.contains(e.target as Node)) {
        setIsOpen(false);
      }
    };
    if (isOpen) {
      document.addEventListener("mousedown", handleClickOutside);
    }
    return () => {
      document.removeEventListener("mousedown", handleClickOutside);
    };
  }, [isOpen]);

  const getThemeIcon = (targetMode: ThemeMode | "resolved") => {
    const effective = targetMode === "resolved" ? resolvedTheme : targetMode;
    switch (effective) {
      case "light":
        return <Sun className="h-4 w-4 text-amber-500 animate-spin-slow" />;
      case "dark":
        return <Moon className="h-4 w-4 text-sky-400" />;
      case "midnight":
        return <Sparkles className="h-4 w-4 text-emerald-400" />;
      case "system":
        return <Laptop className="h-4 w-4 text-muted-foreground" />;
      default:
        return <Moon className="h-4 w-4 text-sky-400" />;
    }
  };

  const getThemeLabel = (targetMode: ThemeMode) => {
    switch (targetMode) {
      case "light":
        return t("settings.light", "Light");
      case "dark":
        return t("settings.dark", "Sleek Dark");
      case "midnight":
        return t("settings.midnight", "Midnight NOC");
      case "system":
        return t("settings.systemAuto", "System Auto");
    }
  };

  // 1. Compact 1-tap cycle button
  if (variant === "compact") {
    return (
      <button
        type="button"
        onClick={toggle}
        className={cn(
          "relative p-2 rounded-lg border border-border bg-card/60 hover:bg-accent text-foreground transition-all duration-200 shadow-sm hover:scale-105 active:scale-95 focus:outline-none focus:ring-2 focus:ring-ring",
          className,
        )}
        title={t("settings.toggleTooltip", `Theme: ${getThemeLabel(mode)} (${resolvedTheme})`)}
        aria-label="Toggle theme"
      >
        <div className="transition-transform duration-300 transform">
          {getThemeIcon("resolved")}
        </div>
        {resolvedTheme === "midnight" && (
          <span className="absolute -top-1 -right-1 flex h-2 w-2">
            <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-emerald-400 opacity-75" />
            <span className="relative inline-flex rounded-full h-2 w-2 bg-emerald-500" />
          </span>
        )}
      </button>
    );
  }

  // 2. Segmented Pill Variant (Perfect for Settings or toolbars)
  if (variant === "segmented") {
    const modes: { key: ThemeMode; labelKey: string; icon: JSX.Element }[] = [
      { key: "light", labelKey: "settings.light", icon: <Sun className="h-3.5 w-3.5" /> },
      { key: "dark", labelKey: "settings.dark", icon: <Moon className="h-3.5 w-3.5" /> },
      { key: "midnight", labelKey: "settings.midnight", icon: <Sparkles className="h-3.5 w-3.5" /> },
      { key: "system", labelKey: "settings.systemAuto", icon: <Laptop className="h-3.5 w-3.5" /> },
    ];

    return (
      <div
        className={cn(
          "inline-flex p-1 rounded-xl bg-muted/60 border border-border shadow-inner gap-1",
          className,
        )}
      >
        {modes.map((item) => {
          const isActive = mode === item.key;
          return (
            <button
              key={item.key}
              type="button"
              onClick={() => setMode(item.key)}
              className={cn(
                "flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium transition-all duration-200",
                isActive
                  ? "bg-card text-foreground shadow-sm border border-border/80 scale-[1.02]"
                  : "text-muted-foreground hover:text-foreground hover:bg-card/40",
              )}
            >
              {item.icon}
              <span>{t(item.labelKey, getThemeLabel(item.key))}</span>
            </button>
          );
        })}
      </div>
    );
  }

  // 3. Sidebar Variant
  if (variant === "sidebar") {
    return (
      <div className={cn("space-y-2", className)}>
        <button
          type="button"
          onClick={toggle}
          className="flex items-center justify-between w-full px-3 py-2 rounded-lg text-sm text-foreground hover:bg-accent/80 transition-all border border-transparent hover:border-border"
        >
          <div className="flex items-center gap-2.5">
            <div className="p-1.5 rounded-md bg-muted/50 border border-border">
              {getThemeIcon("resolved")}
            </div>
            <div className="text-left">
              <div className="font-medium text-xs leading-none">
                {getThemeLabel(mode)}
              </div>
              <div className="text-[10px] text-muted-foreground mt-0.5">
                {resolvedTheme === "midnight"
                  ? t("topbar.lowLightActive", "Low-Light Monitoring")
                  : resolvedTheme === "dark"
                  ? "Dark Mode"
                  : "Light Mode"}
              </div>
            </div>
          </div>
          <div className="flex items-center gap-1.5">
            {resolvedTheme === "midnight" && (
              <span className="px-1.5 py-0.5 rounded text-[10px] font-mono bg-emerald-500/20 text-emerald-400 border border-emerald-500/30">
                NOC
              </span>
            )}
            <span className="text-[11px] text-muted-foreground uppercase font-mono">
              {mode === "system" ? "AUTO" : resolvedTheme.slice(0, 3)}
            </span>
          </div>
        </button>
      </div>
    );
  }

  // 4. Header Variant: Sleek Interactive Dropdown & Quick Control
  return (
    <div className={cn("relative", className)} ref={dropdownRef}>
      <button
        type="button"
        onClick={() => setIsOpen((prev) => !prev)}
        className={cn(
          "flex items-center gap-2 px-3 py-1.5 rounded-lg border text-xs font-medium transition-all duration-200 shadow-sm",
          resolvedTheme === "midnight"
            ? "border-emerald-500/30 bg-emerald-950/20 text-emerald-300 hover:bg-emerald-950/40"
            : resolvedTheme === "dark"
            ? "border-sky-500/20 bg-sky-950/10 text-sky-200 hover:bg-sky-950/20"
            : "border-border bg-card text-foreground hover:bg-accent",
        )}
        aria-haspopup="true"
        aria-expanded={isOpen}
      >
        <div className="flex items-center gap-1.5">
          {getThemeIcon("resolved")}
          <span className="hidden sm:inline font-semibold">{getThemeLabel(mode)}</span>
        </div>

        {showLowLightBadge && resolvedTheme === "midnight" && (
          <span className="hidden md:inline-flex items-center gap-1 px-1.5 py-0.2 rounded-full text-[10px] bg-emerald-500/20 text-emerald-400 border border-emerald-500/30">
            <span className="h-1.5 w-1.5 rounded-full bg-emerald-400 animate-pulse" />
            NOC
          </span>
        )}

        <ChevronDown
          size={12}
          className={cn("text-muted-foreground transition-transform duration-200", isOpen && "rotate-180")}
        />
      </button>

      {/* Sleek Floating Dropdown Menu */}
      {isOpen && (
        <div className="absolute right-0 mt-2 w-64 rounded-xl border border-border bg-card/95 backdrop-blur-md p-2 shadow-2xl z-50 animate-in fade-in zoom-in-95 duration-150">
          <div className="px-2 py-1.5 border-b border-border mb-1.5">
            <p className="text-[11px] font-semibold text-muted-foreground uppercase tracking-wider">
              {t("settings.theme", "Theme & Low-Light")}
            </p>
            <p className="text-[10px] text-muted-foreground/80">
              {t("settings.themeSubtitle", "Administrative Console Appearance")}
            </p>
          </div>

          <div className="space-y-1">
            {/* Light Mode */}
            <button
              type="button"
              onClick={() => {
                setMode("light");
                setIsOpen(false);
              }}
              className={cn(
                "w-full flex items-center justify-between px-2.5 py-2 rounded-lg text-xs text-left transition-colors",
                mode === "light"
                  ? "bg-primary/10 text-primary font-semibold"
                  : "text-foreground hover:bg-accent/60",
              )}
            >
              <div className="flex items-center gap-2.5">
                <Sun className="h-4 w-4 text-amber-500" />
                <div>
                  <div className="leading-tight">{t("settings.light", "Light")}</div>
                  <div className="text-[10px] text-muted-foreground">Daylight high contrast</div>
                </div>
              </div>
              {mode === "light" && <Check className="h-4 w-4 text-primary" />}
            </button>

            {/* Sleek Dark Mode */}
            <button
              type="button"
              onClick={() => {
                setMode("dark");
                setIsOpen(false);
              }}
              className={cn(
                "w-full flex items-center justify-between px-2.5 py-2 rounded-lg text-xs text-left transition-colors",
                mode === "dark"
                  ? "bg-primary/10 text-primary font-semibold"
                  : "text-foreground hover:bg-accent/60",
              )}
            >
              <div className="flex items-center gap-2.5">
                <Moon className="h-4 w-4 text-sky-400" />
                <div>
                  <div className="leading-tight">{t("settings.dark", "Sleek Dark")}</div>
                  <div className="text-[10px] text-muted-foreground">Modern deep slate & teal</div>
                </div>
              </div>
              {mode === "dark" && <Check className="h-4 w-4 text-primary" />}
            </button>

            {/* Midnight NOC Mode */}
            <button
              type="button"
              onClick={() => {
                setMode("midnight");
                setIsOpen(false);
              }}
              className={cn(
                "w-full flex items-center justify-between px-2.5 py-2 rounded-lg text-xs text-left transition-colors",
                mode === "midnight"
                  ? "bg-emerald-950/30 text-emerald-400 font-semibold border border-emerald-500/20"
                  : "text-foreground hover:bg-accent/60",
              )}
            >
              <div className="flex items-center gap-2.5">
                <Sparkles className="h-4 w-4 text-emerald-400" />
                <div>
                  <div className="leading-tight flex items-center gap-1.5">
                    {t("settings.midnight", "Midnight NOC")}
                    <span className="text-[9px] font-mono px-1 rounded bg-emerald-500/20 text-emerald-300">
                      OLED
                    </span>
                  </div>
                  <div className="text-[10px] text-muted-foreground">Low-light monitoring mode</div>
                </div>
              </div>
              {mode === "midnight" && <Check className="h-4 w-4 text-emerald-400" />}
            </button>

            {/* System Auto Mode */}
            <button
              type="button"
              onClick={() => {
                setMode("system");
                setIsOpen(false);
              }}
              className={cn(
                "w-full flex items-center justify-between px-2.5 py-2 rounded-lg text-xs text-left transition-colors",
                mode === "system"
                  ? "bg-primary/10 text-primary font-semibold"
                  : "text-foreground hover:bg-accent/60",
              )}
            >
              <div className="flex items-center gap-2.5">
                <Laptop className="h-4 w-4 text-muted-foreground" />
                <div>
                  <div className="leading-tight">{t("settings.systemAuto", "System Auto")}</div>
                  <div className="text-[10px] text-muted-foreground">Matches OS preference</div>
                </div>
              </div>
              {mode === "system" && <Check className="h-4 w-4 text-primary" />}
            </button>
          </div>

          {/* Low-Light Glare Filter Toggle */}
          <div className="mt-2 pt-2 border-t border-border">
            <button
              type="button"
              onClick={toggleLowLightFilter}
              className="w-full flex items-center justify-between px-2 py-1.5 rounded-lg text-xs text-left hover:bg-accent/50 transition-colors"
            >
              <div className="flex items-center gap-2">
                <Eye className={cn("h-3.5 w-3.5", lowLightFilter ? "text-amber-400" : "text-muted-foreground")} />
                <div>
                  <div className="text-[11px] font-medium leading-none">
                    {t("settings.lowLightFilter", "Low-Light Glare Filter")}
                  </div>
                  <div className="text-[9px] text-muted-foreground mt-0.5">
                    Softens blue eye strain
                  </div>
                </div>
              </div>
              <div
                className={cn(
                  "w-8 h-4 rounded-full transition-colors relative p-0.5",
                  lowLightFilter ? "bg-amber-500" : "bg-muted",
                )}
              >
                <div
                  className={cn(
                    "w-3 h-3 rounded-full bg-white transition-transform duration-200",
                    lowLightFilter ? "translate-x-4" : "translate-x-0",
                  )}
                />
              </div>
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
