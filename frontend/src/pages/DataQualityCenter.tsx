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
import { CopyableId } from "../components/CopyButton";
import { SearchBar } from "../components/SearchBar";
import { Modal } from "../components/Modal";
import { apiFetch } from "../lib/apiClient";
import {
  ShieldCheck,
  RefreshCw,
  AlertTriangle,
  CheckCircle2,
  XCircle,
  Clock,
  PlayCircle,
  Activity,
  Layers,
  Database,
  Eye,
  SlidersHorizontal,
  Check,
  Ban,
  Radio,
  FileText,
} from "lucide-react";

export interface DataQualityIssueDTO {
  id: number;
  issueCode: string;
  severity: "CRITICAL" | "HIGH" | "MEDIUM" | "LOW" | "INFO";
  status: "OPEN" | "ACKNOWLEDGED" | "RESOLVED" | "DISMISSED";
  scopeType: "USER" | "POCKET" | "SYSTEM";
  scopeId?: number;
  userId?: number;
  resourceType?: string;
  resourceId?: string;
  deduplicationKey: string;
  title: string;
  description: string;
  details?: string;
  firstDetectedAt: string;
  lastDetectedAt: string;
  resolvedAt?: string;
  createTime: string;
  events?: DataQualityIssueEventDTO[];
}

export interface DataQualityIssueEventDTO {
  id: number;
  issueId: number;
  actorId?: string;
  action: string;
  previousStatus?: string;
  newStatus?: string;
  note?: string;
  createTime: string;
}

export interface DataQualitySummaryDTO {
  openCount: number;
  criticalCount: number;
  highCount: number;
  mediumCount: number;
  lowCount: number;
  infoCount: number;
  resolvedCount: number;
  lastCheckAt?: string;
  topIssues?: DataQualityIssueDTO[];
}

export interface DataQualityCheckRunDTO {
  id: number;
  checkCode: string;
  scopeType: string;
  scopeId?: number;
  status: "RUNNING" | "SUCCESS" | "FAILED";
  startedAt: string;
  finishedAt?: string;
  findingsCount: number;
  errorSummary?: string;
  triggeredBy?: string;
  durationMs?: number;
}

export interface ExternalDataHealthDTO {
  providerName: string;
  category: string;
  status: "FRESH" | "STALE" | "WARNING" | "EMPTY";
  lastSuccessfulIngestion?: string;
  latestEffectiveDate?: string;
  thresholdHours: number;
  actualAgeHours: number;
  recordCount: number;
  notes?: string;
}

