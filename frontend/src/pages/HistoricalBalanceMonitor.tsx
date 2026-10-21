import { useEffect, useState, useMemo } from "react";
import { Button } from "../components/Button";
import {
  Card,
  CardHeader,
  CardTitle,
  CardContent,
  CardDescription,
} from "../components/Card";
import { DataTable, Column } from "../components/DataTable";
import { SearchBar } from "../components/SearchBar";
import { Input } from "../components/Input";
import { apiFetch } from "../lib/apiClient";
import {
  Database,
  RefreshCw,
  AlertTriangle,
  CheckCircle2,
  XCircle,
  Clock,
  PlayCircle,
  Activity,
  Layers,
  Calendar,
} from "lucide-react";

export interface HistoricalBalanceJobDTO {
  id: number;
  jobType: string;
  pocketId: string;
  startDate?: string;
  endDate?: string;
  status: "PENDING" | "RUNNING" | "COMPLETED" | "FAILED";
  recordsProcessed: number;
  errorMessage?: string;
  startTime?: string;
  endTime?: string;
  durationMs?: number;
  createdAt: string;
}

export interface AdminHistoricalBalanceOverviewDTO {
  totalSnapshots: number;
  staleSnapshots: number;
  activeJobs: number;
  failedJobs: number;
  recentJobs: HistoricalBalanceJobDTO[];
}

