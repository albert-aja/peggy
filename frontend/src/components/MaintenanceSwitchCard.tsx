import { useState, useEffect } from "react";
import {
  AlertTriangle,
  Power,
  Clock,
  Smartphone,
  CheckCircle2,
  RefreshCw,
  Sparkles,
  Info,
  ShieldAlert,
  Send,
  Eye,
  Settings2,
} from "lucide-react";
import {
  useMaintenanceStore,
  PRESET_BANNER_TEMPLATES,
  type MaintenanceState,
} from "../stores/maintenanceStore";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "./Card";
import { useToast } from "./Toast";

export function MaintenanceSwitchCard() {
  const { state, loading, toggling, fetchStatus, toggle, updateConfig } = useMaintenanceStore();
  const { showToast } = useToast();

  const [title, setTitle] = useState(state.title);
  const [bannerMessage, setBannerMessage] = useState(state.bannerMessage);
  const [durationMinutes, setDurationMinutes] = useState<number | null>(60);
  const [previewMode, setPreviewMode] = useState<"banner" | "dialog">("banner");
  const [hasChanges, setHasChanges] = useState(false);

  useEffect(() => {
    fetchStatus();
  }, [fetchStatus]);

  useEffect(() => {
    setTitle(state.title);
    setBannerMessage(state.bannerMessage);
    if (state.estimatedEndTime) {
      const diff = Math.max(0, Math.round((state.estimatedEndTime - Date.now()) / 60000));
      setDurationMinutes(diff);
    }
  }, [state]);

  const handleToggle = async () => {
    const nextEnabled = !state.enabled;
    const endTime =
      nextEnabled && durationMinutes ? Date.now() + durationMinutes * 60 * 1000 : null;

    try {
      await toggle(nextEnabled, bannerMessage, title, endTime);
      showToast(
        nextEnabled
          ? "🚨 Mobile Gateway is now in MAINTENANCE MODE. Mobile traffic blocked (HTTP 503)."
          : "✅ Maintenance mode DEACTIVATED. Mobile gateway operational.",
        nextEnabled ? "warning" : "success"
      );
    } catch {
      showToast("Failed to switch maintenance mode", "error");
    }
  };

  const handleApplyPreset = (preset: (typeof PRESET_BANNER_TEMPLATES)[0]) => {
    setTitle(preset.title);
    setBannerMessage(preset.bannerMessage);
    setDurationMinutes(preset.estimatedMinutes);
    setHasChanges(true);
    showToast(`Applied preset: ${preset.label}`, "info");
  };

  const handleSaveConfig = async () => {
    const endTime = durationMinutes ? Date.now() + durationMinutes * 60 * 1000 : null;
    try {
      await updateConfig({
        title,
        bannerMessage,
        estimatedEndTime: endTime,
      });
      setHasChanges(false);
      showToast("Updated custom banner configuration", "success");
    } catch {
      showToast("Failed to update maintenance configuration", "error");
    }
  };

  const formatEstimatedTime = () => {
    if (!durationMinutes) return "Indefinite / Until manually toggled off";
    const target = new Date(Date.now() + durationMinutes * 60 * 1000);
    return `${target.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" })} (~${durationMinutes} mins)`;
  };

  return (
    <Card className="border-2 shadow-sm overflow-hidden transition-all duration-300">
      {/* Header Accent Bar */}
      <div
        className={`h-2 transition-all duration-500 ${
          state.enabled
            ? "bg-gradient-to-r from-red-500 via-amber-500 to-red-600 animate-pulse"
            : "bg-emerald-500"
        }`}
      />

      <CardHeader className="pb-4">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div className="space-y-1">
            <div className="flex items-center gap-2.5">
              <div
                className={`p-2 rounded-lg ${
                  state.enabled
                    ? "bg-red-500/10 text-red-600 dark:text-red-400 border border-red-500/30"
                    : "bg-emerald-500/10 text-emerald-600 dark:text-emerald-400 border border-emerald-500/30"
                }`}
              >
                <Power className="h-5 w-5" />
              </div>
              <div>
                <CardTitle className="text-xl font-bold flex items-center gap-2">
                  Global Maintenance Mode Switch
                  <span
                    className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-semibold uppercase tracking-wider ${
                      state.enabled
                        ? "bg-red-100 text-red-800 dark:bg-red-950 dark:text-red-300 border border-red-300 dark:border-red-800"
                        : "bg-emerald-100 text-emerald-800 dark:bg-emerald-950 dark:text-emerald-300 border border-emerald-300 dark:border-emerald-800"
                    }`}
                  >
                    {state.enabled ? (
                      <>
                        <span className="w-2 h-2 rounded-full bg-red-500 mr-1.5 animate-ping" />
                        Active (503 Locked)
                      </>
                    ) : (
                      <>
                        <span className="w-2 h-2 rounded-full bg-emerald-500 mr-1.5" />
                        Normal Operation
                      </>
                    )}
                  </span>
                </CardTitle>
                <CardDescription className="text-xs sm:text-sm mt-0.5">
                  1-tap instant switch to place the mobile gateway in scheduled maintenance mode with custom banner messages.
                </CardDescription>
              </div>
            </div>
          </div>

          {/* 1-Tap Toggle Button */}
          <button
            type="button"
            disabled={toggling || loading}
            onClick={handleToggle}
            className={`relative inline-flex items-center gap-3 px-5 py-2.5 rounded-xl font-bold text-sm shadow-md transition-all duration-300 active:scale-95 ${
              state.enabled
                ? "bg-red-600 hover:bg-red-700 text-white shadow-red-500/20 ring-4 ring-red-500/20"
                : "bg-emerald-600 hover:bg-emerald-700 text-white shadow-emerald-500/20 ring-4 ring-emerald-500/20"
            }`}
          >
            {toggling ? (
              <RefreshCw className="h-4 w-4 animate-spin" />
            ) : (
              <Power className={`h-4 w-4 ${state.enabled ? "rotate-180" : ""}`} />
            )}
            <span>{state.enabled ? "Deactivate Maintenance" : "Activate Maintenance (1-Tap)"}</span>
          </button>
        </div>
      </CardHeader>

      <CardContent className="space-y-6 pt-2">
        {/* Warning notification banner when enabled */}
        {state.enabled && (
          <div className="p-4 rounded-xl bg-red-50 dark:bg-red-950/40 border border-red-200 dark:border-red-800/60 flex items-start gap-3 text-red-900 dark:text-red-200">
            <ShieldAlert className="h-5 w-5 text-red-600 dark:text-red-400 shrink-0 mt-0.5" />
            <div className="text-xs sm:text-sm space-y-1">
              <div className="font-semibold text-red-700 dark:text-red-300">
                Gateway Enforcement Live
              </div>
              <p className="text-muted-foreground dark:text-red-300/80">
                Consumer mobile traffic receives <code className="px-1 py-0.5 rounded bg-red-100 dark:bg-red-900 font-mono text-xs">HTTP 503 Service Unavailable</code> with custom banner payload. Administrative routes remain accessible for console monitoring.
              </p>
            </div>
          </div>
        )}

        {/* Preset Templates */}
        <div className="space-y-2">
          <label className="text-xs font-semibold text-muted-foreground uppercase tracking-wider flex items-center gap-1.5">
            <Sparkles className="h-3.5 w-3.5 text-amber-500" />
            Quick Preset Banner Templates
          </label>
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-2.5">
            {PRESET_BANNER_TEMPLATES.map((preset) => (
              <button
                key={preset.id}
                type="button"
                onClick={() => handleApplyPreset(preset)}
                className="flex flex-col text-left p-3 rounded-lg border border-border bg-card hover:bg-accent/50 hover:border-primary/40 transition-all text-xs group"
              >
                <span className="font-semibold text-foreground group-hover:text-primary transition-colors">
                  {preset.label}
                </span>
                <span className="text-[11px] text-muted-foreground line-clamp-1 mt-1">
                  {preset.bannerMessage}
                </span>
                <span className="text-[10px] text-primary/80 font-medium mt-2 flex items-center gap-1">
                  <Clock className="h-3 w-3" /> ~{preset.estimatedMinutes}m duration
                </span>
              </button>
            ))}
          </div>
        </div>

        {/* Configuration & Mobile Mockup Grid */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
          {/* Left Form: Message & Duration Configuration */}
          <div className="lg:col-span-7 space-y-4">
            <div className="space-y-1.5">
              <label className="text-xs font-semibold text-foreground flex items-center justify-between">
                <span>User-Facing Banner Headline</span>
                <span className="text-[11px] text-muted-foreground font-normal">
                  {title.length}/60 chars
                </span>
              </label>
              <input
                type="text"
                value={title}
                maxLength={60}
                onChange={(e) => {
                  setTitle(e.target.value);
                  setHasChanges(true);
                }}
                placeholder="e.g. Scheduled System Maintenance"
                className="w-full px-3.5 py-2 text-sm rounded-lg border border-input bg-background focus:ring-2 focus:ring-primary focus:outline-none transition-all"
              />
            </div>

            <div className="space-y-1.5">
              <label className="text-xs font-semibold text-foreground flex items-center justify-between">
                <span>Custom Banner Message (Seen by mobile users)</span>
                <span className="text-[11px] text-muted-foreground font-normal">
                  {bannerMessage.length}/250 chars
                </span>
              </label>
              <textarea
                rows={3}
                value={bannerMessage}
                maxLength={250}
                onChange={(e) => {
                  setBannerMessage(e.target.value);
                  setHasChanges(true);
                }}
                placeholder="Write informative user-facing message explaining the maintenance window..."
                className="w-full px-3.5 py-2 text-sm rounded-lg border border-input bg-background focus:ring-2 focus:ring-primary focus:outline-none transition-all resize-none"
              />
            </div>

            {/* Duration Selector */}
            <div className="space-y-2">
              <label className="text-xs font-semibold text-foreground flex items-center justify-between">
                <span className="flex items-center gap-1.5">
                  <Clock className="h-3.5 w-3.5 text-primary" />
                  Estimated Maintenance Window
                </span>
                <span className="text-xs text-primary font-medium">{formatEstimatedTime()}</span>
              </label>

              <div className="flex flex-wrap gap-2">
                {[15, 30, 60, 120, 240].map((mins) => (
                  <button
                    key={mins}
                    type="button"
                    onClick={() => {
                      setDurationMinutes(mins);
                      setHasChanges(true);
                    }}
                    className={`px-3 py-1.5 rounded-lg text-xs font-medium border transition-all ${
                      durationMinutes === mins
                        ? "bg-primary text-primary-foreground border-primary shadow-sm"
                        : "bg-background border-border text-foreground hover:bg-accent"
                    }`}
                  >
                    +{mins >= 60 ? `${mins / 60}h` : `${mins}m`}
                  </button>
                ))}
                <button
                  type="button"
                  onClick={() => {
                    setDurationMinutes(null);
                    setHasChanges(true);
                  }}
                  className={`px-3 py-1.5 rounded-lg text-xs font-medium border transition-all ${
                    durationMinutes === null
                      ? "bg-primary text-primary-foreground border-primary shadow-sm"
                      : "bg-background border-border text-foreground hover:bg-accent"
                  }`}
                >
                  Indefinite
                </button>
              </div>
            </div>

            {/* Apply Banner Changes Action Button */}
            <div className="pt-2 flex items-center justify-between border-t border-border">
              <div className="text-[11px] text-muted-foreground">
                Last modified: {new Date(state.updatedAt).toLocaleTimeString()} ({state.updatedBy})
              </div>
              <button
                type="button"
                disabled={loading || !hasChanges}
                onClick={handleSaveConfig}
                className="inline-flex items-center gap-2 px-4 py-2 rounded-lg bg-secondary hover:bg-secondary/90 text-secondary-foreground text-xs font-semibold transition-all disabled:opacity-50"
              >
                <Send className="h-3.5 w-3.5" />
                Apply Banner Changes
              </button>
            </div>
          </div>

          {/* Right: Live Interactive Mobile Screen Mockup */}
          <div className="lg:col-span-5 space-y-2">
            <div className="flex items-center justify-between">
              <label className="text-xs font-semibold text-muted-foreground uppercase tracking-wider flex items-center gap-1.5">
                <Smartphone className="h-3.5 w-3.5 text-primary" />
                Live Mobile Screen Preview
              </label>

              <div className="flex rounded-md border border-border overflow-hidden text-[10px]">
                <button
                  type="button"
                  onClick={() => setPreviewMode("banner")}
                  className={`px-2 py-0.5 font-medium transition-colors ${
                    previewMode === "banner"
                      ? "bg-primary text-primary-foreground"
                      : "bg-muted text-muted-foreground hover:bg-accent"
                  }`}
                >
                  Sticky Banner
                </button>
                <button
                  type="button"
                  onClick={() => setPreviewMode("dialog")}
                  className={`px-2 py-0.5 font-medium transition-colors ${
                    previewMode === "dialog"
                      ? "bg-primary text-primary-foreground"
                      : "bg-muted text-muted-foreground hover:bg-accent"
                  }`}
                >
                  Modal View
                </button>
              </div>
            </div>

            {/* Mobile Device Frame */}
            <div className="w-full max-w-[280px] mx-auto rounded-3xl border-4 border-zinc-800 bg-zinc-950 p-2 shadow-xl aspect-[9/16] flex flex-col overflow-hidden text-white relative">
              {/* Phone Speaker & Camera Notch */}
              <div className="w-20 h-4 bg-zinc-800 rounded-full mx-auto mb-2 shrink-0 flex items-center justify-center">
                <div className="w-2 h-2 rounded-full bg-zinc-900" />
              </div>

              {/* Status Bar */}
              <div className="flex items-center justify-between px-3 text-[10px] text-zinc-400 mb-2">
                <span>09:41</span>
                <div className="flex items-center gap-1">
                  <span>5G</span>
                  <div className="w-3.5 h-2 rounded-sm border border-zinc-400 p-0.5">
                    <div className="w-full h-full bg-zinc-400" />
                  </div>
                </div>
              </div>

              {/* App Content Area */}
              <div className="flex-1 bg-zinc-900 rounded-2xl overflow-hidden flex flex-col relative text-zinc-100">
                {/* Simulated Peggy Mobile App Header */}
                <div className="p-3 bg-[#0E323B] flex items-center justify-between border-b border-zinc-800">
                  <div className="flex items-center gap-2">
                    <div className="w-6 h-6 rounded-full bg-amber-400 flex items-center justify-center text-[10px] text-zinc-950 font-bold">
                      P
                    </div>
                    <span className="font-bold text-xs tracking-tight">Peggy Pocket</span>
                  </div>
                  <div className="w-2 h-2 rounded-full bg-emerald-400" />
                </div>

                {/* Simulated Maintenance State Display */}
                {previewMode === "banner" ? (
                  <div className="p-2.5 bg-gradient-to-r from-red-900 to-amber-900 border-b border-red-700/50 shadow-md">
                    <div className="flex items-start gap-2">
                      <AlertTriangle className="h-4 w-4 text-amber-300 shrink-0 mt-0.5" />
                      <div className="flex-1">
                        <div className="flex items-center justify-between">
                          <span className="font-bold text-[11px] text-white truncate max-w-[140px]">
                            {title || "Scheduled Maintenance"}
                          </span>
                          {durationMinutes && (
                            <span className="text-[9px] bg-amber-400/20 text-amber-300 px-1 rounded font-mono">
                              ~{durationMinutes}m
                            </span>
                          )}
                        </div>
                        <p className="text-[10px] text-zinc-200 line-clamp-2 mt-0.5 leading-snug">
                          {bannerMessage || "Maintenance in progress..."}
                        </p>
                      </div>
                    </div>
                  </div>
                ) : (
                  <div className="absolute inset-0 bg-black/70 backdrop-blur-xs flex items-center justify-center p-3 z-10">
                    <div className="bg-zinc-900 border border-zinc-700 rounded-xl p-3 text-center space-y-2 max-w-[210px] shadow-2xl">
                      <div className="w-8 h-8 rounded-full bg-amber-500/20 text-amber-400 mx-auto flex items-center justify-center">
                        <AlertTriangle className="h-4 w-4" />
                      </div>
                      <h4 className="font-bold text-xs text-white leading-tight">
                        {title || "Maintenance"}
                      </h4>
                      <p className="text-[10px] text-zinc-300 leading-snug">
                        {bannerMessage || "Upgrades underway."}
                      </p>
                      {durationMinutes && (
                        <div className="text-[9px] text-amber-400 font-mono">
                          Est: ~{durationMinutes} mins left
                        </div>
                      )}
                      <button
                        type="button"
                        className="w-full py-1 text-[10px] rounded bg-[#0E323B] text-white font-semibold"
                      >
                        Check Again
                      </button>
                    </div>
                  </div>
                )}

                {/* Simulated Dummy Mobile Feed Background */}
                <div className="p-3 space-y-2 opacity-35 flex-1">
                  <div className="h-10 rounded-lg bg-zinc-800" />
                  <div className="grid grid-cols-2 gap-2">
                    <div className="h-14 rounded-lg bg-zinc-800" />
                    <div className="h-14 rounded-lg bg-zinc-800" />
                  </div>
                  <div className="h-20 rounded-lg bg-zinc-800" />
                </div>
              </div>

              {/* Home Indicator bar */}
              <div className="w-24 h-1 bg-zinc-600 rounded-full mx-auto mt-2 shrink-0" />
            </div>
          </div>
        </div>
      </CardContent>
    </Card>
  );
}
export default MaintenanceSwitchCard;
