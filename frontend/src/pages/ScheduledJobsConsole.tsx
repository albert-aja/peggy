import { useEffect, useState, useMemo, useRef, useCallback } from "react";
import {
  Clock,
  Play,
  RefreshCw,
  CheckCircle2,
  AlertCircle,
  Calendar,
  Zap,
  Settings2,
  Timer,
  Activity,
  Layers,
  Search,
  Trash2,
  Copy,
  Check,
  ChevronRight,
  Sparkles,
  ToggleLeft,
  ToggleRight,
  SlidersHorizontal,
  Info,
  Flame,
  ArrowUpRight,
  ShieldAlert,
} from "lucide-react";
import { Button } from "../components/Button";
import {
  Card,
  CardHeader,
  CardTitle,
  CardContent,
  CardDescription,
} from "../components/Card";
import { CopyableId } from "../components/CopyButton";
import { Modal } from "../components/Modal";
import { ConfirmDialog } from "../components/ConfirmDialog";
import { useToast } from "../components/Toast";
import { apiFetch } from "../lib/apiClient";
import { cn } from "../lib/utils";

export interface ScheduledJobSummaryDTO {
  jobId: string;
  name: string;
  group: string;
  description: string;
  cronExpression: string;
  humanSchedule: string;
  enabled: boolean;
  status: "IDLE" | "RUNNING" | "PAUSED" | "ERROR";
  lastRunTime?: string;
  lastDurationMs?: number;
  lastStatus?: "SUCCESS" | "FAILED" | "SKIPPED";
  lastSummary?: string;
  nextRunTime?: string;
  totalRuns: number;
  successRuns: number;
  failedRuns: number;
  averageDurationMs: number;
  supportedParameters?: string[];
}

export interface ScheduledJobExecutionLogDTO {
  id: string;
  jobId: string;
  jobName: string;
  triggeredBy: "CRON" | "ADMIN_MANUAL";
  startTime: string;
  endTime?: string;
  durationMs?: number;
  status: "SUCCESS" | "FAILED" | "RUNNING" | "SKIPPED";
  itemsProcessed?: number;
  summary?: string;
  metadata?: Record<string, unknown>;
  errorMessage?: string;
}

export interface TriggerJobResultDTO {
  jobId: string;
  status: "SUCCESS" | "FAILED" | "SKIPPED";
  durationMs: number;
  itemsProcessed: number;
  message: string;
  executionLogId: string;
  executedAt: string;
  details?: Record<string, unknown>;
}