export function HistoricalBalanceMonitor() {
  const [overview, setOverview] = useState<AdminHistoricalBalanceOverviewDTO | null>(null);
  const [jobs, setJobs] = useState<HistoricalBalanceJobDTO[]>([]);
  const [loading, setLoading] = useState(false);
  const [rebuilding, setRebuilding] = useState(false);
  const [searchQuery, setSearchQuery] = useState("");
  const [statusFilter, setStatusFilter] = useState<string>("ALL");
  const [error, setError] = useState<string>("");
  const [actionMessage, setActionMessage] = useState<{ type: "success" | "error"; text: string } | null>(null);

  // Manual rebuild form state
  const [targetPocketId, setTargetPocketId] = useState("");
  const [rebuildStartDate, setRebuildStartDate] = useState("");
  const [rebuildEndDate, setRebuildEndDate] = useState("");

  const fetchData = async () => {
    setLoading(true);
    setError("");
    try {
      const [overviewData, jobsData] = await Promise.all([
        apiFetch("/api/v1/admin/historical-balances/overview") as Promise<AdminHistoricalBalanceOverviewDTO>,
        apiFetch("/api/v1/admin/historical-balances/jobs?limit=50") as Promise<HistoricalBalanceJobDTO[]>,
      ]);
      setOverview(overviewData);
      setJobs(jobsData || overviewData.recentJobs || []);
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to load historical balance monitoring data";
      setError(msg);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchData();
  }, []);

  const handleTriggerRebuild = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!targetPocketId.trim()) {
      setActionMessage({ type: "error", text: "Please provide a valid Pocket ID." });
      return;
    }

    setRebuilding(true);
    setActionMessage(null);
    try {
      const payload = {
        pocketId: targetPocketId.trim(),
        startDate: rebuildStartDate || undefined,
        endDate: rebuildEndDate || undefined,
      };

      await apiFetch("/api/v1/admin/historical-balances/rebuild", {
        method: "POST",
        body: payload,
      });

      setActionMessage({
        type: "success",
        text: `Reconstruction task triggered successfully for pocket "${targetPocketId}".`,
      });
      // Clear inputs
      setTargetPocketId("");
      setRebuildStartDate("");
      setRebuildEndDate("");
      // Refresh list
      await fetchData();
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to trigger balance rebuild";
      setActionMessage({ type: "error", text: msg });
    } finally {
      setRebuilding(false);
    }
  };

  const filteredJobs = useMemo(() => {
    return jobs.filter((job) => {
      const matchesSearch =
        !searchQuery ||
        job.pocketId?.toLowerCase().includes(searchQuery.toLowerCase()) ||
        job.jobType?.toLowerCase().includes(searchQuery.toLowerCase()) ||
        job.errorMessage?.toLowerCase().includes(searchQuery.toLowerCase()) ||
        String(job.id).includes(searchQuery);

      const matchesStatus = statusFilter === "ALL" || job.status === statusFilter;

      return matchesSearch && matchesStatus;
    });
  }, [jobs, searchQuery, statusFilter]);

  const columns: Column<HistoricalBalanceJobDTO>[] = [
    {
      key: "id",
      label: "Job ID",
      render: (_val, job) => <span className="font-mono text-xs font-semibold">#{job.id}</span>,
    },
    {
      key: "jobType",
      label: "Type",
      render: (_val, job) => (
        <span className="inline-flex items-center gap-1.5 px-2 py-0.5 rounded text-xs font-medium bg-muted text-muted-foreground">
          <Layers size={12} />
          {job.jobType}
        </span>
      ),
    },
    {
      key: "pocketId",
      label: "Pocket ID",
      render: (_val, job) => (
        <span className="font-mono text-xs text-foreground bg-accent/40 px-2 py-1 rounded">
          {job.pocketId}
        </span>
      ),
    },
    {
      key: "range",
      label: "Effective Range",
      render: (_val, job) => (
        <div className="text-xs text-muted-foreground flex items-center gap-1">
          <Calendar size={12} className="text-muted-foreground/70" />
          <span>{job.startDate || "Genesis"}</span>
          <span className="text-muted-foreground/50">→</span>
          <span>{job.endDate || "Present"}</span>
        </div>
      ),
    },
    {
      key: "status",
      label: "Status",
      render: (_val, job) => {
        switch (job.status) {
          case "COMPLETED":
            return (
              <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-medium bg-emerald-100 text-emerald-800 dark:bg-emerald-950/60 dark:text-emerald-400">
                <CheckCircle2 size={12} />
                Completed
              </span>
            );
          case "RUNNING":
            return (
              <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-medium bg-blue-100 text-blue-800 dark:bg-blue-950/60 dark:text-blue-400">
                <RefreshCw size={12} className="animate-spin" />
                Running
              </span>
            );
          case "PENDING":
            return (
              <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-medium bg-amber-100 text-amber-800 dark:bg-amber-950/60 dark:text-amber-400">
                <Clock size={12} />
                Pending
              </span>
            );
          case "FAILED":
            return (
              <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-medium bg-rose-100 text-rose-800 dark:bg-rose-950/60 dark:text-rose-400">
                <XCircle size={12} />
                Failed
              </span>
            );
          default:
            return <span className="text-xs font-mono">{job.status}</span>;
        }
      },
    },
    {
      key: "recordsProcessed",
      label: "Processed",
      render: (_val, job) => (
        <span className="text-xs font-mono font-medium">
          {job.recordsProcessed ?? 0} recs
        </span>
      ),
    },
    {
      key: "durationMs",
      label: "Duration",
      render: (_val, job) => {
        if (job.durationMs == null) return <span className="text-xs text-muted-foreground">—</span>;
        if (job.durationMs < 1000) return <span className="text-xs font-mono">{job.durationMs}ms</span>;
        return <span className="text-xs font-mono">{(job.durationMs / 1000).toFixed(2)}s</span>;
      },
    },
    {
      key: "createdAt",
      label: "Created At",
      render: (_val, job) => (
        <span className="text-xs text-muted-foreground">
          {job.createdAt ? new Date(job.createdAt).toLocaleString() : "—"}
        </span>
      ),
    },
    {
      key: "errorMessage",
      label: "Message",
      render: (_val, job) =>
        job.errorMessage ? (
          <span className="text-xs text-rose-600 dark:text-rose-400 font-mono truncate max-w-[200px] block" title={job.errorMessage}>
            {job.errorMessage}
          </span>
        ) : (
          <span className="text-xs text-muted-foreground">—</span>
        ),
    },
  ];

  return (
    <div className="space-y-6 p-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-foreground flex items-center gap-2">
            <Database className="text-primary" size={24} />
            Historical Balance Monitor
          </h1>
          <p className="text-sm text-muted-foreground mt-1">
            Supervise daily end-of-day balance snapshots, stale flags, and trigger manual ledger reconstructions.
          </p>
        </div>
        <Button
          variant="outline"
          onClick={fetchData}
          disabled={loading}
          className="flex items-center gap-2"
        >
          <RefreshCw size={14} className={loading ? "animate-spin" : ""} />
          Refresh Status
        </Button>
      </div>

      {error && (
        <div className="p-4 rounded-lg bg-rose-50 border border-rose-200 text-rose-800 dark:bg-rose-950/40 dark:border-rose-900 dark:text-rose-300 text-sm flex items-center gap-2">
          <AlertTriangle size={18} />
          <span>{error}</span>
        </div>
      )}

      {/* KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <Card>
          <CardHeader className="flex flex-row items-center justify-between pb-2 space-y-0">
            <CardTitle className="text-sm font-medium text-muted-foreground">
              Total Snapshots
            </CardTitle>
            <Database className="h-4 w-4 text-primary" />
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold text-foreground">
              {overview?.totalSnapshots?.toLocaleString() ?? "—"}
            </div>
            <p className="text-xs text-muted-foreground mt-1">
              Active ledger checkpoints in database
            </p>
          </CardContent>
        </Card>

        <Card className={overview && overview.staleSnapshots > 0 ? "border-amber-300 dark:border-amber-800" : ""}>
          <CardHeader className="flex flex-row items-center justify-between pb-2 space-y-0">
            <CardTitle className="text-sm font-medium text-muted-foreground">
              Stale Snapshots
            </CardTitle>
            <AlertTriangle
              className={
                overview && overview.staleSnapshots > 0
                  ? "h-4 w-4 text-amber-500 animate-pulse"
                  : "h-4 w-4 text-muted-foreground"
              }
            />
          </CardHeader>
          <CardContent>
            <div
              className={`text-2xl font-bold ${
                overview && overview.staleSnapshots > 0
                  ? "text-amber-600 dark:text-amber-400"
                  : "text-foreground"
              }`}
            >
              {overview?.staleSnapshots?.toLocaleString() ?? "—"}
            </div>
            <p className="text-xs text-muted-foreground mt-1">
              Flagged for recomputation after mutations
            </p>
          </CardContent>
        </Card>

        <Card>
          <CardHeader className="flex flex-row items-center justify-between pb-2 space-y-0">
            <CardTitle className="text-sm font-medium text-muted-foreground">
              Active Reconstruction Jobs
            </CardTitle>
            <Activity className="h-4 w-4 text-blue-500" />
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold text-foreground">
              {overview?.activeJobs?.toLocaleString() ?? "—"}
            </div>
            <p className="text-xs text-muted-foreground mt-1">
              Currently pending or processing
            </p>
          </CardContent>
        </Card>

        <Card className={overview && overview.failedJobs > 0 ? "border-rose-300 dark:border-rose-800" : ""}>
          <CardHeader className="flex flex-row items-center justify-between pb-2 space-y-0">
            <CardTitle className="text-sm font-medium text-muted-foreground">
              Failed Reconstruction Jobs
            </CardTitle>
            <XCircle
              className={
                overview && overview.failedJobs > 0
                  ? "h-4 w-4 text-rose-500"
                  : "h-4 w-4 text-muted-foreground"
              }
            />
          </CardHeader>
          <CardContent>
            <div
              className={`text-2xl font-bold ${
                overview && overview.failedJobs > 0
                  ? "text-rose-600 dark:text-rose-400"
                  : "text-foreground"
              }`}
            >
              {overview?.failedJobs?.toLocaleString() ?? "—"}
            </div>
            <p className="text-xs text-muted-foreground mt-1">
              Requires administrative review
            </p>
          </CardContent>
        </Card>
      </div>

      {/* Action Card: Trigger Manual Rebuild */}
      <Card>
        <CardHeader>
          <CardTitle className="text-base font-semibold flex items-center gap-2">
            <PlayCircle size={18} className="text-primary" />
            Trigger Pocket Balance Reconstruction
          </CardTitle>
          <CardDescription>
            Forces recalculation and atomic persistence of daily balance snapshots for an individual pocket from authoritative transactions, transfers, and opening balances.
          </CardDescription>
        </CardHeader>
        <CardContent>
          <form onSubmit={handleTriggerRebuild} className="space-y-4">
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
              <div>
                <label className="block text-xs font-medium text-foreground mb-1">
                  Pocket ID <span className="text-rose-500">*</span>
                </label>
                <Input
                  placeholder="e.g. pocket-101 or UUID"
                  value={targetPocketId}
                  onChange={(e) => setTargetPocketId(e.target.value)}
                  disabled={rebuilding}
                  required
                />
              </div>
              <div>
                <label className="block text-xs font-medium text-foreground mb-1">
                  Start Date (Optional)
                </label>
                <Input
                  type="date"
                  value={rebuildStartDate}
                  onChange={(e) => setRebuildStartDate(e.target.value)}
                  disabled={rebuilding}
                />
              </div>
              <div>
                <label className="block text-xs font-medium text-foreground mb-1">
                  End Date (Optional)
                </label>
                <Input
                  type="date"
                  value={rebuildEndDate}
                  onChange={(e) => setRebuildEndDate(e.target.value)}
                  disabled={rebuilding}
                />
              </div>
            </div>

            <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-3 pt-2">
              <p className="text-xs text-muted-foreground">
                Leaving dates blank recalculates from the pocket's earliest financial checkpoint through today.
              </p>
              <Button type="submit" disabled={rebuilding || !targetPocketId.trim()} className="gap-2">
                {rebuilding ? <RefreshCw size={14} className="animate-spin" /> : <PlayCircle size={14} />}
                {rebuilding ? "Reconstructing..." : "Reconstruct Snapshots"}
              </Button>
            </div>

            {actionMessage && (
              <div
                className={`p-3 rounded-md text-xs flex items-center gap-2 ${
                  actionMessage.type === "success"
                    ? "bg-emerald-50 text-emerald-800 border border-emerald-200 dark:bg-emerald-950/40 dark:border-emerald-900 dark:text-emerald-300"
                    : "bg-rose-50 text-rose-800 border border-rose-200 dark:bg-rose-950/40 dark:border-rose-900 dark:text-rose-300"
                }`}
              >
                {actionMessage.type === "success" ? <CheckCircle2 size={16} /> : <AlertTriangle size={16} />}
                <span>{actionMessage.text}</span>
              </div>
            )}
          </form>
        </CardContent>
      </Card>

      {/* Reconstruction Jobs Log */}
      <Card>
        <CardHeader className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
          <div>
            <CardTitle className="text-base font-semibold">
              Reconstruction Job History
            </CardTitle>
            <CardDescription>
              Chronological log of scheduled snapshot creation and triggered balance recomputation runs.
            </CardDescription>
          </div>
          <div className="flex items-center gap-2 flex-wrap">
            <SearchBar
              value={searchQuery}
              onChange={setSearchQuery}
              placeholder="Filter by pocket or job..."
              className="w-48 sm:w-64"
            />
            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="h-9 px-3 rounded-md border border-input bg-background text-xs ring-offset-background focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
            >
              <option value="ALL">All Statuses</option>
              <option value="COMPLETED">Completed</option>
              <option value="RUNNING">Running</option>
              <option value="PENDING">Pending</option>
              <option value="FAILED">Failed</option>
            </select>
          </div>
        </CardHeader>
        <CardContent>
          <DataTable
            columns={columns}
            data={filteredJobs}
            isLoading={loading}
          />
        </CardContent>
      </Card>
    </div>
  );
}
