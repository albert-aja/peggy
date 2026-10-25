import { useEffect, useState, useMemo, useRef, useCallback } from "react";
import {
  Activity,
  Server,
  Database,
  Globe,
  Layers,
  Zap,
  Play,
  RefreshCw,
  CheckCircle2,
  AlertTriangle,
  XCircle,
  Clock,
  Sliders,
  Download,
  RotateCcw,
  ShieldCheck,
  TrendingUp,
  BarChart2,
  Bell,
  Search,
  ExternalLink,
  ChevronRight,
  Sparkles,
} from "lucide-react";
import { Button } from "../components/Button";
import {
  Card,
  CardHeader,
  CardTitle,
  CardContent,
  CardDescription,
} from "../components/Card";
import { Modal } from "../components/Modal";
import { ConfirmDialog } from "../components/ConfirmDialog";
import { useToast } from "../components/Toast";
import { apiFetch } from "../lib/apiClient";
import { cn } from "../lib/utils";

export type SlaTargetType = "GATEWAY" | "BUSINESS_SERVICE" | "REDIS" | "SUPABASE";
export type SlaProbeStatus = "HEALTHY" | "DEGRADED" | "DOWN";

export interface ProbeSampleDTO {
  id: string;
  target: SlaTargetType;
  targetDisplayName: string;
  timestamp: string;
  latencyMs: number;
  statusCode: number;
  status: SlaProbeStatus;
  message: string;
  synthetic: boolean;
}

export interface SlaTargetMetricsDTO {
  target: SlaTargetType;
  displayName: string;
  endpoint: string;
  description: string;
  currentStatus: SlaProbeStatus;
  lastProbeTime: string;
  uptimePercentage: number;
  totalProbes: number;
  successfulProbes: number;
  degradedProbes: number;
  failedProbes: number;
  p50Ms: number;
  p95Ms: number;
  p99Ms: number;
  minLatencyMs: number;
  maxLatencyMs: number;
  avgLatencyMs: number;
  lastLatencyMs: number;
  slaBreached: boolean;
  targetUptimePct: number;
  p95ThresholdMs: number;
  p99ThresholdMs: number;
  recentSamples: ProbeSampleDTO[];
}

export interface SlaSystemOverviewDTO {
  overallStatus: SlaProbeStatus;
  overallUptimePercentage: number;
  overallP50Ms: number;
  overallP95Ms: number;
  overallP99Ms: number;
  totalProbesConducted: number;
  lastCycleTimestamp: string;
  cycleIntervalSeconds: number;
  daemonEnabled: boolean;
  activeIncidentCount: number;
  overallSlaBreached: boolean;
  targets: SlaTargetMetricsDTO[];
}

export interface SlaConfigDTO {
  probeIntervalSeconds: number;
  timeoutMs: number;
  targetUptimePercentage: number;
  warningP95ThresholdMs: number;
  criticalP99ThresholdMs: number;
  daemonEnabled: boolean;
  alertWebhookUrl?: string;
  maxHistoryPerTarget?: number;
}

