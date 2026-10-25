import { useTranslation } from "react-i18next";
import { useThemeStore, type ThemeMode } from "../stores/themeStore";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "../components/Card";
import { MaintenanceSwitchCard } from "../components/MaintenanceSwitchCard";
import {
  Globe,
  Sun,
  Moon,
  Sparkles,
  Laptop,
  CheckCircle2,
  ShieldCheck,
  Eye,
  Activity,
  Layers,
  Check,
  Server,
  Zap,
} from "lucide-react";
import { cn } from "../lib/utils";

export function Settings() {
  const { t, i18n } = useTranslation();
  const {
    mode,
    resolvedTheme,
    lowLightFilter,
    setMode,
    toggleLowLightFilter,
  } = useThemeStore();

  const currentLang = i18n.language || "en";

  const handleLanguageChange = (lang: string) => {
    i18n.changeLanguage(lang);
    localStorage.setItem("language", lang);
  };

  const themeOptions: {
    key: ThemeMode;
    title: string;
    description: string;
    icon: JSX.Element;
    badge?: string;
  }[] = [
    {
      key: "light",
      title: t("settings.light", "Light"),
      description: "Clean, high-contrast daylight theme",
      icon: <Sun className="h-5 w-5 text-amber-500" />,
    },
    {
      key: "dark",
      title: t("settings.dark", "Sleek Dark"),
      description: "Modern deep navy-slate & luminous teal",
      icon: <Moon className="h-5 w-5 text-sky-400" />,
    },
    {
      key: "midnight",
      title: t("settings.midnight", "Midnight NOC"),
      description: "Pitch black OLED for low-light NOC monitoring",
      icon: <Sparkles className="h-5 w-5 text-emerald-400" />,
      badge: "NOC Low-Light",
    },
    {
      key: "system",
      title: t("settings.systemAuto", "System Auto"),
      description: "Automatically match host device OS preference",
      icon: <Laptop className="h-5 w-5 text-muted-foreground" />,
    },
  ];

  return (
    <div className="space-y-6 max-w-4xl">
      <div>
        <h1 className="text-3xl font-bold tracking-tight">{t("settings.title", "Settings")}</h1>
        <p className="text-muted-foreground mt-2">{t("settings.subtitle", "System configuration and preferences")}</p>
      </div>

      {/* Global Maintenance Mode Switch */}
      <MaintenanceSwitchCard />

      {/* Language Preferences Card */}
      <Card>
        <CardHeader>
          <div className="flex items-center gap-2">
            <Globe className="h-5 w-5 text-primary" />
            <CardTitle>{t("settings.language", "Language")}</CardTitle>
          </div>
          <CardDescription>{t("settings.languageDescription", "Choose your preferred display language for the admin interface")}</CardDescription>
        </CardHeader>
        <CardContent>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            {/* English Option */}
            <button
              type="button"
              onClick={() => handleLanguageChange("en")}
              className={`flex items-center justify-between p-4 rounded-lg border text-left transition-all ${
                currentLang === "en"
                  ? "border-primary bg-primary/10 shadow-sm"
                  : "border-border hover:bg-accent/50"
              }`}
            >
              <div className="flex items-center gap-3">
                <span className="text-2xl" role="img" aria-label="English">🇬🇧</span>
                <div>
                  <div className="font-semibold text-foreground">English</div>
                  <div className="text-xs text-muted-foreground">Default International English</div>
                </div>
              </div>
              {currentLang === "en" && (
                <CheckCircle2 className="h-5 w-5 text-primary" />
              )}
            </button>

            {/* Bahasa Indonesia Option */}
            <button
              type="button"
              onClick={() => handleLanguageChange("id")}
              className={`flex items-center justify-between p-4 rounded-lg border text-left transition-all ${
                currentLang === "id"
                  ? "border-primary bg-primary/10 shadow-sm"
                  : "border-border hover:bg-accent/50"
              }`}
            >
              <div className="flex items-center gap-3">
                <span className="text-2xl" role="img" aria-label="Bahasa Indonesia">🇮🇩</span>
                <div>
                  <div className="font-semibold text-foreground">Bahasa Indonesia</div>
                  <div className="text-xs text-muted-foreground">Bahasa resmi Indonesia</div>
                </div>
              </div>
              {currentLang === "id" && (
                <CheckCircle2 className="h-5 w-5 text-primary" />
              )}
            </button>
          </div>
        </CardContent>
      </Card>

      {/* Appearance & Low-Light Monitoring Calibration Card */}
      <Card>
        <CardHeader>
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-2">
              <Layers className="h-5 w-5 text-primary" />
              <CardTitle>{t("settings.theme", "Theme & Low-Light Mode")}</CardTitle>
            </div>
            {resolvedTheme === "midnight" && (
              <span className="flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-mono bg-emerald-500/20 text-emerald-300 border border-emerald-500/30">
                <span className="h-2 w-2 rounded-full bg-emerald-400 animate-pulse" />
                {t("settings.monitoringOptimized", "Low-Light Monitoring Active")}
              </span>
            )}
          </div>
          <CardDescription>
            {t("settings.themeDescription", "Select your desired interface appearance and low-light monitoring calibration")}
          </CardDescription>
        </CardHeader>
        <CardContent className="space-y-6">
          {/* Theme Grid */}
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            {themeOptions.map((opt) => {
              const isSelected = mode === opt.key;
              return (
                <button
                  key={opt.key}
                  type="button"
                  onClick={() => setMode(opt.key)}
                  className={cn(
                    "relative flex items-center justify-between p-4 rounded-xl border text-left transition-all duration-200 group hover:shadow-md",
                    isSelected
                      ? "border-primary bg-primary/10 shadow-sm ring-1 ring-primary/40"
                      : "border-border hover:bg-accent/40",
                  )}
                >
                  <div className="flex items-start gap-3">
                    <div className="p-2 rounded-lg bg-card border border-border shadow-xs group-hover:scale-105 transition-transform">
                      {opt.icon}
                    </div>
                    <div>
                      <div className="flex items-center gap-2">
                        <span className="font-semibold text-foreground">{opt.title}</span>
                        {opt.badge && (
                          <span className="text-[10px] font-mono px-1.5 py-0.2 rounded-full bg-emerald-500/20 text-emerald-400 border border-emerald-500/30">
                            {opt.badge}
                          </span>
                        )}
                      </div>
                      <p className="text-xs text-muted-foreground mt-0.5">{opt.description}</p>
                    </div>
                  </div>

                  <div className="pl-2">
                    {isSelected ? (
                      <CheckCircle2 className="h-5 w-5 text-primary" />
                    ) : (
                      <div className="h-5 w-5 rounded-full border border-border group-hover:border-primary/50" />
                    )}
                  </div>
                </button>
              );
            })}
          </div>

          {/* Low-Light Glare Filter Toggle */}
          <div className="p-4 rounded-xl border border-border bg-card/60 space-y-3">
            <div className="flex items-center justify-between">
              <div className="flex items-center gap-3">
                <div className={cn("p-2 rounded-lg border", lowLightFilter ? "border-amber-500/40 bg-amber-500/10" : "border-border bg-muted/40")}>
                  <Eye className={cn("h-5 w-5", lowLightFilter ? "text-amber-400" : "text-muted-foreground")} />
                </div>
                <div>
                  <h4 className="text-sm font-semibold text-foreground">
                    {t("settings.lowLightFilter", "Low-Light Glare Filter")}
                  </h4>
                  <p className="text-xs text-muted-foreground">
                    {t("settings.lowLightFilterDesc", "Calibrate contrast and reduce blue light emissions during long night-time telemetry monitoring shifts.")}
                  </p>
                </div>
              </div>

              <button
                type="button"
                onClick={toggleLowLightFilter}
                className={cn(
                  "relative inline-flex h-6 w-11 shrink-0 cursor-pointer rounded-full border-2 border-transparent transition-colors duration-200 ease-in-out focus:outline-none focus:ring-2 focus:ring-ring focus:ring-offset-2",
                  lowLightFilter ? "bg-amber-500" : "bg-muted",
                )}
                role="switch"
                aria-checked={lowLightFilter}
              >
                <span
                  className={cn(
                    "pointer-events-none inline-block h-5 w-5 transform rounded-full bg-white shadow-lg ring-0 transition duration-200 ease-in-out",
                    lowLightFilter ? "translate-x-5" : "translate-x-0",
                  )}
                />
              </button>
            </div>
          </div>

          {/* Live Telemetry / Appearance Preview Box */}
          <div className="rounded-xl border border-border bg-card/40 p-4 space-y-3">
            <div className="flex items-center justify-between border-b border-border pb-2.5">
              <div className="flex items-center gap-2">
                <Activity className="h-4 w-4 text-primary" />
                <span className="text-xs font-semibold text-foreground">
                  {t("settings.livePreview", "Live Console Appearance Preview")}
                </span>
              </div>
              <span className="text-[10px] font-mono text-muted-foreground uppercase">
                Active Theme: {resolvedTheme}
              </span>
            </div>

            {/* Simulated Live NOC Telemetry Strip */}
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
              <div className="p-3 rounded-lg border border-border bg-card flex flex-col justify-between">
                <span className="text-[11px] text-muted-foreground flex items-center gap-1.5">
                  <Server size={12} className="text-sky-400" /> API Gateway
                </span>
                <div className="flex items-baseline justify-between mt-1">
                  <span className="text-base font-bold font-mono text-foreground">14ms</span>
                  <span className="text-[10px] font-mono px-1.5 py-0.5 rounded bg-emerald-500/10 text-emerald-500 border border-emerald-500/20">
                    Optimal
                  </span>
                </div>
              </div>

              <div className="p-3 rounded-lg border border-border bg-card flex flex-col justify-between">
                <span className="text-[11px] text-muted-foreground flex items-center gap-1.5">
                  <Zap size={12} className="text-amber-400" /> WebSocket Feed
                </span>
                <div className="flex items-baseline justify-between mt-1">
                  <span className="text-base font-bold font-mono text-foreground">1,420</span>
                  <span className="text-[10px] font-mono px-1.5 py-0.5 rounded bg-sky-500/10 text-sky-500 border border-sky-500/20">
                    Live
                  </span>
                </div>
              </div>

              <div className="p-3 rounded-lg border border-border bg-card flex flex-col justify-between">
                <span className="text-[11px] text-muted-foreground flex items-center gap-1.5">
                  <ShieldCheck size={12} className="text-emerald-400" /> NOC Display Lux
                </span>
                <div className="flex items-baseline justify-between mt-1">
                  <span className="text-base font-bold font-mono text-foreground">
                    {resolvedTheme === "midnight" ? "5-10 Lux" : resolvedTheme === "dark" ? "20-50 Lux" : "300+ Lux"}
                  </span>
                  <span className="text-[10px] font-mono px-1.5 py-0.5 rounded bg-primary/10 text-primary border border-primary/20">
                    Calibrated
                  </span>
                </div>
              </div>
            </div>
          </div>
        </CardContent>
      </Card>

      {/* System Status & Dual Language Info */}
      <Card>
        <CardHeader>
          <div className="flex items-center gap-2">
            <ShieldCheck className="h-5 w-5 text-green-500" />
            <CardTitle>{t("settings.systemInfo", "System Information")}</CardTitle>
          </div>
        </CardHeader>
        <CardContent className="space-y-3">
          <div className="flex items-center justify-between text-sm py-2 border-b border-border">
            <span className="text-muted-foreground">{t("settings.activeLanguage", "Active Language")}</span>
            <span className="font-mono font-medium px-2 py-0.5 rounded bg-muted">
              {currentLang.toUpperCase()} ({currentLang === "en" ? "English" : "Bahasa Indonesia"})
            </span>
          </div>
          <div className="flex items-center justify-between text-sm py-2 border-b border-border">
            <span className="text-muted-foreground">{t("settings.version", "Version")}</span>
            <span className="font-mono text-muted-foreground">v1.2.0 (Admin Dark Mode & NOC Low-Light)</span>
          </div>
          <p className="text-xs text-green-600 dark:text-green-400 flex items-center gap-1.5 pt-1">
            <CheckCircle2 size={14} />
            {t("settings.dualLanguageReady", "Dual Language Support: English & Bahasa Indonesia active")}
          </p>
        </CardContent>
      </Card>
    </div>
  );
}

export default Settings;