export function DataQualityCenter() {
  const [activeTab, setActiveTab] = useState<"overview" | "issues" | "runs" | "health">("overview");
  const [summary, setSummary] = useState<DataQualitySummaryDTO | null>(null);
  const [issues, setIssues] = useState<DataQualityIssueDTO[]>([]);
  const [totalIssues, setTotalIssues] = useState(0);
  const [runs, setRuns] = useState<DataQualityCheckRunDTO[]>([]);
  const [externalHealth, setExternalHealth] = useState<ExternalDataHealthDTO[]>([]);
  const [loading, setLoading] = useState(false);
  const [actionLoading, setActionLoading] = useState(false);

  // Filters
  const [searchQuery, setSearchQuery] = useState("");
  const [severityFilter, setSeverityFilter] = useState("ALL");
  const [statusFilter, setStatusFilter] = useState("ALL");
  const [scopeFilter, setScopeFilter] = useState("ALL");
  const [currentPage, setCurrentPage] = useState(1);
  const pageSize = 15;

  // Selected Issue Modal
  const [selectedIssue, setSelectedIssue] = useState<DataQualityIssueDTO | null>(null);
  const [actionNote, setActionNote] = useState("");

  // Check Run Trigger Modal
  const [isRunModalOpen, setIsRunModalOpen] = useState(false);
  const [selectedCheckCode, setSelectedCheckCode] = useState("ALL");
  const [selectedScopeType, setSelectedScopeType] = useState("SYSTEM");

  const [notification, setNotification] = useState<{ type: "success" | "error"; text: string } | null>(null);

  const showNotification = (type: "success" | "error", text: string) => {
    setNotification({ type, text });
    setTimeout(() => setNotification(null), 4000);
  };

  const loadSummary = async () => {
    try {
      const res = (await apiFetch("/api/v1/admin/data-quality/summary")) as DataQualitySummaryDTO;
      if (res) {
        setSummary(res);
      }
    } catch (err: unknown) {
      console.error("Failed to load quality summary:", err);
    }
  };

  const loadIssues = async () => {
    setLoading(true);
    try {
      const params = new URLSearchParams({
        page: currentPage.toString(),
        size: pageSize.toString(),
      });
      if (severityFilter !== "ALL") params.append("severity", severityFilter);
      if (statusFilter !== "ALL") params.append("status", statusFilter);
      if (scopeFilter !== "ALL") params.append("scopeType", scopeFilter);
      if (searchQuery.trim()) params.append("query", searchQuery.trim());

      const res = (await apiFetch(`/api/v1/admin/data-quality/issues?${params.toString()}`)) as {
        records?: DataQualityIssueDTO[];
        total?: number;
      };
      if (res) {
        setIssues(res.records || []);
        setTotalIssues(res.total || 0);
      }
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to load quality issues";
      showNotification("error", msg);
    } finally {
      setLoading(false);
    }
  };

  const loadRuns = async () => {
    try {
      const res = (await apiFetch("/api/v1/admin/data-quality/check-runs?page=1&size=20")) as {
        records?: DataQualityCheckRunDTO[];
      };
      if (res) {
        setRuns(res.records || []);
      }
    } catch (err: unknown) {
      console.error("Failed to load check runs:", err);
    }
  };

  const loadHealth = async () => {
    try {
      const res = (await apiFetch("/api/v1/admin/data-quality/external-data-health")) as ExternalDataHealthDTO[];
      if (res) {
        setExternalHealth(res || []);
      }
    } catch (err: unknown) {
      console.error("Failed to load external data health:", err);
    }
  };

  const refreshAll = () => {
    loadSummary();
    loadIssues();
    loadRuns();
    loadHealth();
  };

  useEffect(() => {
    refreshAll();
  }, []);

  useEffect(() => {
    loadIssues();
  }, [currentPage, severityFilter, statusFilter, scopeFilter, searchQuery]);

  const handleInspectIssue = async (issueId: number) => {
    try {
      const res = (await apiFetch(`/api/v1/admin/data-quality/issues/${issueId}`)) as DataQualityIssueDTO;
      if (res) {
        setSelectedIssue(res);
        setActionNote("");
      }
    } catch (err: unknown) {
      showNotification("error", "Failed to retrieve issue details");
    }
  };

  const handleIssueAction = async (action: "acknowledge" | "resolve" | "dismiss") => {
    if (!selectedIssue) return;
    setActionLoading(true);
    try {
      const res = (await apiFetch(`/api/v1/admin/data-quality/issues/${selectedIssue.id}/${action}`, {
        method: "POST",
        body: { note: actionNote || undefined },
      })) as DataQualityIssueDTO;
      if (res) {
        setSelectedIssue(res);
        showNotification("success", `Issue marked as ${action.toUpperCase()}`);
        loadIssues();
        loadSummary();
      }
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : `Failed to ${action} issue`;
      showNotification("error", msg);
    } finally {
      setActionLoading(false);
    }
  };

  const handleTriggerCheck = async () => {
    setActionLoading(true);
    try {
      const res = (await apiFetch(`/api/v1/admin/data-quality/checks/${selectedCheckCode}/run`, {
        method: "POST",
        body: { scopeType: selectedScopeType },
      })) as DataQualityCheckRunDTO;
      if (res) {
        showNotification(
          "success",
          `Check run completed with status: ${res.status} (${res.findingsCount} findings)`
        );
        setIsRunModalOpen(false);
        refreshAll();
      }
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to trigger check run";
      showNotification("error", msg);
    } finally {
      setActionLoading(false);
    }
  };

  const issueColumns: Column<DataQualityIssueDTO>[] = [
    {
      key: "severity",
      label: "Severity",
      render: (_val, row) => {
        const colors: Record<string, string> = {
          CRITICAL: "bg-red-500/15 text-red-500 border-red-500/30",
          HIGH: "bg-orange-500/15 text-orange-500 border-orange-500/30",
          MEDIUM: "bg-amber-500/15 text-amber-500 border-amber-500/30",
          LOW: "bg-blue-500/15 text-blue-500 border-blue-500/30",
          INFO: "bg-zinc-500/15 text-zinc-400 border-zinc-500/30",
        };
        return (
          <span
            className={`inline-flex items-center px-2 py-0.5 rounded text-xs font-semibold border ${
              colors[row.severity] || colors.INFO
            }`}
          >
            {row.severity}
          </span>
        );
      },
    },
    {
      key: "issueCode",
      label: "Issue Code",
      render: (_val, row) => (
        <CopyableId value={row.issueCode} label="issue code" />
      ),
    },
    {
      key: "title",
      label: "Title & Resource",
      render: (_val, row) => (
        <div>
          <div className="font-medium text-foreground text-sm">{row.title}</div>
          <div className="text-xs text-muted-foreground truncate max-w-sm">
            {row.description}
          </div>
          {row.resourceType && (
            <div className="text-[11px] text-muted-foreground/80 mt-0.5 flex items-center gap-1 flex-wrap">
              <span>
                Ref: <span className="font-mono text-primary/80">{row.resourceType}</span>
              </span>
              {row.resourceId ? (
                <CopyableId value={row.resourceId} prefix="#" label="resource ID" className="text-[11px]" />
              ) : (
                <span>#N/A</span>
              )}
            </div>
          )}
        </div>
      ),
    },
    {
      key: "scopeType",
      label: "Scope",
      render: (_val, row) => (
        <span className="text-xs px-2 py-0.5 rounded bg-muted text-muted-foreground font-mono">
          {row.scopeType} {row.scopeId ? `#${row.scopeId}` : ""}
        </span>
      ),
    },
    {
      key: "status",
      label: "Status",
      render: (_val, row) => {
        const statusColors: Record<string, string> = {
          OPEN: "bg-amber-500/15 text-amber-500 border-amber-500/30",
          ACKNOWLEDGED: "bg-blue-500/15 text-blue-400 border-blue-500/30",
          RESOLVED: "bg-emerald-500/15 text-emerald-400 border-emerald-500/30",
          DISMISSED: "bg-zinc-500/15 text-zinc-400 border-zinc-500/30",
        };
        return (
          <span
            className={`inline-flex items-center px-2 py-0.5 rounded text-xs font-semibold border ${
              statusColors[row.status] || statusColors.OPEN
            }`}
          >
            {row.status}
          </span>
        );
      },
    },
    {
      key: "lastDetectedAt",
      label: "Last Detected",
      render: (_val, row) => (
        <span className="text-xs text-muted-foreground whitespace-nowrap">
          {new Date(row.lastDetectedAt).toLocaleString()}
        </span>
      ),
    },
    {
      key: "actions",
      label: "Actions",
      render: (_val, row) => (
        <Button
          variant="outline"
          size="sm"
          onClick={() => handleInspectIssue(row.id)}
          className="h-7 px-2 text-xs flex items-center gap-1"
        >
          <Eye className="w-3.5 h-3.5" />
          Inspect
        </Button>
      ),
    },
  ];

  const checkRunColumns: Column<DataQualityCheckRunDTO>[] = [
    {
      key: "checkCode",
      label: "Check Code",
      render: (_val, row) => <span className="font-mono text-xs font-semibold">{row.checkCode}</span>,
    },
    {
      key: "scopeType",
      label: "Scope",
      render: (_val, row) => (
        <span className="text-xs text-muted-foreground">
          {row.scopeType} {row.scopeId ? `(${row.scopeId})` : ""}
        </span>
      ),
    },
    {
      key: "status",
      label: "Status",
      render: (_val, row) => {
        const isSuccess = row.status === "SUCCESS";
        return (
          <span
            className={`inline-flex items-center gap-1 px-2 py-0.5 rounded text-xs font-semibold border ${
              isSuccess
                ? "bg-emerald-500/15 text-emerald-400 border-emerald-500/30"
                : "bg-red-500/15 text-red-500 border-red-500/30"
            }`}
          >
            {isSuccess ? <CheckCircle2 className="w-3 h-3" /> : <XCircle className="w-3 h-3" />}
            {row.status}
          </span>
        );
      },
    },
    {
      key: "findingsCount",
      label: "Findings",
      render: (_val, row) => (
        <span
          className={`font-semibold text-xs ${
            row.findingsCount > 0 ? "text-amber-400" : "text-muted-foreground"
          }`}
        >
          {row.findingsCount} issue(s)
        </span>
      ),
    },
    {
      key: "durationMs",
      label: "Duration",
      render: (_val, row) => (
        <span className="text-xs text-muted-foreground">
          {row.durationMs != null ? `${row.durationMs}ms` : "In progress"}
        </span>
      ),
    },
    {
      key: "startedAt",
      label: "Started At",
      render: (_val, row) => (
        <span className="text-xs text-muted-foreground whitespace-nowrap">
          {new Date(row.startedAt).toLocaleString()}
        </span>
      ),
    },
    {
      key: "triggeredBy",
      label: "Triggered By",
      render: (_val, row) => <span className="text-xs text-muted-foreground">{row.triggeredBy || "SYSTEM"}</span>,
    },
  ];

  return (
    <div className="space-y-6">
      {/* Top Banner */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-foreground flex items-center gap-2">
            <ShieldCheck className="w-7 h-7 text-primary" />
            Financial Data Quality Center
          </h1>
          <p className="text-sm text-muted-foreground">
            Continuous auditing, balance reconciliation, historical snapshot verification, and background health telemetry.
          </p>
        </div>

        <div className="flex items-center gap-2">
          <Button
            variant="outline"
            size="sm"
            onClick={refreshAll}
            className="flex items-center gap-1.5"
          >
            <RefreshCw className="w-4 h-4" />
            Refresh
          </Button>

          <Button
            size="sm"
            onClick={() => setIsRunModalOpen(true)}
            className="flex items-center gap-1.5"
          >
            <PlayCircle className="w-4 h-4" />
            Run Quality Check
          </Button>
        </div>
      </div>

      {notification && (
        <div
          className={`p-3 rounded-lg border text-sm flex items-center gap-2 ${
            notification.type === "success"
              ? "bg-emerald-500/10 border-emerald-500/20 text-emerald-400"
              : "bg-red-500/10 border-red-500/20 text-red-400"
          }`}
        >
          {notification.type === "success" ? (
            <CheckCircle2 className="w-4 h-4" />
          ) : (
            <AlertTriangle className="w-4 h-4" />
          )}
          <span>{notification.text}</span>
        </div>
      )}

      {/* Tabs */}
      <div className="flex border-b border-border space-x-2">
        <button
          onClick={() => setActiveTab("overview")}
          className={`pb-2.5 px-3 font-medium text-sm border-b-2 transition-colors ${
            activeTab === "overview"
              ? "border-primary text-primary"
              : "border-transparent text-muted-foreground hover:text-foreground"
          }`}
        >
          System Overview
        </button>
        <button
          onClick={() => setActiveTab("issues")}
          className={`pb-2.5 px-3 font-medium text-sm border-b-2 transition-colors flex items-center gap-1.5 ${
            activeTab === "issues"
              ? "border-primary text-primary"
              : "border-transparent text-muted-foreground hover:text-foreground"
          }`}
        >
          Quality Issues
          {summary && summary.openCount > 0 && (
            <span className="bg-amber-500/20 text-amber-500 text-xs px-1.5 py-0.2 rounded-full font-bold">
              {summary.openCount}
            </span>
          )}
        </button>
        <button
          onClick={() => setActiveTab("runs")}
          className={`pb-2.5 px-3 font-medium text-sm border-b-2 transition-colors ${
            activeTab === "runs"
              ? "border-primary text-primary"
              : "border-transparent text-muted-foreground hover:text-foreground"
          }`}
        >
          Check Runs ({runs.length})
        </button>
        <button
          onClick={() => setActiveTab("health")}
          className={`pb-2.5 px-3 font-medium text-sm border-b-2 transition-colors flex items-center gap-1.5 ${
            activeTab === "health"
              ? "border-primary text-primary"
              : "border-transparent text-muted-foreground hover:text-foreground"
          }`}
        >
          External Feeds & Freshness
          {externalHealth.some((h) => h.status === "STALE") && (
            <span className="w-2 h-2 rounded-full bg-red-500 animate-pulse" />
          )}
        </button>
      </div>

      {/* TAB 1: OVERVIEW */}
      {activeTab === "overview" && (
        <div className="space-y-6">
          {/* KPI Cards */}
          <div className="grid grid-cols-2 md:grid-cols-4 lg:grid-cols-6 gap-3">
            <Card className="border-border">
              <CardContent className="p-4">
                <div className="text-xs text-muted-foreground font-medium">Unresolved Issues</div>
                <div className="text-2xl font-bold text-foreground mt-1">
                  {summary ? summary.openCount : 0}
                </div>
                <div className="text-[11px] text-muted-foreground mt-1">Awaiting review</div>
              </CardContent>
            </Card>

            <Card className="border-red-500/30 bg-red-500/5">
              <CardContent className="p-4">
                <div className="text-xs text-red-500 font-semibold">Critical</div>
                <div className="text-2xl font-bold text-red-500 mt-1">
                  {summary ? summary.criticalCount : 0}
                </div>
                <div className="text-[11px] text-red-400/80 mt-1">Immediate integrity risk</div>
              </CardContent>
            </Card>

            <Card className="border-orange-500/30 bg-orange-500/5">
              <CardContent className="p-4">
                <div className="text-xs text-orange-500 font-semibold">High Priority</div>
                <div className="text-2xl font-bold text-orange-500 mt-1">
                  {summary ? summary.highCount : 0}
                </div>
                <div className="text-[11px] text-orange-400/80 mt-1">Balance & job defects</div>
              </CardContent>
            </Card>

            <Card className="border-amber-500/30 bg-amber-500/5">
              <CardContent className="p-4">
                <div className="text-xs text-amber-500 font-semibold">Medium</div>
                <div className="text-2xl font-bold text-amber-500 mt-1">
                  {summary ? summary.mediumCount : 0}
                </div>
                <div className="text-[11px] text-amber-400/80 mt-1">Duplicates & stale sync</div>
              </CardContent>
            </Card>

            <Card className="border-blue-500/30 bg-blue-500/5">
              <CardContent className="p-4">
                <div className="text-xs text-blue-500 font-semibold">Low & Info</div>
                <div className="text-2xl font-bold text-blue-500 mt-1">
                  {summary ? summary.lowCount + summary.infoCount : 0}
                </div>
                <div className="text-[11px] text-blue-400/80 mt-1">Uncategorized & minor</div>
              </CardContent>
            </Card>

            <Card className="border-emerald-500/30 bg-emerald-500/5">
              <CardContent className="p-4">
                <div className="text-xs text-emerald-500 font-semibold">Resolved</div>
                <div className="text-2xl font-bold text-emerald-500 mt-1">
                  {summary ? summary.resolvedCount : 0}
                </div>
                <div className="text-[11px] text-emerald-400/80 mt-1">Successfully cleared</div>
              </CardContent>
            </Card>
          </div>

          {/* Quick Check Trigger Panel */}
          <Card className="border-border">
            <CardHeader className="pb-3">
              <CardTitle className="text-base flex items-center gap-2">
                <PlayCircle className="w-5 h-5 text-primary" />
                Deterministic Quality Audit Modules
              </CardTitle>
              <CardDescription>
                Execute isolated on-demand checks across financial records and infrastructure.
              </CardDescription>
            </CardHeader>
            <CardContent>
              <div className="grid grid-cols-1 md:grid-cols-3 gap-3">
                <div className="p-3 border border-border rounded-lg flex items-center justify-between">
                  <div>
                    <div className="font-semibold text-sm">Transaction Integrity</div>
                    <div className="text-xs text-muted-foreground">Duplicates & categorization</div>
                  </div>
                  <Button
                    size="sm"
                    variant="outline"
                    onClick={() => {
                      setSelectedCheckCode("TRANSACTION_QUALITY");
                      handleTriggerCheck();
                    }}
                    disabled={actionLoading}
                  >
                    Run
                  </Button>
                </div>

                <div className="p-3 border border-border rounded-lg flex items-center justify-between">
                  <div>
                    <div className="font-semibold text-sm">Balance Reconciliation</div>
                    <div className="text-xs text-muted-foreground">Independent recalculation</div>
                  </div>
                  <Button
                    size="sm"
                    variant="outline"
                    onClick={() => {
                      setSelectedCheckCode("BALANCE_RECONCILIATION");
                      handleTriggerCheck();
                    }}
                    disabled={actionLoading}
                  >
                    Run
                  </Button>
                </div>

                <div className="p-3 border border-border rounded-lg flex items-center justify-between">
                  <div>
                    <div className="font-semibold text-sm">Snapshot & Job Health</div>
                    <div className="text-xs text-muted-foreground">Historical snapshots & schedulers</div>
                  </div>
                  <Button
                    size="sm"
                    variant="outline"
                    onClick={() => {
                      setSelectedCheckCode("SNAPSHOT_INTEGRITY");
                      handleTriggerCheck();
                    }}
                    disabled={actionLoading}
                  >
                    Run
                  </Button>
                </div>
              </div>
            </CardContent>
          </Card>

          {/* Top Active Findings */}
          <Card className="border-border">
            <CardHeader>
              <div className="flex items-center justify-between">
                <div>
                  <CardTitle className="text-base flex items-center gap-2">
                    <AlertTriangle className="w-5 h-5 text-amber-500" />
                    Top Active Integrity Findings
                  </CardTitle>
                  <CardDescription>Highest priority items requiring administrative investigation.</CardDescription>
                </div>
                <Button variant="ghost" size="sm" onClick={() => setActiveTab("issues")}>
                  View All Issues →
                </Button>
              </div>
            </CardHeader>
            <CardContent>
              {summary && summary.topIssues && summary.topIssues.length > 0 ? (
                <div className="space-y-3">
                  {summary.topIssues.map((issue) => (
                    <div
                      key={issue.id}
                      className="p-3.5 rounded-lg border border-border flex items-start justify-between gap-4 bg-muted/20"
                    >
                      <div className="space-y-1">
                        <div className="flex items-center gap-2">
                          <span
                            className={`text-[10px] font-bold px-1.5 py-0.5 rounded border ${
                              issue.severity === "CRITICAL"
                                ? "bg-red-500/10 text-red-500 border-red-500/30"
                                : issue.severity === "HIGH"
                                ? "bg-orange-500/10 text-orange-500 border-orange-500/30"
                                : "bg-amber-500/10 text-amber-500 border-amber-500/30"
                            }`}
                          >
                            {issue.severity}
                          </span>
                          <span className="font-semibold text-sm text-foreground">{issue.title}</span>
                          <span className="text-xs font-mono text-muted-foreground">({issue.issueCode})</span>
                        </div>
                        <p className="text-xs text-muted-foreground">{issue.description}</p>
                        <div className="text-[11px] text-muted-foreground flex items-center gap-3 mt-1">
                          <span>Scope: {issue.scopeType} {issue.scopeId ? `#${issue.scopeId}` : ""}</span>
                          <span>Last seen: {new Date(issue.lastDetectedAt).toLocaleString()}</span>
                        </div>
                      </div>

                      <Button
                        size="sm"
                        variant="outline"
                        onClick={() => handleInspectIssue(issue.id)}
                        className="text-xs h-8 whitespace-nowrap"
                      >
                        Inspect
                      </Button>
                    </div>
                  ))}
                </div>
              ) : (
                <div className="text-center py-8 text-muted-foreground text-sm">
                  <CheckCircle2 className="w-10 h-10 text-emerald-500 mx-auto mb-2 opacity-80" />
                  No open critical or high priority issues detected across the system.
                </div>
              )}
            </CardContent>
          </Card>
        </div>
      )}

      {/* TAB 2: ISSUES REGISTRY */}
      {activeTab === "issues" && (
        <div className="space-y-4">
          {/* Filter Bar */}
          <div className="flex flex-col md:flex-row gap-3 items-stretch md:items-center justify-between bg-card p-3 rounded-lg border border-border">
            <div className="w-full md:w-72">
              <SearchBar
                value={searchQuery}
                onChange={setSearchQuery}
                placeholder="Search issues, resources, codes..."
              />
            </div>

            <div className="flex flex-wrap items-center gap-2">
              <select
                value={severityFilter}
                onChange={(e) => setSeverityFilter(e.target.value)}
                className="bg-background border border-border text-foreground text-xs rounded-md px-2.5 py-1.5"
              >
                <option value="ALL">All Severities</option>
                <option value="CRITICAL">Critical</option>
                <option value="HIGH">High</option>
                <option value="MEDIUM">Medium</option>
                <option value="LOW">Low</option>
                <option value="INFO">Info</option>
              </select>

              <select
                value={statusFilter}
                onChange={(e) => setStatusFilter(e.target.value)}
                className="bg-background border border-border text-foreground text-xs rounded-md px-2.5 py-1.5"
              >
                <option value="ALL">All Statuses</option>
                <option value="OPEN">Open</option>
                <option value="ACKNOWLEDGED">Acknowledged</option>
                <option value="RESOLVED">Resolved</option>
                <option value="DISMISSED">Dismissed</option>
              </select>

              <select
                value={scopeFilter}
                onChange={(e) => setScopeFilter(e.target.value)}
                className="bg-background border border-border text-foreground text-xs rounded-md px-2.5 py-1.5"
              >
                <option value="ALL">All Scopes</option>
                <option value="USER">User Scoped</option>
                <option value="POCKET">Pocket Scoped</option>
                <option value="SYSTEM">System Scoped</option>
              </select>
            </div>
          </div>

          {/* Table */}
          <DataTable
            data={issues}
            columns={issueColumns}
            isLoading={loading}
          />
        </div>
      )}

      {/* TAB 3: CHECK RUNS */}
      {activeTab === "runs" && (
        <div className="space-y-4">
          <DataTable
            data={runs}
            columns={checkRunColumns}
            isLoading={loading}
          />
        </div>
      )}

      {/* TAB 4: EXTERNAL DATA HEALTH */}
      {activeTab === "health" && (
        <div className="space-y-4">
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            {externalHealth.map((health, idx) => {
              const isStale = health.status === "STALE";
              const isWarning = health.status === "WARNING";
              const isFresh = health.status === "FRESH";

              return (
                <Card
                  key={idx}
                  className={`border ${
                    isStale
                      ? "border-red-500/40 bg-red-500/5"
                      : isWarning
                      ? "border-amber-500/40 bg-amber-500/5"
                      : "border-border"
                  }`}
                >
                  <CardHeader className="pb-2">
                    <div className="flex items-center justify-between">
                      <CardTitle className="text-base font-semibold">{health.providerName}</CardTitle>
                      <span
                        className={`text-xs px-2 py-0.5 rounded font-bold border ${
                          isFresh
                            ? "bg-emerald-500/15 text-emerald-400 border-emerald-500/30"
                            : isWarning
                            ? "bg-amber-500/15 text-amber-500 border-amber-500/30"
                            : isStale
                            ? "bg-red-500/15 text-red-500 border-red-500/30"
                            : "bg-zinc-500/15 text-zinc-400 border-zinc-500/30"
                        }`}
                      >
                        {health.status}
                      </span>
                    </div>
                    <CardDescription className="text-xs">{health.category}</CardDescription>
                  </CardHeader>
                  <CardContent className="space-y-2 text-xs">
                    <div className="flex justify-between py-1 border-b border-border/40">
                      <span className="text-muted-foreground">Latest Effective Date</span>
                      <span className="font-mono font-medium">{health.latestEffectiveDate || "N/A"}</span>
                    </div>
                    <div className="flex justify-between py-1 border-b border-border/40">
                      <span className="text-muted-foreground">Last Successful Ingestion</span>
                      <span>
                        {health.lastSuccessfulIngestion
                          ? new Date(health.lastSuccessfulIngestion).toLocaleString()
                          : "Never"}
                      </span>
                    </div>
                    <div className="flex justify-between py-1 border-b border-border/40">
                      <span className="text-muted-foreground">Freshness Threshold</span>
                      <span>{health.thresholdHours} hours</span>
                    </div>
                    <div className="flex justify-between py-1 border-b border-border/40">
                      <span className="text-muted-foreground">Observed Data Age</span>
                      <span
                        className={`font-semibold ${
                          health.actualAgeHours > health.thresholdHours ? "text-red-500" : "text-foreground"
                        }`}
                      >
                        {health.actualAgeHours} hours
                      </span>
                    </div>
                    <div className="flex justify-between py-1 border-b border-border/40">
                      <span className="text-muted-foreground">Recorded Ingestions</span>
                      <span>{health.recordCount.toLocaleString()} records</span>
                    </div>
                    <div className="pt-2 text-muted-foreground italic">{health.notes}</div>
                  </CardContent>
                </Card>
              );
            })}
          </div>
        </div>
      )}

      {/* ISSUE DETAIL MODAL */}
      {selectedIssue && (
        <Modal
          isOpen={!!selectedIssue}
          onClose={() => setSelectedIssue(null)}
          title={`Issue Details: ${selectedIssue.title}`}
          size="lg"
        >
          <div className="space-y-5">
            {/* Header badges */}
            <div className="flex flex-wrap items-center gap-2">
              <span className="px-2 py-0.5 rounded text-xs font-bold bg-muted border border-border">
                {selectedIssue.issueCode}
              </span>
              <span
                className={`px-2 py-0.5 rounded text-xs font-bold border ${
                  selectedIssue.severity === "CRITICAL"
                    ? "bg-red-500/15 text-red-500 border-red-500/30"
                    : selectedIssue.severity === "HIGH"
                    ? "bg-orange-500/15 text-orange-500 border-orange-500/30"
                    : "bg-amber-500/15 text-amber-500 border-amber-500/30"
                }`}
              >
                {selectedIssue.severity}
              </span>
              <span className="px-2 py-0.5 rounded text-xs font-bold bg-muted text-foreground border border-border">
                STATUS: {selectedIssue.status}
              </span>
            </div>

            {/* Description & Impact */}
            <div>
              <div className="text-xs text-muted-foreground font-semibold mb-1">Observation & Impact</div>
              <p className="text-sm bg-muted/30 p-3 rounded-md border border-border text-foreground">
                {selectedIssue.description}
              </p>
            </div>

            {/* Structured details */}
            {selectedIssue.details && (
              <div>
                <div className="text-xs text-muted-foreground font-semibold mb-1">Diagnostic Payloads</div>
                <pre className="text-xs font-mono bg-zinc-950 text-zinc-300 p-3 rounded-md border border-zinc-800 overflow-x-auto max-h-48">
                  {(() => {
                    try {
                      return JSON.stringify(JSON.parse(selectedIssue.details), null, 2);
                    } catch (_) {
                      return selectedIssue.details;
                    }
                  })()}
                </pre>
              </div>
            )}

            {/* Timestamps */}
            <div className="grid grid-cols-2 gap-2 text-xs text-muted-foreground border-y border-border py-2.5">
              <div>First Detected: {new Date(selectedIssue.firstDetectedAt).toLocaleString()}</div>
              <div>Last Seen: {new Date(selectedIssue.lastDetectedAt).toLocaleString()}</div>
              {selectedIssue.resolvedAt && (
                <div className="text-emerald-500">
                  Resolved At: {new Date(selectedIssue.resolvedAt).toLocaleString()}
                </div>
              )}
            </div>

            {/* Lifecycle Action Panel */}
            <div className="space-y-3 bg-muted/20 p-3 rounded-lg border border-border">
              <div className="text-xs font-semibold text-foreground">Audit Action & Remediation Note</div>
              <input
                type="text"
                placeholder="Optional operational note / explanation for resolution..."
                value={actionNote}
                onChange={(e) => setActionNote(e.target.value)}
                className="w-full bg-background border border-border text-foreground text-xs rounded-md px-3 py-2"
              />

              <div className="flex flex-wrap items-center gap-2 pt-1">
                {selectedIssue.status === "OPEN" && (
                  <Button
                    size="sm"
                    variant="outline"
                    onClick={() => handleIssueAction("acknowledge")}
                    disabled={actionLoading}
                    className="text-xs flex items-center gap-1"
                  >
                    <Check className="w-3.5 h-3.5" />
                    Acknowledge
                  </Button>
                )}

                {selectedIssue.status !== "RESOLVED" && (
                  <Button
                    size="sm"
                    onClick={() => handleIssueAction("resolve")}
                    disabled={actionLoading}
                    className="text-xs bg-emerald-600 hover:bg-emerald-700 text-white flex items-center gap-1"
                  >
                    <CheckCircle2 className="w-3.5 h-3.5" />
                    Mark Resolved
                  </Button>
                )}

                {selectedIssue.status !== "DISMISSED" && (
                  <Button
                    size="sm"
                    variant="outline"
                    onClick={() => handleIssueAction("dismiss")}
                    disabled={actionLoading}
                    className="text-xs text-muted-foreground hover:text-red-400 flex items-center gap-1"
                  >
                    <Ban className="w-3.5 h-3.5" />
                    Dismiss Issue
                  </Button>
                )}
              </div>
            </div>

            {/* Audit History Timeline */}
            {selectedIssue.events && selectedIssue.events.length > 0 && (
              <div>
                <div className="text-xs font-semibold text-muted-foreground mb-2 flex items-center gap-1.5">
                  <Clock className="w-3.5 h-3.5" />
                  Lifecycle Event Audit Trail
                </div>
                <div className="space-y-2 max-h-40 overflow-y-auto pr-1">
                  {selectedIssue.events.map((ev) => (
                    <div
                      key={ev.id}
                      className="text-xs border-l-2 border-primary/50 pl-3 py-1 flex justify-between items-start"
                    >
                      <div>
                        <span className="font-semibold text-foreground">{ev.action}</span>
                        {ev.actorId && <span className="text-muted-foreground"> by {ev.actorId}</span>}
                        {ev.note && <p className="text-muted-foreground mt-0.5 italic">{ev.note}</p>}
                      </div>
                      <span className="text-[11px] text-muted-foreground whitespace-nowrap">
                        {new Date(ev.createTime).toLocaleTimeString()}
                      </span>
                    </div>
                  ))}
                </div>
              </div>
            )}
          </div>
        </Modal>
      )}

      {/* TRIGGER CHECK RUN MODAL */}
      {isRunModalOpen && (
        <Modal
          isOpen={isRunModalOpen}
          onClose={() => setIsRunModalOpen(false)}
          title="Execute Quality Audit Check"
          size="md"
        >
          <div className="space-y-4">
            <div>
              <label className="text-xs font-semibold text-muted-foreground block mb-1">
                Select Quality Check Module
              </label>
              <select
                value={selectedCheckCode}
                onChange={(e) => setSelectedCheckCode(e.target.value)}
                className="w-full bg-background border border-border text-foreground text-sm rounded-md p-2"
              >
                <option value="ALL">All System Checks (Comprehensive)</option>
                <option value="TRANSACTION_QUALITY">Transaction Quality (Duplicates & Fields)</option>
                <option value="BALANCE_RECONCILIATION">Balance Reconciliation (Ledger vs Stored)</option>
                <option value="SNAPSHOT_INTEGRITY">Historical Snapshot Integrity</option>
                <option value="BACKGROUND_JOB_HEALTH">Background Job Telemetry</option>
                <option value="EXTERNAL_DATA_FRESHNESS">External Data Freshness (FX & Prices)</option>
                <option value="OFFLINE_SYNC_HEALTH">Offline Sync Health & Backlog</option>
              </select>
            </div>

            <div>
              <label className="text-xs font-semibold text-muted-foreground block mb-1">Scope</label>
              <select
                value={selectedScopeType}
                onChange={(e) => setSelectedScopeType(e.target.value)}
                className="w-full bg-background border border-border text-foreground text-sm rounded-md p-2"
              >
                <option value="SYSTEM">System-Wide</option>
                <option value="USER">All User Accounts</option>
              </select>
            </div>

            <div className="p-3 bg-muted/30 border border-border rounded text-xs text-muted-foreground">
              Checks are non-destructive and strictly read-only with persistent findings recording. Balances and transactions are never automatically modified.
            </div>

            <div className="flex justify-end gap-2 pt-2">
              <Button variant="outline" size="sm" onClick={() => setIsRunModalOpen(false)}>
                Cancel
              </Button>
              <Button size="sm" onClick={handleTriggerCheck} disabled={actionLoading}>
                {actionLoading ? "Executing Check..." : "Start Check Now"}
              </Button>
            </div>
          </div>
        </Modal>
      )}
    </div>
  );
}