export function SlaProbeMonitor() {
  const { showToast } = useToast();

  const [overview, setOverview] = useState<SlaSystemOverviewDTO | null>(null);
  const [history, setHistory] = useState<ProbeSampleDTO[]>([]);
  const [config, setConfig] = useState<SlaConfigDTO | null>(null);
  const [loading, setLoading] = useState(true);
  const [probing, setProbing] = useState(false);
  const [refreshing, setRefreshing] = useState(false);
  const [countdown, setCountdown] = useState(10);
  const [autoRefreshInterval, setAutoRefreshInterval] = useState<number>(10);

  // Filters
  const [targetFilter, setTargetFilter] = useState<string>("ALL");
  const [statusFilter, setStatusFilter] = useState<string>("ALL");
  const [searchQuery, setSearchQuery] = useState<string>("");

  // Modals
  const [isConfigModalOpen, setIsConfigModalOpen] = useState(false);
  const [isResetConfirmOpen, setIsResetConfirmOpen] = useState(false);
  const [configForm, setConfigForm] = useState<SlaConfigDTO>({
    probeIntervalSeconds: 60,
    timeoutMs: 3000,
    targetUptimePercentage: 99.9,
    warningP95ThresholdMs: 150,
    criticalP99ThresholdMs: 350,
    daemonEnabled: true,
    alertWebhookUrl: "",
  });
  const [savingConfig, setSavingConfig] = useState(false);

  // Load telemetry data from API
  const fetchTelemetry = useCallback(
    async (quiet = false) => {
      if (!quiet) setRefreshing(true);
      try {
        const [overviewData, historyData, configData] = await Promise.all([
          apiFetch("/api/v1/admin/sla/overview") as Promise<SlaSystemOverviewDTO>,
          apiFetch("/api/v1/admin/sla/history?limit=100") as Promise<ProbeSampleDTO[]>,
          apiFetch("/api/v1/admin/sla/config") as Promise<SlaConfigDTO>,
        ]);

        setOverview(overviewData);
        setHistory(historyData);
        setConfig(configData);
        setConfigForm(configData);
      } catch (err: any) {
        showToast(err.message || "Failed to load SLA telemetry", "error");
      } finally {
        setLoading(false);
        setRefreshing(false);
      }
    },
    [showToast]
  );

  useEffect(() => {
    fetchTelemetry();
  }, [fetchTelemetry]);

  // Auto-refresh countdown
  useEffect(() => {
    if (autoRefreshInterval <= 0) return;
    setCountdown(autoRefreshInterval);

    const interval = setInterval(() => {
      setCountdown((prev) => {
        if (prev <= 1) {
          fetchTelemetry(true);
          return autoRefreshInterval;
        }
        return prev - 1;
      });
    }, 1000);

    return () => clearInterval(interval);
  }, [autoRefreshInterval, fetchTelemetry]);

  // Manual Trigger
  const handleTriggerProbe = async () => {
    setProbing(true);
    try {
      const result = (await apiFetch("/api/v1/admin/sla/probe", {
        method: "POST",
      })) as SlaSystemOverviewDTO;
      setOverview(result);
      // Reload history
      const historyData = (await apiFetch(
        "/api/v1/admin/sla/history?limit=100"
      )) as ProbeSampleDTO[];
      setHistory(historyData);

      showToast(
        `Synthetic probe cycle completed! Overall P95: ${result.overallP95Ms}ms`,
        "success"
      );
    } catch (err: any) {
      showToast(err.message || "Manual probe failed", "error");
    } finally {
      setProbing(false);
    }
  };

  // Reset Telemetry
  const handleResetTelemetry = async () => {
    try {
      await apiFetch("/api/v1/admin/sla/reset", { method: "POST" });
      showToast("Telemetry sample buffers and metrics successfully reset", "success");
      setIsResetConfirmOpen(false);
      await fetchTelemetry(false);
    } catch (err: any) {
      showToast(err.message || "Reset failed", "error");
    }
  };

  // Save Config
  const handleSaveConfig = async () => {
    setSavingConfig(true);
    try {
      const updated = (await apiFetch("/api/v1/admin/sla/config", {
        method: "POST",
        body: configForm,
      })) as SlaConfigDTO;
      setConfig(updated);
      setIsConfigModalOpen(false);
      showToast("SLA thresholds and daemon configuration saved", "success");
      await fetchTelemetry(true);
    } catch (err: any) {
      showToast(err.message || "Failed to save configuration", "error");
    } finally {
      setSavingConfig(false);
    }
  };

  // Export CSV
  const handleExportCsv = () => {
    if (!history.length) return;
    const headers = [
      "ID",
      "Target",
      "Timestamp",
      "Latency (ms)",
      "Status Code",
      "Status",
      "Message",
    ];
    const rows = history.map((item) => [
      item.id,
      item.target,
      item.timestamp,
      item.latencyMs,
      item.statusCode,
      item.status,
      `"${item.message.replace(/"/g, '""')}"`,
    ]);
    const csvContent =
      "data:text/csv;charset=utf-8," +
      [headers.join(","), ...rows.map((e) => e.join(","))].join("\n");
    const encodedUri = encodeURI(csvContent);
    const link = document.createElement("a");
    link.setAttribute("href", encodedUri);
    link.setAttribute("download", `sla_probes_${new Date().toISOString().slice(0, 10)}.csv`);
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
  };

  // Filtered History
  const filteredHistory = useMemo(() => {
    return history.filter((item) => {
      const matchesTarget = targetFilter === "ALL" || item.target === targetFilter;
      const matchesStatus = statusFilter === "ALL" || item.status === statusFilter;
      const matchesQuery =
        !searchQuery ||
        item.targetDisplayName.toLowerCase().includes(searchQuery.toLowerCase()) ||
        item.message.toLowerCase().includes(searchQuery.toLowerCase());
      return matchesTarget && matchesStatus && matchesQuery;
    });
  }, [history, targetFilter, statusFilter, searchQuery]);

  // Target Helper Icons
  const getTargetIcon = (target: SlaTargetType) => {
    switch (target) {
      case "GATEWAY":
        return <Globe className="w-5 h-5 text-sky-400" />;
      case "BUSINESS_SERVICE":
        return <Layers className="w-5 h-5 text-purple-400" />;
      case "REDIS":
        return <Zap className="w-5 h-5 text-amber-400" />;
      case "SUPABASE":
        return <Database className="w-5 h-5 text-emerald-400" />;
    }
  };

  // Status Badge Component
  const renderStatusBadge = (status: SlaProbeStatus) => {
    switch (status) {
      case "HEALTHY":
        return (
          <span className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-semibold bg-emerald-500/10 text-emerald-400 border border-emerald-500/20">
            <span className="w-2 h-2 rounded-full bg-emerald-400 animate-pulse" />
            OPERATIONAL
          </span>
        );
      case "DEGRADED":
        return (
          <span className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-semibold bg-amber-500/10 text-amber-400 border border-amber-500/20">
            <span className="w-2 h-2 rounded-full bg-amber-400 animate-pulse" />
            DEGRADED
          </span>
        );
      case "DOWN":
        return (
          <span className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-semibold bg-rose-500/10 text-rose-400 border border-rose-500/20">
            <span className="w-2 h-2 rounded-full bg-rose-400 animate-pulse" />
            OUTAGE
          </span>
        );
    }
  };

  // Mini SVG Sparkline Generator
  const renderSparkline = (samples: ProbeSampleDTO[], p95Threshold: number) => {
    if (!samples || samples.length === 0) {
      return (
        <div className="h-14 flex items-center justify-center text-xs text-muted-foreground">
          No probe samples
        </div>
      );
    }

    const width = 240;
    const height = 48;
    const padding = 4;

    const values = samples.map((s) => s.latencyMs);
    const maxVal = Math.max(...values, p95Threshold, 10);
    const minVal = 0;

    const points = values.map((val, idx) => {
      const x = padding + (idx / Math.max(values.length - 1, 1)) * (width - padding * 2);
      const y = height - padding - ((val - minVal) / (maxVal - minVal)) * (height - padding * 2);
      return `${x},${y}`;
    });

    const pathData = `M ${points.join(" L ")}`;
    const areaData = `${pathData} L ${width - padding},${height} L ${padding},${height} Z`;

    const thresholdY =
      height - padding - ((p95Threshold - minVal) / (maxVal - minVal)) * (height - padding * 2);

    return (
      <div className="relative">
        <svg
          viewBox={`0 0 ${width} ${height}`}
          className="w-full h-12 overflow-visible"
          preserveAspectRatio="none"
        >
          <defs>
            <linearGradient id="sparklineGrad" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0%" stopColor="#14b8a6" stopOpacity="0.3" />
              <stop offset="100%" stopColor="#14b8a6" stopOpacity="0.0" />
            </linearGradient>
          </defs>
          {/* Threshold warning line */}
          <line
            x1="0"
            y1={thresholdY}
            x2={width}
            y2={thresholdY}
            stroke="#f59e0b"
            strokeDasharray="3 3"
            strokeWidth="1"
            opacity="0.6"
          />
          {/* Area fill */}
          <path d={areaData} fill="url(#sparklineGrad)" />
          {/* Path line */}
          <path
            d={pathData}
            fill="none"
            stroke="#14b8a6"
            strokeWidth="1.8"
            strokeLinecap="round"
            strokeLinejoin="round"
          />
        </svg>
      </div>
    );
  };

  return (
    <div className="p-6 max-w-7xl mx-auto space-y-6">
      {/* Hero NOC Telemetry Header */}
      <div className="relative overflow-hidden rounded-2xl p-6 bg-gradient-to-r from-slate-900 via-slate-850 to-slate-900 border border-slate-800 shadow-2xl">
        <div className="flex flex-col lg:flex-row items-start lg:items-center justify-between gap-6">
          <div className="space-y-2">
            <div className="flex items-center gap-3">
              <div className="p-2.5 rounded-xl bg-teal-500/10 border border-teal-500/20 text-teal-400">
                <Activity className="w-6 h-6 animate-pulse" />
              </div>
              <div>
                <h1 className="text-2xl font-bold tracking-tight text-white flex items-center gap-2">
                  Synthetic SLA Health Probe & Latency Tracker
                  <span className="text-xs font-medium px-2 py-0.5 rounded bg-teal-500/20 text-teal-300 border border-teal-500/30">
                    60s Daemon
                  </span>
                </h1>
                <p className="text-sm text-slate-400">
                  Continuous synthetic probe daemon verifying Gateway, Business Core, Redis & Supabase
                  p50/p95/p99 SLA compliance.
                </p>
              </div>
            </div>
          </div>

          <div className="flex flex-wrap items-center gap-3">
            {/* Countdown Badge */}
            <div className="flex items-center gap-2 px-3 py-1.5 rounded-lg bg-slate-800/80 border border-slate-700/60 text-xs text-slate-300">
              <Clock className="w-3.5 h-3.5 text-slate-400" />
              <span>Next cycle in:</span>
              <span className="font-mono font-bold text-teal-400">
                {autoRefreshInterval > 0 ? `${countdown}s` : "Paused"}
              </span>
            </div>

            {/* Auto refresh dropdown */}
            <select
              value={autoRefreshInterval}
              onChange={(e) => setAutoRefreshInterval(Number(e.target.value))}
              className="bg-slate-800/80 border border-slate-700/60 rounded-lg px-2.5 py-1.5 text-xs text-slate-200 focus:outline-none focus:ring-1 focus:ring-teal-500"
            >
              <option value={10}>Refresh: 10s</option>
              <option value={30}>Refresh: 30s</option>
              <option value={60}>Refresh: 60s</option>
              <option value={0}>Pause Auto-Refresh</option>
            </select>

            {/* Manual Probe Button */}
            <Button
              onClick={handleTriggerProbe}
              disabled={probing}
              className="bg-teal-600 hover:bg-teal-500 text-white font-medium text-xs px-3.5 py-2 shadow-lg shadow-teal-900/30 gap-1.5"
            >
              <Play className={cn("w-3.5 h-3.5", probing && "animate-spin")} />
              {probing ? "Probing..." : "Run Synthetic Probe Now"}
            </Button>

            {/* Config Button */}
            <Button
              variant="outline"
              onClick={() => setIsConfigModalOpen(true)}
              className="border-slate-700 text-xs text-slate-300 hover:bg-slate-800 gap-1.5"
            >
              <Sliders className="w-3.5 h-3.5" />
              SLO Settings
            </Button>

            {/* Reset Button */}
            <Button
              variant="outline"
              onClick={() => setIsResetConfirmOpen(true)}
              className="border-rose-900/40 text-xs text-rose-400 hover:bg-rose-950/30 gap-1.5"
            >
              <RotateCcw className="w-3.5 h-3.5" />
              Reset
            </Button>
          </div>
        </div>

        {/* Global SLA Breached Alert Banner */}
        {overview?.overallSlaBreached && (
          <div className="mt-4 p-3 rounded-xl bg-amber-500/10 border border-amber-500/30 flex items-center justify-between">
            <div className="flex items-center gap-2.5 text-amber-400 text-xs font-medium">
              <AlertTriangle className="w-4 h-4 shrink-0" />
              <span>
                SLA Compliance Alert: High tail latency or availability degradation detected across
                infrastructure nodes.
              </span>
            </div>
            <span className="text-xs px-2 py-0.5 rounded bg-amber-500/20 text-amber-300 font-semibold">
              Action Required
            </span>
          </div>
        )}
      </div>

      {/* Top Telemetry KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        {/* Availability Card */}
        <Card className="bg-card border-border shadow-sm">
          <CardContent className="p-5">
            <div className="flex items-center justify-between">
              <span className="text-xs font-medium text-muted-foreground">Overall System SLA</span>
              <ShieldCheck className="w-4 h-4 text-emerald-400" />
            </div>
            <div className="mt-2 flex items-baseline gap-2">
              <span className="text-3xl font-extrabold tracking-tight">
                {overview ? `${overview.overallUptimePercentage.toFixed(2)}%` : "..."}
              </span>
              <span className="text-xs text-muted-foreground font-medium">
                / {config?.targetUptimePercentage ?? 99.9}% SLO
              </span>
            </div>
            <div className="mt-3 flex items-center justify-between text-xs">
              <span className="text-muted-foreground">Platform State</span>
              {overview && renderStatusBadge(overview.overallStatus)}
            </div>
          </CardContent>
        </Card>

        {/* P50 Median Latency */}
        <Card className="bg-card border-border shadow-sm">
          <CardContent className="p-5">
            <div className="flex items-center justify-between">
              <span className="text-xs font-medium text-muted-foreground">P50 Latency (Median)</span>
              <Activity className="w-4 h-4 text-teal-400" />
            </div>
            <div className="mt-2 flex items-baseline gap-2">
              <span className="text-3xl font-extrabold tracking-tight text-teal-400">
                {overview ? `${overview.overallP50Ms.toFixed(1)}ms` : "..."}
              </span>
              <span className="text-xs text-muted-foreground font-medium">50% requests</span>
            </div>
            <div className="mt-3 text-xs text-muted-foreground flex justify-between">
              <span>Execution Median</span>
              <span className="text-emerald-400 font-semibold">Sub-10ms Nominal</span>
            </div>
          </CardContent>
        </Card>

        {/* P95 Latency SLA Budget */}
        <Card className="bg-card border-border shadow-sm">
          <CardContent className="p-5">
            <div className="flex items-center justify-between">
              <span className="text-xs font-medium text-muted-foreground">P95 Latency (SLA Limit)</span>
              <TrendingUp className="w-4 h-4 text-amber-400" />
            </div>
            <div className="mt-2 flex items-baseline gap-2">
              <span
                className={cn(
                  "text-3xl font-extrabold tracking-tight",
                  overview && overview.overallP95Ms > (config?.warningP95ThresholdMs ?? 150)
                    ? "text-amber-400"
                    : "text-foreground"
                )}
              >
                {overview ? `${overview.overallP95Ms.toFixed(1)}ms` : "..."}
              </span>
              <span className="text-xs text-muted-foreground font-medium">
                Limit: {config?.warningP95ThresholdMs ?? 150}ms
              </span>
            </div>
            <div className="mt-3 text-xs text-muted-foreground flex justify-between">
              <span>95th Percentile Target</span>
              <span
                className={cn(
                  "font-semibold",
                  overview && overview.overallP95Ms <= (config?.warningP95ThresholdMs ?? 150)
                    ? "text-emerald-400"
                    : "text-amber-400"
                )}
              >
                {overview && overview.overallP95Ms <= (config?.warningP95ThresholdMs ?? 150)
                  ? "SLO Compliant"
                  : "SLO Warning"}
              </span>
            </div>
          </CardContent>
        </Card>

        {/* P99 Tail Latency */}
        <Card className="bg-card border-border shadow-sm">
          <CardContent className="p-5">
            <div className="flex items-center justify-between">
              <span className="text-xs font-medium text-muted-foreground">P99 Tail Latency</span>
              <BarChart2 className="w-4 h-4 text-purple-400" />
            </div>
            <div className="mt-2 flex items-baseline gap-2">
              <span className="text-3xl font-extrabold tracking-tight">
                {overview ? `${overview.overallP99Ms.toFixed(1)}ms` : "..."}
              </span>
              <span className="text-xs text-muted-foreground font-medium">
                Critical: {config?.criticalP99ThresholdMs ?? 350}ms
              </span>
            </div>
            <div className="mt-3 text-xs text-muted-foreground flex justify-between">
              <span>Probes Evaluated</span>
              <span className="font-mono text-slate-300 font-semibold">
                {overview?.totalProbesConducted.toLocaleString() ?? 0} cycles
              </span>
            </div>
          </CardContent>
        </Card>
      </div>

      {/* 4 Infrastructure Target Grid */}
      <div className="space-y-3">
        <div className="flex items-center justify-between">
          <h2 className="text-lg font-bold tracking-tight">Target Services & Latency Distribution</h2>
          <span className="text-xs text-muted-foreground">
            Live measurements from background daemon probe worker
          </span>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
          {overview?.targets.map((tgt) => (
            <Card
              key={tgt.target}
              className={cn(
                "border transition-all duration-200",
                tgt.currentStatus === "DOWN"
                  ? "border-rose-500/50 bg-rose-500/5"
                  : tgt.slaBreached
                  ? "border-amber-500/50 bg-amber-500/5"
                  : "border-border bg-card"
              )}
            >
              <CardContent className="p-5 space-y-4">
                {/* Header */}
                <div className="flex items-start justify-between gap-3">
                  <div className="flex items-center gap-3">
                    <div className="p-2.5 rounded-xl bg-muted/60 border border-border">
                      {getTargetIcon(tgt.target)}
                    </div>
                    <div>
                      <div className="flex items-center gap-2">
                        <h3 className="font-bold text-base tracking-tight">{tgt.displayName}</h3>
                        {renderStatusBadge(tgt.currentStatus)}
                      </div>
                      <p className="text-xs font-mono text-muted-foreground mt-0.5">
                        {tgt.endpoint}
                      </p>
                    </div>
                  </div>
                  <div className="text-right">
                    <span className="text-2xl font-bold font-mono">
                      {tgt.lastLatencyMs.toFixed(1)}
                      <span className="text-xs font-normal text-muted-foreground">ms</span>
                    </span>
                    <p className="text-[10px] text-muted-foreground">Last probe latency</p>
                  </div>
                </div>

                {/* Sparkline & SLO Threshold */}
                <div className="space-y-1">
                  <div className="flex justify-between items-center text-[11px] text-muted-foreground">
                    <span>Latency History (Last 30 probes)</span>
                    <span className="font-mono text-amber-400/80">
                      --- P95 SLA Limit: {tgt.p95ThresholdMs}ms
                    </span>
                  </div>
                  {renderSparkline(tgt.recentSamples, tgt.p95ThresholdMs)}
                </div>

                {/* Metrics Breakdown Matrix */}
                <div className="grid grid-cols-4 gap-2 p-2.5 rounded-xl bg-muted/30 border border-border/60 text-center">
                  <div>
                    <span className="text-[10px] text-muted-foreground uppercase font-semibold">
                      P50
                    </span>
                    <p className="font-mono font-bold text-xs text-teal-400">{tgt.p50Ms}ms</p>
                  </div>
                  <div>
                    <span className="text-[10px] text-muted-foreground uppercase font-semibold">
                      P95
                    </span>
                    <p
                      className={cn(
                        "font-mono font-bold text-xs",
                        tgt.p95Ms > tgt.p95ThresholdMs ? "text-amber-400" : "text-foreground"
                      )}
                    >
                      {tgt.p95Ms}ms
                    </p>
                  </div>
                  <div>
                    <span className="text-[10px] text-muted-foreground uppercase font-semibold">
                      P99
                    </span>
                    <p className="font-mono font-bold text-xs text-purple-400">{tgt.p99Ms}ms</p>
                  </div>
                  <div>
                    <span className="text-[10px] text-muted-foreground uppercase font-semibold">
                      Uptime
                    </span>
                    <p
                      className={cn(
                        "font-mono font-bold text-xs",
                        tgt.uptimePercentage >= tgt.targetUptimePct
                          ? "text-emerald-400"
                          : "text-rose-400"
                      )}
                    >
                      {tgt.uptimePercentage}%
                    </p>
                  </div>
                </div>

                {/* Footnote stats */}
                <div className="flex items-center justify-between text-[11px] text-muted-foreground pt-1 border-t border-border/40">
                  <span>
                    Min: <strong className="text-foreground">{tgt.minLatencyMs}ms</strong> • Max:{" "}
                    <strong className="text-foreground">{tgt.maxLatencyMs}ms</strong> • Avg:{" "}
                    <strong className="text-foreground">{tgt.avgLatencyMs}ms</strong>
                  </span>
                  <span>{tgt.totalProbes} total probes</span>
                </div>
              </CardContent>
            </Card>
          ))}
        </div>
      </div>

      {/* Historical Probe Logs Table */}
      <Card className="border-border bg-card">
        <CardHeader className="p-5 border-b border-border/60 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
          <div>
            <CardTitle className="text-base font-bold flex items-center gap-2">
              <Clock className="w-4 h-4 text-teal-400" />
              Historical Synthetic Probe Timeline
            </CardTitle>
            <CardDescription className="text-xs">
              Audit log of synthetic health probes recorded at 60-second intervals
            </CardDescription>
          </div>

          <div className="flex flex-wrap items-center gap-2.5">
            {/* Search */}
            <div className="relative">
              <Search className="w-3.5 h-3.5 text-muted-foreground absolute left-2.5 top-1/2 -translate-y-1/2" />
              <input
                type="text"
                placeholder="Search diagnostics..."
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                className="bg-background border border-border rounded-lg pl-8 pr-3 py-1 text-xs focus:outline-none focus:ring-1 focus:ring-teal-500 w-44"
              />
            </div>

            {/* Target Filter */}
            <select
              value={targetFilter}
              onChange={(e) => setTargetFilter(e.target.value)}
              className="bg-background border border-border rounded-lg px-2.5 py-1 text-xs text-foreground focus:outline-none focus:ring-1 focus:ring-teal-500"
            >
              <option value="ALL">All Targets</option>
              <option value="GATEWAY">Gateway</option>
              <option value="BUSINESS_SERVICE">Business Core</option>
              <option value="REDIS">Redis</option>
              <option value="SUPABASE">Supabase</option>
            </select>

            {/* Status Filter */}
            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="bg-background border border-border rounded-lg px-2.5 py-1 text-xs text-foreground focus:outline-none focus:ring-1 focus:ring-teal-500"
            >
              <option value="ALL">All Statuses</option>
              <option value="HEALTHY">Healthy</option>
              <option value="DEGRADED">Degraded</option>
              <option value="DOWN">Down</option>
            </select>

            {/* Export CSV Button */}
            <Button
              variant="outline"
              size="sm"
              onClick={handleExportCsv}
              className="text-xs h-7 gap-1 border-border"
            >
              <Download className="w-3 h-3" />
              CSV
            </Button>
          </div>
        </CardHeader>

        <CardContent className="p-0 overflow-x-auto">
          <table className="w-full text-xs text-left">
            <thead className="bg-muted/40 text-muted-foreground font-semibold border-b border-border/60">
              <tr>
                <th className="py-2.5 px-4">Status</th>
                <th className="py-2.5 px-4">Target Service</th>
                <th className="py-2.5 px-4">Latency</th>
                <th className="py-2.5 px-4">HTTP Status</th>
                <th className="py-2.5 px-4">Timestamp (UTC)</th>
                <th className="py-2.5 px-4">Diagnostics Message</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-border/40">
              {filteredHistory.length === 0 ? (
                <tr>
                  <td colSpan={6} className="text-center py-8 text-muted-foreground">
                    No probe records matching active filters
                  </td>
                </tr>
              ) : (
                filteredHistory.slice(0, 30).map((row) => (
                  <tr key={row.id} className="hover:bg-muted/30 transition-colors">
                    <td className="py-2.5 px-4">{renderStatusBadge(row.status)}</td>
                    <td className="py-2.5 px-4 font-medium flex items-center gap-1.5">
                      {getTargetIcon(row.target)}
                      {row.targetDisplayName}
                    </td>
                    <td className="py-2.5 px-4 font-mono font-semibold">
                      <span
                        className={cn(
                          row.latencyMs > 150 ? "text-amber-400" : "text-emerald-400"
                        )}
                      >
                        {row.latencyMs.toFixed(1)}ms
                      </span>
                    </td>
                    <td className="py-2.5 px-4 font-mono">
                      <span
                        className={cn(
                          "px-1.5 py-0.5 rounded text-[10px] font-semibold",
                          row.statusCode >= 200 && row.statusCode < 400
                            ? "bg-emerald-500/10 text-emerald-400"
                            : "bg-rose-500/10 text-rose-400"
                        )}
                      >
                        {row.statusCode}
                      </span>
                    </td>
                    <td className="py-2.5 px-4 font-mono text-muted-foreground">
                      {new Date(row.timestamp).toLocaleTimeString([], {
                        hour: "2-digit",
                        minute: "2-digit",
                        second: "2-digit",
                      })}
                    </td>
                    <td className="py-2.5 px-4 text-muted-foreground max-w-xs truncate">
                      {row.message}
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </CardContent>
      </Card>

      {/* Config SLO Modal */}
      <Modal
        isOpen={isConfigModalOpen}
        onClose={() => setIsConfigModalOpen(false)}
        title="Configure SLO & Synthetic Probe Settings"
      >
        <div className="space-y-4 text-xs">
          <div>
            <label className="font-semibold block mb-1">Probe Interval (Seconds)</label>
            <input
              type="number"
              value={configForm.probeIntervalSeconds}
              onChange={(e) =>
                setConfigForm({ ...configForm, probeIntervalSeconds: Number(e.target.value) })
              }
              className="w-full bg-background border border-border rounded-lg px-3 py-2"
            />
            <p className="text-[11px] text-muted-foreground mt-1">Default 60 seconds.</p>
          </div>

          <div>
            <label className="font-semibold block mb-1">Target Availability SLO (%)</label>
            <input
              type="number"
              step="0.01"
              value={configForm.targetUptimePercentage}
              onChange={(e) =>
                setConfigForm({ ...configForm, targetUptimePercentage: Number(e.target.value) })
              }
              className="w-full bg-background border border-border rounded-lg px-3 py-2"
            />
            <p className="text-[11px] text-muted-foreground mt-1">Standard: 99.90% (Three Nines).</p>
          </div>

          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="font-semibold block mb-1">P95 Warning Threshold (ms)</label>
              <input
                type="number"
                value={configForm.warningP95ThresholdMs}
                onChange={(e) =>
                  setConfigForm({ ...configForm, warningP95ThresholdMs: Number(e.target.value) })
                }
                className="w-full bg-background border border-border rounded-lg px-3 py-2"
              />
            </div>
            <div>
              <label className="font-semibold block mb-1">P99 Critical Threshold (ms)</label>
              <input
                type="number"
                value={configForm.criticalP99ThresholdMs}
                onChange={(e) =>
                  setConfigForm({ ...configForm, criticalP99ThresholdMs: Number(e.target.value) })
                }
                className="w-full bg-background border border-border rounded-lg px-3 py-2"
              />
            </div>
          </div>

          <div>
            <label className="font-semibold block mb-1">Webhook Incident Alert URL</label>
            <input
              type="url"
              placeholder="https://hooks.slack.com/services/..."
              value={configForm.alertWebhookUrl || ""}
              onChange={(e) => setConfigForm({ ...configForm, alertWebhookUrl: e.target.value })}
              className="w-full bg-background border border-border rounded-lg px-3 py-2"
            />
            <p className="text-[11px] text-muted-foreground mt-1">
              Dispatches incident webhooks upon P99 latency breach or target outage.
            </p>
          </div>

          <div className="flex items-center gap-2 pt-2">
            <input
              type="checkbox"
              id="daemonCheck"
              checked={configForm.daemonEnabled}
              onChange={(e) => setConfigForm({ ...configForm, daemonEnabled: e.target.checked })}
              className="rounded border-border text-teal-600 focus:ring-teal-500"
            />
            <label htmlFor="daemonCheck" className="font-semibold cursor-pointer">
              Enable Background 60-Second Probe Daemon
            </label>
          </div>

          <div className="flex justify-end gap-2 pt-3 border-t border-border">
            <Button variant="outline" size="sm" onClick={() => setIsConfigModalOpen(false)}>
              Cancel
            </Button>
            <Button
              size="sm"
              onClick={handleSaveConfig}
              disabled={savingConfig}
              className="bg-teal-600 hover:bg-teal-500 text-white"
            >
              {savingConfig ? "Saving..." : "Save Settings"}
            </Button>
          </div>
        </div>
      </Modal>

      {/* Reset Confirmation Dialog */}
      <ConfirmDialog
        isOpen={isResetConfirmOpen}
        onClose={() => setIsResetConfirmOpen(false)}
        onConfirm={handleResetTelemetry}
        title="Reset SLA Telemetry Buffers?"
        description="This will clear all in-memory sample queues and reset lifetime probe counters across all 4 targets. Baseline telemetry will be regenerated."
        confirmLabel="Reset Telemetry"
      />
    </div>
  );
}
export default SlaProbeMonitor;