export function ScheduledJobsConsole() {
  const { showToast } = useToast();

  const [jobs, setJobs] = useState<ScheduledJobSummaryDTO[]>([]);
  const [history, setHistory] = useState<ScheduledJobExecutionLogDTO[]>([]);
  const [loading, setLoading] = useState(true);
  const [historyLoading, setHistoryLoading] = useState(false);
  const [refreshing, setRefreshing] = useState(false);
  const [lastRefreshed, setLastRefreshed] = useState<Date>(new Date());
  const [autoRefreshInterval, setAutoRefreshInterval] = useState<number>(10); // 10s default

  // Triggering state per job
  const [triggeringJobId, setTriggeringJobId] = useState<string | null>(null);

  // History filtering & search
  const [selectedJobFilter, setSelectedJobFilter] = useState<string>("ALL");
  const [selectedStatusFilter, setSelectedStatusFilter] = useState<string>("ALL");
  const [searchQuery, setSearchQuery] = useState<string>("");

  // Parameter modal state
  const [paramModalOpen, setParamModalOpen] = useState(false);
  const [activeParamJob, setActiveParamJob] = useState<ScheduledJobSummaryDTO | null>(null);
  const [paramTargetDate, setParamTargetDate] = useState("");
  const [paramTargetMonth, setParamTargetMonth] = useState("");
  const [paramTargetId, setParamTargetId] = useState("");
  const [paramForce, setParamForce] = useState(false);

  // Details modal state
  const [detailModalOpen, setDetailModalOpen] = useState(false);
  const [selectedLog, setSelectedLog] = useState<ScheduledJobExecutionLogDTO | null>(null);

  // Confirm clear history dialog
  const [clearConfirmOpen, setClearConfirmOpen] = useState(false);

  // Copied indicator
  const [copiedKey, setCopiedKey] = useState<string | null>(null);

  const fetchJobs = useCallback(async () => {
    try {
      const data = (await apiFetch("/api/v1/admin/scheduler/jobs")) as ScheduledJobSummaryDTO[];
      if (Array.isArray(data)) {
        setJobs(data);
      }
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to load scheduled jobs";
      showToast(msg, "error");
    }
  }, [showToast]);

  const fetchHistory = useCallback(async () => {
    try {
      setHistoryLoading(true);
      const params = new URLSearchParams();
      if (selectedJobFilter !== "ALL") params.append("jobId", selectedJobFilter);
      if (selectedStatusFilter !== "ALL") params.append("status", selectedStatusFilter);
      params.append("limit", "100");

      const query = params.toString() ? `?${params.toString()}` : "";
      const data = (await apiFetch(`/api/v1/admin/scheduler/history${query}`)) as ScheduledJobExecutionLogDTO[];
      if (Array.isArray(data)) {
        setHistory(data);
      }
    } catch (err: unknown) {
      console.warn("Could not fetch execution history:", err);
    } finally {
      setHistoryLoading(false);
    }
  }, [selectedJobFilter, selectedStatusFilter]);

  const loadAll = useCallback(async (isSilent = false) => {
    if (!isSilent) setRefreshing(true);
    await Promise.all([fetchJobs(), fetchHistory()]);
    setLastRefreshed(new Date());
    setLoading(false);
    if (!isSilent) setRefreshing(false);
  }, [fetchJobs, fetchHistory]);

  // Initial load
  useEffect(() => {
    loadAll();
  }, [loadAll]);

  // Auto-refresh interval
  useEffect(() => {
    if (autoRefreshInterval <= 0) return;
    const interval = setInterval(() => {
      loadAll(true);
    }, autoRefreshInterval * 1000);
    return () => clearInterval(interval);
  }, [autoRefreshInterval, loadAll]);

  // Refresh history when filters change
  useEffect(() => {
    fetchHistory();
  }, [selectedJobFilter, selectedStatusFilter, fetchHistory]);

  // Direct trigger handler
  const handleTriggerNow = async (job: ScheduledJobSummaryDTO, params?: Record<string, unknown>) => {
    setTriggeringJobId(job.jobId);
    try {
      const res = (await apiFetch(`/api/v1/admin/scheduler/jobs/${job.jobId}/trigger`, {
        method: "POST",
        body: params || {},
      })) as TriggerJobResultDTO;

      if (res.status === "SUCCESS") {
        showToast(
          `✅ ${job.name} completed successfully in ${res.durationMs}ms: ${res.message}`,
          "success"
        );
      } else {
        showToast(`⚠️ ${job.name} execution finished with warning: ${res.message}`, "warning");
      }
      await loadAll(true);
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Trigger failed";
      showToast(`❌ Failed to trigger ${job.name}: ${msg}`, "error");
    } finally {
      setTriggeringJobId(null);
    }
  };

  // Open parameter modal
  const openParamModal = (job: ScheduledJobSummaryDTO) => {
    setActiveParamJob(job);
    const yesterday = new Date();
    yesterday.setDate(yesterday.getDate() - 1);
    setParamTargetDate(yesterday.toISOString().split("T")[0]);

    const prevMonth = new Date();
    prevMonth.setMonth(prevMonth.getMonth() - 1);
    const y = prevMonth.getFullYear();
    const m = String(prevMonth.getMonth() + 1).padStart(2, "0");
    setParamTargetMonth(`${y}-${m}`);

    setParamTargetId("");
    setParamForce(false);
    setParamModalOpen(true);
  };

  // Submit parameter trigger
  const submitParamTrigger = async () => {
    if (!activeParamJob) return;
    setParamModalOpen(false);

    const body: Record<string, unknown> = {
      force: paramForce,
    };
    if (activeParamJob.jobId === "DAILY_BALANCE_SNAPSHOT" && paramTargetDate) {
      body.targetDate = paramTargetDate;
    }
    if (activeParamJob.jobId === "MONTHLY_EMAIL_DIGEST" && paramTargetMonth) {
      body.targetMonth = paramTargetMonth;
    }
    if (activeParamJob.jobId === "RECURRING_EXECUTION" && paramTargetId) {
      body.targetId = Number(paramTargetId);
    }

    await handleTriggerNow(activeParamJob, body);
  };

  // Toggle job enabled status
  const handleToggleJob = async (job: ScheduledJobSummaryDTO) => {
    try {
      const nextState = !job.enabled;
      await apiFetch(`/api/v1/admin/scheduler/jobs/${job.jobId}/toggle?enabled=${nextState}`, {
        method: "POST",
      });
      showToast(
        `${nextState ? "🟢 Activated" : "⏸️ Paused"} scheduler for: ${job.name}`,
        nextState ? "success" : "info"
      );
      await fetchJobs();
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to toggle job";
      showToast(msg, "error");
    }
  };

  // Clear history
  const handleClearHistory = async () => {
    try {
      await apiFetch("/api/v1/admin/scheduler/history?jobId=ALL", {
        method: "DELETE",
      });
      showToast("Audit history logs cleared successfully", "success");
      setClearConfirmOpen(false);
      await fetchHistory();
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to clear history";
      showToast(msg, "error");
    }
  };

  const copyToClipboard = (text: string, key: string) => {
    navigator.clipboard.writeText(text);
    setCopiedKey(key);
    setTimeout(() => setCopiedKey(null), 2000);
  };

  // Aggregated Stats
  const stats = useMemo(() => {
    const totalJobs = jobs.length;
    const activeJobs = jobs.filter((j) => j.enabled).length;
    const totalRuns = jobs.reduce((acc, j) => acc + (j.totalRuns || 0), 0);
    const successRuns = jobs.reduce((acc, j) => acc + (j.successRuns || 0), 0);
    const successRate = totalRuns > 0 ? Math.round((successRuns / totalRuns) * 100) : 100;
    const avgDuration =
      totalJobs > 0
        ? Math.round(jobs.reduce((acc, j) => acc + (j.averageDurationMs || 0), 0) / totalJobs)
        : 0;

    return { totalJobs, activeJobs, totalRuns, successRate, avgDuration };
  }, [jobs]);

  // Filtered history list
  const filteredHistory = useMemo(() => {
    if (!searchQuery.trim()) return history;
    const q = searchQuery.toLowerCase();
    return history.filter(
      (h) =>
        h.jobName?.toLowerCase().includes(q) ||
        h.jobId?.toLowerCase().includes(q) ||
        h.summary?.toLowerCase().includes(q) ||
        h.triggeredBy?.toLowerCase().includes(q)
    );
  }, [history, searchQuery]);

  return (
    <div className="space-y-8 animate-in fade-in duration-300">
      {/* 1. Header Bar */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 pb-4 border-b border-border/60">
        <div>
          <div className="flex items-center gap-3">
            <div className="p-2.5 rounded-xl bg-gradient-to-tr from-indigo-500/20 via-purple-500/20 to-pink-500/20 border border-indigo-500/30 text-indigo-400">
              <Clock className="w-6 h-6 animate-pulse" />
            </div>
            <div>
              <h1 className="text-2xl font-bold tracking-tight text-foreground flex items-center gap-2">
                Scheduled Jobs Trigger Console
                <span className="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium bg-emerald-500/10 text-emerald-400 border border-emerald-500/20">
                  <span className="w-1.5 h-1.5 rounded-full bg-emerald-400 mr-1.5 animate-ping" />
                  Live Operational
                </span>
              </h1>
              <p className="text-sm text-muted-foreground mt-0.5">
                Centralized monitoring, execution history, duration metrics, and 1-tap manual triggers for all Spring Boot cron schedulers.
              </p>
            </div>
          </div>
        </div>

        <div className="flex items-center gap-3 self-end sm:self-center">
          <div className="flex items-center gap-2 bg-card/60 backdrop-blur border border-border/80 px-3 py-1.5 rounded-lg text-xs text-muted-foreground">
            <Timer className="w-3.5 h-3.5 text-indigo-400" />
            <span>Auto-Refresh:</span>
            <select
              value={autoRefreshInterval}
              onChange={(e) => setAutoRefreshInterval(Number(e.target.value))}
              className="bg-transparent font-medium text-foreground focus:outline-none cursor-pointer"
            >
              <option value="0" className="bg-popover text-popover-foreground">Off</option>
              <option value="5" className="bg-popover text-popover-foreground">5s</option>
              <option value="10" className="bg-popover text-popover-foreground">10s</option>
              <option value="30" className="bg-popover text-popover-foreground">30s</option>
            </select>
          </div>

          <Button
            variant="outline"
            size="sm"
            onClick={() => loadAll()}
            disabled={refreshing}
            className="flex items-center gap-1.5 bg-card/50 hover:bg-card border-border/80"
          >
            <RefreshCw className={cn("w-3.5 h-3.5", refreshing && "animate-spin text-indigo-400")} />
            <span>{refreshing ? "Refreshing..." : "Refresh"}</span>
          </Button>
        </div>
      </div>

      {/* 2. Stat Overview Row */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-5 gap-4">
        <Card className="bg-gradient-to-br from-card/80 via-card/50 to-indigo-950/10 border-border/70 hover:border-indigo-500/40 transition-all shadow-sm">
          <CardContent className="p-5 flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                Total Schedulers
              </p>
              <h3 className="text-2xl font-bold mt-1 text-foreground">{stats.totalJobs}</h3>
              <p className="text-xs text-indigo-400 mt-1 font-medium flex items-center gap-1">
                <Layers className="w-3 h-3" />
                <span>Spring Boot Cron</span>
              </p>
            </div>
            <div className="p-3 rounded-xl bg-indigo-500/10 text-indigo-400 border border-indigo-500/20">
              <Calendar className="w-5 h-5" />
            </div>
          </CardContent>
        </Card>

        <Card className="bg-gradient-to-br from-card/80 via-card/50 to-emerald-950/10 border-border/70 hover:border-emerald-500/40 transition-all shadow-sm">
          <CardContent className="p-5 flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                Active & Running
              </p>
              <h3 className="text-2xl font-bold mt-1 text-foreground">{stats.activeJobs}</h3>
              <p className="text-xs text-emerald-400 mt-1 font-medium flex items-center gap-1">
                <span className="w-1.5 h-1.5 rounded-full bg-emerald-400" />
                <span>Cadence Armed</span>
              </p>
            </div>
            <div className="p-3 rounded-xl bg-emerald-500/10 text-emerald-400 border border-emerald-500/20">
              <Activity className="w-5 h-5" />
            </div>
          </CardContent>
        </Card>

        <Card className="bg-gradient-to-br from-card/80 via-card/50 to-amber-950/10 border-border/70 hover:border-amber-500/40 transition-all shadow-sm">
          <CardContent className="p-5 flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                Total Executions
              </p>
              <h3 className="text-2xl font-bold mt-1 text-foreground">{stats.totalRuns}</h3>
              <p className="text-xs text-amber-400 mt-1 font-medium flex items-center gap-1">
                <Flame className="w-3 h-3" />
                <span>Telemetry Counter</span>
              </p>
            </div>
            <div className="p-3 rounded-xl bg-amber-500/10 text-amber-400 border border-amber-500/20">
              <Sparkles className="w-5 h-5" />
            </div>
          </CardContent>
        </Card>

        <Card className="bg-gradient-to-br from-card/80 via-card/50 to-sky-950/10 border-border/70 hover:border-sky-500/40 transition-all shadow-sm">
          <CardContent className="p-5 flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                Success Reliability
              </p>
              <h3 className="text-2xl font-bold mt-1 text-foreground">{stats.successRate}%</h3>
              <div className="w-24 bg-secondary h-1.5 rounded-full overflow-hidden mt-1.5">
                <div
                  className="bg-emerald-400 h-full rounded-full transition-all duration-500"
                  style={{ width: `${stats.successRate}%` }}
                />
              </div>
            </div>
            <div className="p-3 rounded-xl bg-sky-500/10 text-sky-400 border border-sky-500/20">
              <CheckCircle2 className="w-5 h-5" />
            </div>
          </CardContent>
        </Card>

        <Card className="bg-gradient-to-br from-card/80 via-card/50 to-purple-950/10 border-border/70 hover:border-purple-500/40 transition-all shadow-sm">
          <CardContent className="p-5 flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                Avg Latency
              </p>
              <h3 className="text-2xl font-bold mt-1 text-foreground">{stats.avgDuration} <span className="text-xs font-normal text-muted-foreground">ms</span></h3>
              <p className="text-xs text-purple-400 mt-1 font-medium flex items-center gap-1">
                <Zap className="w-3 h-3" />
                <span>Fast Dispatch</span>
              </p>
            </div>
            <div className="p-3 rounded-xl bg-purple-500/10 text-purple-400 border border-purple-500/20">
              <Timer className="w-5 h-5" />
            </div>
          </CardContent>
        </Card>
      </div>

      {/* 3. Registered Schedulers Cards Grid */}
      <div className="space-y-4">
        <div className="flex items-center justify-between">
          <div>
            <h2 className="text-lg font-semibold text-foreground flex items-center gap-2">
              <SlidersHorizontal className="w-4 h-4 text-indigo-400" />
              Registered Spring Boot Schedulers ({jobs.length})
            </h2>
            <p className="text-xs text-muted-foreground">
              Direct execution triggers bypass wait times for testing, on-demand sync, or emergency data rebuilds.
            </p>
          </div>
        </div>

        {loading ? (
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            {[1, 2, 3, 4].map((i) => (
              <div key={i} className="h-56 rounded-xl border border-border/60 bg-card/40 animate-pulse" />
            ))}
          </div>
        ) : (
          <div className="grid grid-cols-1 md:grid-cols-2 gap-5">
            {jobs.map((job) => {
              const isTriggering = triggeringJobId === job.jobId;
              const isRunning = job.status === "RUNNING" || isTriggering;

              return (
                <Card
                  key={job.jobId}
                  className={cn(
                    "relative overflow-hidden transition-all duration-200 border-border/70 bg-card/60 backdrop-blur",
                    isRunning && "border-indigo-500/60 ring-1 ring-indigo-500/40 shadow-lg",
                    !job.enabled && "opacity-75 bg-card/30"
                  )}
                >
                  {/* Subtle top color gradient bar based on group */}
                  <div
                    className={cn(
                      "h-1 w-full",
                      job.group === "Financial Automation" && "bg-gradient-to-r from-emerald-500 to-teal-500",
                      job.group === "Market Feeds" && "bg-gradient-to-r from-blue-500 to-indigo-500",
                      job.group === "Snapshot & Analytics" && "bg-gradient-to-r from-purple-500 to-pink-500",
                      job.group === "Digest & Notifications" && "bg-gradient-to-r from-amber-500 to-orange-500"
                    )}
                  />

                  <CardContent className="p-5 space-y-4">
                    {/* Header: Title, group tag, enable toggle */}
                    <div className="flex items-start justify-between gap-3">
                      <div className="space-y-1">
                        <div className="flex items-center gap-2 flex-wrap">
                          <h3 className="font-semibold text-base text-foreground flex items-center gap-2">
                            {job.name}
                          </h3>
                          <span className="px-2 py-0.5 rounded-md text-[11px] font-medium bg-secondary text-secondary-foreground border border-border/60">
                            {job.group}
                          </span>
                        </div>
                        <p className="text-xs text-muted-foreground line-clamp-2 leading-relaxed">
                          {job.description}
                        </p>
                      </div>

                      {/* Enable/Disable Toggle */}
                      <button
                        onClick={() => handleToggleJob(job)}
                        title={job.enabled ? "Click to Pause Scheduler" : "Click to Enable Scheduler"}
                        className="text-muted-foreground hover:text-foreground transition-colors p-1"
                      >
                        {job.enabled ? (
                          <ToggleRight className="w-7 h-7 text-emerald-400 hover:text-emerald-300" />
                        ) : (
                          <ToggleLeft className="w-7 h-7 text-muted-foreground hover:text-foreground" />
                        )}
                      </button>
                    </div>

                    {/* Cadence & Cron Pill */}
                    <div className="grid grid-cols-1 sm:grid-cols-2 gap-2 text-xs">
                      <div className="p-2.5 rounded-lg bg-secondary/50 border border-border/50 space-y-1">
                        <span className="text-[10px] uppercase tracking-wider text-muted-foreground font-medium block">
                          Schedule Cadence
                        </span>
                        <div className="font-medium text-foreground flex items-center gap-1.5 truncate">
                          <Clock className="w-3.5 h-3.5 text-indigo-400 shrink-0" />
                          <span className="truncate">{job.humanSchedule}</span>
                        </div>
                      </div>

                      <div className="p-2.5 rounded-lg bg-secondary/50 border border-border/50 space-y-1">
                        <span className="text-[10px] uppercase tracking-wider text-muted-foreground font-medium block">
                          Cron Expression
                        </span>
                        <div className="flex items-center justify-between gap-1">
                          <code className="text-xs font-mono text-indigo-300 truncate">
                            {job.cronExpression}
                          </code>
                          <button
                            onClick={() => copyToClipboard(job.cronExpression, `cron-${job.jobId}`)}
                            className="text-muted-foreground hover:text-foreground transition-colors p-0.5"
                            title="Copy Cron"
                          >
                            {copiedKey === `cron-${job.jobId}` ? (
                              <Check className="w-3 h-3 text-emerald-400" />
                            ) : (
                              <Copy className="w-3 h-3" />
                            )}
                          </button>
                        </div>
                      </div>
                    </div>

                    {/* Next & Last Run Telemetry */}
                    <div className="grid grid-cols-2 gap-2 pt-1 text-xs border-t border-border/40">
                      <div>
                        <span className="text-[10px] text-muted-foreground block">Next Expected Run</span>
                        <span className="font-medium text-foreground truncate block mt-0.5">
                          {job.enabled && job.nextRunTime ? (
                            <span className="text-emerald-400 flex items-center gap-1">
                              <Calendar className="w-3 h-3" />
                              {job.nextRunTime}
                            </span>
                          ) : (
                            <span className="text-muted-foreground italic">Paused / Disabled</span>
                          )}
                        </span>
                      </div>

                      <div>
                        <span className="text-[10px] text-muted-foreground block">Last Execution</span>
                        <div className="flex items-center gap-1.5 mt-0.5">
                          {job.lastStatus === "SUCCESS" && (
                            <span className="px-1.5 py-0.2 rounded text-[10px] bg-emerald-500/10 text-emerald-400 font-semibold border border-emerald-500/20">
                              SUCCESS
                            </span>
                          )}
                          {job.lastStatus === "FAILED" && (
                            <span className="px-1.5 py-0.2 rounded text-[10px] bg-red-500/10 text-red-400 font-semibold border border-red-500/20">
                              FAILED
                            </span>
                          )}
                          {job.lastDurationMs !== undefined && (
                            <span className="text-muted-foreground font-mono">
                              {job.lastDurationMs}ms
                            </span>
                          )}
                          {!job.lastStatus && (
                            <span className="text-muted-foreground italic text-xs">No prior runs</span>
                          )}
                        </div>
                      </div>
                    </div>

                    {/* Last Summary note */}
                    {job.lastSummary && (
                      <div className="p-2 rounded bg-secondary/30 text-[11px] text-muted-foreground border border-border/40 truncate">
                        <span className="font-medium text-foreground">Last result:</span> {job.lastSummary}
                      </div>
                    )}

                    {/* Action Buttons Row */}
                    <div className="flex items-center gap-2 pt-2">
                      <Button
                        size="sm"
                        onClick={() => handleTriggerNow(job)}
                        disabled={isRunning}
                        className={cn(
                          "flex-1 flex items-center justify-center gap-1.5 font-medium shadow-sm transition-all",
                          "bg-indigo-600 hover:bg-indigo-500 text-white"
                        )}
                      >
                        {isRunning ? (
                          <>
                            <RefreshCw className="w-3.5 h-3.5 animate-spin" />
                            <span>Executing Job...</span>
                          </>
                        ) : (
                          <>
                            <Play className="w-3.5 h-3.5 fill-current" />
                            <span>Trigger Now</span>
                          </>
                        )}
                      </Button>

                      {job.supportedParameters && job.supportedParameters.length > 0 && (
                        <Button
                          variant="outline"
                          size="sm"
                          onClick={() => openParamModal(job)}
                          disabled={isRunning}
                          className="flex items-center gap-1 text-xs border-border/70 hover:bg-secondary/70"
                          title="Trigger with custom parameters (date, month, force)"
                        >
                          <Settings2 className="w-3.5 h-3.5" />
                          <span>Options</span>
                        </Button>
                      )}
                    </div>
                  </CardContent>
                </Card>
              );
            })}
          </div>
        )}
      </div>

      {/* 4. Execution History & Duration Audit Table */}
      <Card className="border-border/70 bg-card/60 backdrop-blur shadow-sm">
        <CardHeader className="pb-3 border-b border-border/60">
          <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
            <div>
              <CardTitle className="text-base font-semibold text-foreground flex items-center gap-2">
                <Activity className="w-4 h-4 text-indigo-400" />
                Execution History & Latency Log
              </CardTitle>
              <CardDescription className="text-xs mt-0.5">
                Audit trail detailing trigger origin (Cron vs Admin Manual), execution duration, output summary, and error stacktraces.
              </CardDescription>
            </div>

            <div className="flex items-center gap-2 flex-wrap">
              {/* Job filter dropdown */}
              <select
                value={selectedJobFilter}
                onChange={(e) => setSelectedJobFilter(e.target.value)}
                className="text-xs bg-secondary/80 border border-border/80 rounded-lg px-2.5 py-1.5 text-foreground focus:outline-none"
              >
                <option value="ALL">All Schedulers</option>
                {jobs.map((j) => (
                  <option key={j.jobId} value={j.jobId}>
                    {j.name}
                  </option>
                ))}
              </select>

              {/* Status filter dropdown */}
              <select
                value={selectedStatusFilter}
                onChange={(e) => setSelectedStatusFilter(e.target.value)}
                className="text-xs bg-secondary/80 border border-border/80 rounded-lg px-2.5 py-1.5 text-foreground focus:outline-none"
              >
                <option value="ALL">All Statuses</option>
                <option value="SUCCESS">Success Only</option>
                <option value="FAILED">Failed Only</option>
              </select>

              <Button
                variant="outline"
                size="sm"
                onClick={() => setClearConfirmOpen(true)}
                className="text-xs flex items-center gap-1 text-muted-foreground hover:text-red-400 hover:border-red-500/40"
              >
                <Trash2 className="w-3 h-3" />
                <span>Clear</span>
              </Button>
            </div>
          </div>

          {/* Search bar */}
          <div className="relative mt-3">
            <Search className="w-4 h-4 absolute left-3 top-2.5 text-muted-foreground" />
            <input
              type="text"
              placeholder="Filter history by job, status, or message..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="w-full bg-secondary/40 border border-border/60 rounded-lg pl-9 pr-4 py-1.5 text-xs text-foreground placeholder:text-muted-foreground focus:outline-none focus:border-indigo-500"
            />
          </div>
        </CardHeader>

        <CardContent className="p-0">
          <div className="overflow-x-auto">
            <table className="w-full text-xs text-left">
              <thead className="bg-secondary/40 text-muted-foreground uppercase text-[10px] tracking-wider border-b border-border/50">
                <tr>
                  <th className="py-3 px-4">Job & Type</th>
                  <th className="py-3 px-4">Triggered By</th>
                  <th className="py-3 px-4">Executed At</th>
                  <th className="py-3 px-4">Duration</th>
                  <th className="py-3 px-4">Status</th>
                  <th className="py-3 px-4">Summary</th>
                  <th className="py-3 px-4 text-right">Details</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-border/40">
                {historyLoading ? (
                  <tr>
                    <td colSpan={7} className="py-8 text-center text-muted-foreground">
                      <RefreshCw className="w-5 h-5 animate-spin mx-auto mb-2 text-indigo-400" />
                      Loading execution history...
                    </td>
                  </tr>
                ) : filteredHistory.length === 0 ? (
                  <tr>
                    <td colSpan={7} className="py-8 text-center text-muted-foreground">
                      No matching execution records found.
                    </td>
                  </tr>
                ) : (
                  filteredHistory.map((item) => {
                    const isManual = item.triggeredBy === "ADMIN_MANUAL";
                    const isSuccess = item.status === "SUCCESS";
                    const isFailed = item.status === "FAILED";

                    return (
                      <tr key={item.id} className="hover:bg-secondary/20 transition-colors">
                        <td className="py-3 px-4">
                          <div className="font-medium text-foreground">{item.jobName || item.jobId}</div>
                          <CopyableId value={item.jobId} label="job ID" className="text-[10px]" />
                        </td>

                        <td className="py-3 px-4">
                          {isManual ? (
                            <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-[10px] font-medium bg-indigo-500/10 text-indigo-400 border border-indigo-500/20">
                              <Zap className="w-2.5 h-2.5" />
                              Admin Manual
                            </span>
                          ) : (
                            <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-[10px] font-medium bg-secondary text-secondary-foreground border border-border/60">
                              <Clock className="w-2.5 h-2.5" />
                              Scheduled Cron
                            </span>
                          )}
                        </td>

                        <td className="py-3 px-4 text-muted-foreground whitespace-nowrap">
                          {item.startTime}
                        </td>

                        <td className="py-3 px-4">
                          {item.durationMs !== undefined && item.durationMs !== null ? (
                            <span
                              className={cn(
                                "px-2 py-0.5 rounded font-mono font-medium text-[11px]",
                                item.durationMs < 500 && "bg-emerald-500/10 text-emerald-400 border border-emerald-500/20",
                                item.durationMs >= 500 && item.durationMs < 2000 && "bg-amber-500/10 text-amber-400 border border-amber-500/20",
                                item.durationMs >= 2000 && "bg-purple-500/10 text-purple-400 border border-purple-500/20"
                              )}
                            >
                              {item.durationMs}ms
                            </span>
                          ) : (
                            <span className="text-muted-foreground font-mono">-</span>
                          )}
                        </td>

                        <td className="py-3 px-4">
                          {isSuccess && (
                            <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-[10px] font-semibold bg-emerald-500/10 text-emerald-400 border border-emerald-500/20">
                              <CheckCircle2 className="w-2.5 h-2.5" />
                              SUCCESS
                            </span>
                          )}
                          {isFailed && (
                            <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-[10px] font-semibold bg-red-500/10 text-red-400 border border-red-500/20">
                              <AlertCircle className="w-2.5 h-2.5" />
                              FAILED
                            </span>
                          )}
                          {!isSuccess && !isFailed && (
                            <span className="px-2 py-0.5 rounded-full text-[10px] font-medium bg-secondary text-secondary-foreground">
                              {item.status}
                            </span>
                          )}
                        </td>

                        <td className="py-3 px-4 max-w-xs truncate text-muted-foreground">
                          {item.summary || item.errorMessage || "Completed without summary"}
                        </td>

                        <td className="py-3 px-4 text-right">
                          <Button
                            variant="ghost"
                            size="sm"
                            onClick={() => {
                              setSelectedLog(item);
                              setDetailModalOpen(true);
                            }}
                            className="h-7 px-2 text-xs text-muted-foreground hover:text-foreground"
                          >
                            Inspect
                          </Button>
                        </td>
                      </tr>
                    );
                  })
                )}
              </tbody>
            </table>
          </div>
        </CardContent>
      </Card>

      {/* 5. Custom Parameters Trigger Modal */}
      <Modal
        isOpen={paramModalOpen}
        onClose={() => setParamModalOpen(false)}
        title={`Trigger Options: ${activeParamJob?.name}`}
      >
        <div className="space-y-4 text-sm">
          <p className="text-xs text-muted-foreground">
            Configure optional target parameters for this run. Leave defaults to run normal cycle.
          </p>

          {/* Daily Balance Snapshot Parameter */}
          {activeParamJob?.jobId === "DAILY_BALANCE_SNAPSHOT" && (
            <div className="space-y-1.5">
              <label className="text-xs font-medium text-foreground block">
                Target Snapshot Date (YYYY-MM-DD):
              </label>
              <input
                type="date"
                value={paramTargetDate}
                onChange={(e) => setParamTargetDate(e.target.value)}
                className="w-full bg-secondary/50 border border-border/80 rounded-lg px-3 py-2 text-xs text-foreground focus:outline-none focus:border-indigo-500"
              />
              <span className="text-[11px] text-muted-foreground block">
                Default: yesterday. Change this to rebuild historical snapshots for a specific past date.
              </span>
            </div>
          )}

          {/* Monthly Email Digest Parameter */}
          {activeParamJob?.jobId === "MONTHLY_EMAIL_DIGEST" && (
            <div className="space-y-3">
              <div className="space-y-1.5">
                <label className="text-xs font-medium text-foreground block">
                  Target Period (YYYY-MM):
                </label>
                <input
                  type="month"
                  value={paramTargetMonth}
                  onChange={(e) => setParamTargetMonth(e.target.value)}
                  className="w-full bg-secondary/50 border border-border/80 rounded-lg px-3 py-2 text-xs text-foreground focus:outline-none focus:border-indigo-500"
                />
              </div>

              <div className="flex items-center gap-2 pt-1">
                <input
                  type="checkbox"
                  id="forceLockBypass"
                  checked={paramForce}
                  onChange={(e) => setParamForce(e.target.checked)}
                  className="rounded border-border text-indigo-600 focus:ring-indigo-500"
                />
                <label htmlFor="forceLockBypass" className="text-xs text-foreground cursor-pointer">
                  Force run (bypass distributed Redis idempotency lock)
                </label>
              </div>
            </div>
          )}

          {/* Recurring Rules Parameter */}
          {activeParamJob?.jobId === "RECURRING_EXECUTION" && (
            <div className="space-y-1.5">
              <label className="text-xs font-medium text-foreground block">
                Optional Single Recurring Rule ID:
              </label>
              <input
                type="number"
                placeholder="Leave blank to process all due rules"
                value={paramTargetId}
                onChange={(e) => setParamTargetId(e.target.value)}
                className="w-full bg-secondary/50 border border-border/80 rounded-lg px-3 py-2 text-xs text-foreground placeholder:text-muted-foreground focus:outline-none focus:border-indigo-500"
              />
            </div>
          )}

          {/* Market Feed Parameter */}
          {activeParamJob?.jobId === "MARKET_FEED_PULL" && (
            <div className="flex items-center gap-2 pt-1">
              <input
                type="checkbox"
                id="forceMarketFeed"
                checked={paramForce}
                onChange={(e) => setParamForce(e.target.checked)}
                className="rounded border-border text-indigo-600 focus:ring-indigo-500"
              />
              <label htmlFor="forceMarketFeed" className="text-xs text-foreground cursor-pointer">
                Force fresh API fetch (bypass local rate limits and cache)
              </label>
            </div>
          )}

          <div className="flex justify-end gap-2 pt-4 border-t border-border/50">
            <Button variant="outline" size="sm" onClick={() => setParamModalOpen(false)}>
              Cancel
            </Button>
            <Button
              size="sm"
              onClick={submitParamTrigger}
              className="bg-indigo-600 hover:bg-indigo-500 text-white"
            >
              Execute Now
            </Button>
          </div>
        </div>
      </Modal>

      {/* 6. Execution Detail Modal */}
      <Modal
        isOpen={detailModalOpen}
        onClose={() => setDetailModalOpen(false)}
        title="Execution Audit Details"
      >
        {selectedLog && (
          <div className="space-y-4 text-xs">
            <div className="grid grid-cols-2 gap-3 p-3 rounded-lg bg-secondary/40 border border-border/50">
              <div>
                <span className="text-[10px] text-muted-foreground block">Job Identifier</span>
                <span className="font-semibold text-foreground">{selectedLog.jobName || selectedLog.jobId}</span>
              </div>
              <div>
                <span className="text-[10px] text-muted-foreground block">Execution ID</span>
                <CopyableId value={selectedLog.id} label="execution ID" className="text-[11px] text-foreground" />
              </div>
              <div>
                <span className="text-[10px] text-muted-foreground block">Trigger Mode</span>
                <span className="font-medium text-foreground">{selectedLog.triggeredBy}</span>
              </div>
              <div>
                <span className="text-[10px] text-muted-foreground block">Duration</span>
                <span className="font-mono text-foreground font-semibold">{selectedLog.durationMs ?? 0} ms</span>
              </div>
              <div>
                <span className="text-[10px] text-muted-foreground block">Start Time</span>
                <span className="font-mono text-foreground">{selectedLog.startTime}</span>
              </div>
              <div>
                <span className="text-[10px] text-muted-foreground block">End Time</span>
                <span className="font-mono text-foreground">{selectedLog.endTime || "-"}</span>
              </div>
            </div>

            {selectedLog.summary && (
              <div className="space-y-1">
                <span className="font-semibold text-foreground">Summary</span>
                <p className="p-2.5 rounded bg-secondary/30 text-foreground border border-border/40">
                  {selectedLog.summary}
                </p>
              </div>
            )}

            {selectedLog.errorMessage && (
              <div className="space-y-1">
                <span className="font-semibold text-red-400">Error Details</span>
                <pre className="p-2.5 rounded bg-red-950/40 text-red-300 font-mono text-[11px] border border-red-500/30 overflow-x-auto whitespace-pre-wrap">
                  {selectedLog.errorMessage}
                </pre>
              </div>
            )}

            {selectedLog.metadata && Object.keys(selectedLog.metadata).length > 0 && (
              <div className="space-y-1">
                <div className="flex items-center justify-between">
                  <span className="font-semibold text-foreground">Payload Metadata</span>
                  <button
                    onClick={() => copyToClipboard(JSON.stringify(selectedLog.metadata, null, 2), "meta")}
                    className="text-xs text-muted-foreground hover:text-foreground flex items-center gap-1"
                  >
                    {copiedKey === "meta" ? <Check className="w-3 h-3 text-emerald-400" /> : <Copy className="w-3 h-3" />}
                    <span>Copy JSON</span>
                  </button>
                </div>
                <pre className="p-2.5 rounded bg-secondary/40 text-foreground font-mono text-[11px] border border-border/50 overflow-x-auto">
                  {JSON.stringify(selectedLog.metadata, null, 2)}
                </pre>
              </div>
            )}

            <div className="flex justify-end pt-2">
              <Button size="sm" onClick={() => setDetailModalOpen(false)}>
                Close
              </Button>
            </div>
          </div>
        )}
      </Modal>

      {/* 7. Confirm Clear Dialog */}
      <ConfirmDialog
        isOpen={clearConfirmOpen}
        onClose={() => setClearConfirmOpen(false)}
        onConfirm={handleClearHistory}
        title="Clear Execution History?"
        description="Are you sure you want to clear all in-memory scheduled job execution audit records? This action cannot be undone."
        confirmLabel="Clear History"
      />
    </div>
  );
}
