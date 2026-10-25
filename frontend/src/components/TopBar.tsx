import { Globe, LogOut, ShieldCheck, Activity } from "lucide-react";
import { useTranslation } from "react-i18next";
import type { Admin } from "../stores/authStore";
import { ThemeToggle } from "./ThemeToggle";
import { useThemeStore } from "../stores/themeStore";
import { cn } from "../lib/utils";

interface TopBarProps {
  admin: Admin | null;
  onSignOut: () => void;
  route: string;
}

function getBreadcrumb(route: string, t: (key: string, fallback?: string) => string): { group: string; page: string } {
  const clean = route.replace(/^#\/?/, "");

  if (!clean || clean === "/") {
    return { group: "Overview", page: "Dashboard" };
  }

  if (clean.startsWith("masterdata/") || clean === "categories" || clean === "institutions" || clean === "currencies") {
    const pageName = clean.replace("masterdata/", "").replace("-", " ");
    return {
      group: t("sidebar.groups.configuration", "Configuration"),
      page: pageName.charAt(0).toUpperCase() + pageName.slice(1),
    };
  }

  if (clean.startsWith("enums/")) {
    const pageName = clean.replace("enums/", "").replace("-", " ");
    return {
      group: "Enums",
      page: pageName.charAt(0).toUpperCase() + pageName.slice(1),
    };
  }

  if (clean.includes("historical-balances")) {
    return {
      group: t("sidebar.groups.systemTools", "System Tools"),
      page: "Historical Balance Monitor",
    };
  }

  if (clean.includes("redis-cache")) {
    return {
      group: t("sidebar.groups.systemTools", "System Tools"),
      page: "Redis Cache Inspector",
    };
  }

  if (clean.includes("websocket-telemetry")) {
    return {
      group: t("sidebar.groups.systemTools", "System Tools"),
      page: "WebSocket Telemetry",
    };
  }

  if (clean.includes("scheduled-jobs")) {
    return {
      group: t("sidebar.groups.systemTools", "System Tools"),
      page: "Scheduled Jobs Console",
    };
  }

  if (clean === "settings") {
    return { group: "System", page: t("settings.title", "Settings") };
  }

  if (clean === "users") {
    return { group: "Directory", page: t("menu.users", "Users") };
  }

  if (clean === "logs") {
    return { group: "Observability", page: "Audit & System Logs" };
  }

  const formatted = clean.replace(/-/g, " ");
  return {
    group: "Console",
    page: formatted.charAt(0).toUpperCase() + formatted.slice(1),
  };
}

export function TopBar({ admin, onSignOut, route }: TopBarProps) {
  const { t, i18n } = useTranslation();
  const { resolvedTheme, lowLightFilter } = useThemeStore();
  const breadcrumb = getBreadcrumb(route, t);

  const toggleLanguage = () => {
    const next = i18n.language === "en" ? "id" : "en";
    i18n.changeLanguage(next);
    localStorage.setItem("language", next);
  };

  return (
    <header className="sticky top-0 z-40 w-full border-b border-border bg-card/80 backdrop-blur-md transition-colors duration-200">
      <div className="flex h-14 items-center justify-between px-4 sm:px-6">
        {/* Left: Breadcrumbs & NOC Low-Light Status */}
        <div className="flex items-center gap-3 pl-10 lg:pl-0">
          <nav className="flex items-center gap-1.5 text-xs text-muted-foreground font-medium">
            <span className="hover:text-foreground transition-colors">{breadcrumb.group}</span>
            <span className="text-muted-foreground/40">/</span>
            <span className="text-foreground font-semibold truncate max-w-[160px] sm:max-w-none">
              {breadcrumb.page}
            </span>
          </nav>

          {/* NOC Telemetry & Low-Light Mode Status Pill */}
          <div
            className={cn(
              "hidden sm:flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-[10px] font-mono border transition-all duration-300",
              resolvedTheme === "midnight"
                ? "border-emerald-500/40 bg-emerald-950/40 text-emerald-300 shadow-[0_0_12px_rgba(16,185,129,0.15)]"
                : resolvedTheme === "dark"
                ? "border-sky-500/20 bg-sky-950/20 text-sky-300"
                : "border-emerald-500/20 bg-emerald-50 text-emerald-700",
            )}
            title="Real-time administrative telemetry & display calibration"
          >
            <span className="relative flex h-2 w-2">
              <span
                className={cn(
                  "animate-ping absolute inline-flex h-full w-full rounded-full opacity-75",
                  resolvedTheme === "midnight" ? "bg-emerald-400" : "bg-emerald-500",
                )}
              />
              <span
                className={cn(
                  "relative inline-flex rounded-full h-2 w-2",
                  resolvedTheme === "midnight" ? "bg-emerald-400" : "bg-emerald-500",
                )}
              />
            </span>
            <span className="font-semibold uppercase tracking-wider">
              {resolvedTheme === "midnight"
                ? "NOC Low-Light Mode"
                : lowLightFilter
                ? "Eye Care Active"
                : "Live Monitored"}
            </span>
          </div>
        </div>

        {/* Right: Actions, Theme Toggle, Language, Profile */}
        <div className="flex items-center gap-2 sm:gap-3">
          {/* Theme Toggle Component */}
          <ThemeToggle variant="header" />

          {/* Language Switcher Pill */}
          <button
            type="button"
            onClick={toggleLanguage}
            className="flex items-center gap-1.5 px-2.5 py-1.5 rounded-lg border border-border bg-card/60 hover:bg-accent text-xs font-mono text-foreground transition-all shadow-sm"
            title="Toggle language (EN / ID)"
          >
            <Globe size={13} className="text-muted-foreground" />
            <span className="font-semibold uppercase">{i18n.language === "en" ? "EN" : "ID"}</span>
          </button>

          {/* Admin Info & Sign Out */}
          {admin && (
            <div className="hidden md:flex items-center gap-2 pl-2 border-l border-border">
              <div className="flex flex-col text-right">
                <span className="text-xs font-semibold leading-tight text-foreground truncate max-w-[120px]">
                  {admin.username}
                </span>
                <span className="text-[10px] font-mono text-muted-foreground uppercase leading-none">
                  ADMIN
                </span>
              </div>
              <button
                type="button"
                onClick={onSignOut}
                className="p-1.5 rounded-lg text-muted-foreground hover:text-destructive hover:bg-destructive/10 transition-colors"
                title={t("sidebar.signOut", "Sign out")}
              >
                <LogOut size={14} />
              </button>
            </div>
          )}
        </div>
      </div>
    </header>
  );
}
