import { useCallback, useEffect, useRef, useState } from "react";
import { Button } from "../components/Button";
import { Card, CardContent } from "../components/Card";
import { CopyableId } from "../components/CopyButton";
import { SearchBar } from "../components/SearchBar";
import { Modal } from "../components/Modal";
import { apiFetch } from "../lib/apiClient";
import {
  ShieldAlert,
  RefreshCw,
  AlertTriangle,
  CheckCircle2,
  Eye,
  Clock,
  ArrowUpCircle,
  ThumbsUp,
  ShieldX,
  RotateCcw,
  ChevronLeft,
  ChevronRight,
  Info,
} from "lucide-react";

type ReviewStatus = "PENDING" | "CONFIRMED_FRAUD" | "FALSE_POSITIVE" | "ESCALATED";
type RiskLevel = "LOW" | "MEDIUM" | "HIGH";
type ReviewAction = "confirm-fraud" | "false-positive" | "escalate" | "reopen";

export interface FraudSignalDTO {
  code: string;
  points: number;
  message?: string;
}

export interface FraudAlertEventDTO {
  id: number;
  alertId: number;
  actorId?: string;
  action: string;
  previousStatus?: string;
  newStatus?: string;
  note?: string;
  createTime: string;
}

export interface FraudAlertDTO {
  id: number;
  userId: number;
  clientAlertId: string;
  transactionRef?: string;
  title: string;
  amount: number;
  riskLevel: RiskLevel;
  riskScore: number;
  signals?: FraudSignalDTO[];
  reasons?: string[];
  detectedAt: string;
  reviewStatus: ReviewStatus;
  reviewedBy?: string;
  reviewedAt?: string;
  reviewNote?: string;
  createTime: string;
  events?: FraudAlertEventDTO[];
}

export interface FraudReviewSummaryDTO {
  pendingCount: number;
  pendingHighCount: number;
  pendingMediumCount: number;
  pendingLowCount: number;
  escalatedCount: number;
  confirmedFraudCount: number;
  falsePositiveCount: number;
  falsePositiveRatePct?: number | null;
  oldestPendingAt?: string | null;
}

const API_BASE = "/api/v1/admin/fraud-review";
const PAGE_SIZE = 20;
const MAX_NOTE = 500;

const LEVEL_STYLES: Record<RiskLevel, string> = {
  HIGH: "bg-red-500/15 text-red-500 border-red-500/30",
  MEDIUM: "bg-amber-500/15 text-amber-500 border-amber-500/30",
  LOW: "bg-blue-500/15 text-blue-400 border-blue-500/30",
};

const STATUS_STYLES: Record<ReviewStatus, string> = {
  PENDING: "bg-amber-500/15 text-amber-500 border-amber-500/30",
  ESCALATED: "bg-purple-500/15 text-purple-400 border-purple-500/30",
  CONFIRMED_FRAUD: "bg-red-500/15 text-red-500 border-red-500/30",
  FALSE_POSITIVE: "bg-emerald-500/15 text-emerald-400 border-emerald-500/30",
};

const STATUS_LABELS: Record<ReviewStatus, string> = {
  PENDING: "Pending",
  ESCALATED: "Escalated",
  CONFIRMED_FRAUD: "Confirmed fraud",
  FALSE_POSITIVE: "False positive",
};

const SIGNAL_LABELS: Record<string, string> = {
  AMOUNT_OUTLIER: "Amount outlier",
  VELOCITY_BURST: "Rapid-fire burst",
  ODD_HOUR: "Unusual hour",
  NEW_MERCHANT: "Unfamiliar merchant",
};

const EVENT_LABELS: Record<string, string> = {
  RECEIVED: "Received from device",
  CONFIRM_FRAUD: "Confirmed as fraud",
  MARK_FALSE_POSITIVE: "Marked false positive",
  ESCALATE: "Escalated",
  REOPEN: "Reopened",
};

/** Mirrors the backend state machine so the UI never offers an action the API would refuse. */
function allowedActions(status: ReviewStatus): Record<ReviewAction, boolean> {
  return {
    "confirm-fraud": status !== "CONFIRMED_FRAUD",
    "false-positive": status !== "FALSE_POSITIVE",
    escalate: status === "PENDING",
    reopen: status !== "PENDING",
  };
}

function formatAmount(value: number): string {
  return Number(value).toLocaleString("id-ID", { maximumFractionDigits: 2 });
}

function formatAge(iso?: string | null): string {
  if (!iso) return "—";
  const ms = Date.now() - new Date(iso).getTime();
  if (Number.isNaN(ms) || ms < 0) return "just now";
  const hours = Math.floor(ms / 3_600_000);
  if (hours < 1) return `${Math.max(1, Math.floor(ms / 60_000))} min`;
  if (hours < 48) return `${hours} h`;
  return `${Math.floor(hours / 24)} d`;
}

function LevelBadge({ level }: { level: RiskLevel }) {
  return (
    <span
      className={`inline-flex items-center px-2 py-0.5 rounded text-xs font-semibold border ${
        LEVEL_STYLES[level] ?? LEVEL_STYLES.LOW
      }`}
    >
      {level}
    </span>
  );
}

function StatusBadge({ status }: { status: ReviewStatus }) {
  return (
    <span
      className={`inline-flex items-center px-2 py-0.5 rounded text-xs font-semibold border whitespace-nowrap ${
        STATUS_STYLES[status] ?? STATUS_STYLES.PENDING
      }`}
    >
      {STATUS_LABELS[status] ?? status}
    </span>
  );
}

/** Horizontal 0–100 gauge with the detector's MEDIUM (30) and HIGH (60) thresholds marked. */
function ScoreGauge({ score }: { score: number }) {
  const clamped = Math.max(0, Math.min(100, score));
  return (
    <div className="space-y-1" aria-label={`Risk score ${clamped} out of 100`}>
      <div className="relative h-3 rounded-full overflow-hidden bg-gradient-to-r from-blue-500/40 via-amber-500/50 to-red-500/60">
        <div
          className="absolute top-0 bottom-0 w-1 bg-foreground shadow"
          style={{ left: `calc(${clamped}% - 2px)` }}
        />
        <div className="absolute top-0 bottom-0 w-px bg-background/70" style={{ left: "30%" }} />
        <div className="absolute top-0 bottom-0 w-px bg-background/70" style={{ left: "60%" }} />
      </div>
      <div className="relative h-3 text-[10px] text-muted-foreground">
        <span className="absolute left-0">0</span>
        <span className="absolute -translate-x-1/2" style={{ left: "30%" }}>
          30 medium
        </span>
        <span className="absolute -translate-x-1/2" style={{ left: "60%" }}>
          60 high
        </span>
        <span className="absolute right-0">100</span>
      </div>
    </div>
  );
}

function ScoreBreakdown({ alert }: { alert: FraudAlertDTO }) {
  const signals = alert.signals ?? [];
  if (signals.length === 0) {
    return (
      <p className="text-xs text-muted-foreground bg-muted/30 border border-border rounded-md p-3">
        This alert was raised by an app version that did not report a per-signal breakdown. Only the
        total score and the reasons below are available.
      </p>
    );
  }
  const attributed = signals.reduce((sum, s) => sum + s.points, 0);
  const capped = attributed > alert.riskScore;
  const unattributed = Math.max(0, alert.riskScore - attributed);

  return (
    <div className="space-y-2">
      {signals.map((s, idx) => (
        <div key={`${s.code}-${idx}`} className="space-y-0.5">
          <div className="flex items-center justify-between text-xs">
            <span className="font-semibold text-foreground">
              {SIGNAL_LABELS[s.code] ?? s.code.replace(/_/g, " ").toLowerCase()}
            </span>
            <span className="font-mono text-muted-foreground">+{s.points}</span>
          </div>
          <div className="h-1.5 rounded bg-muted overflow-hidden">
            <div className="h-full bg-primary/70" style={{ width: `${Math.min(100, s.points)}%` }} />
          </div>
          {s.message && <div className="text-[11px] text-muted-foreground">{s.message}</div>}
        </div>
      ))}
      {unattributed > 0 && (
        <div className="flex items-center justify-between text-xs text-muted-foreground">
          <span>Other / unattributed</span>
          <span className="font-mono">+{unattributed}</span>
        </div>
      )}
      <div className="flex items-center justify-between text-xs font-semibold border-t border-border pt-1.5">
        <span>Total score</span>
        <span className="font-mono">
          {alert.riskScore}
          {capped && <span className="font-normal text-muted-foreground"> (sum {attributed}, capped at 100)</span>}
        </span>
      </div>
    </div>
  );
}

export function BehavioralFraudReviewCenter() {
  const [summary, setSummary] = useState<FraudReviewSummaryDTO | null>(null);
  const [alerts, setAlerts] = useState<FraudAlertDTO[]>([]);
  const [total, setTotal] = useState(0);
  const [loading, setLoading] = useState(false);
  const [actionLoading, setActionLoading] = useState(false);

  // Filters
  const [searchInput, setSearchInput] = useState("");
  const [searchQuery, setSearchQuery] = useState("");
  const [statusFilter, setStatusFilter] = useState("ACTIVE");
  const [levelFilter, setLevelFilter] = useState("ALL");
  const [minScore, setMinScore] = useState("");
  const [sort, setSort] = useState("risk");
  const [page, setPage] = useState(1);

  // Detail
  const [selected, setSelected] = useState<FraudAlertDTO | null>(null);
  const [note, setNote] = useState("");

  const [notification, setNotification] = useState<{ type: "success" | "error"; text: string } | null>(
    null,
  );
  const notificationTimer = useRef<number | null>(null);
  const requestSeq = useRef(0);

  const showNotification = useCallback((type: "success" | "error", text: string) => {
    setNotification({ type, text });
    if (notificationTimer.current) window.clearTimeout(notificationTimer.current);
    notificationTimer.current = window.setTimeout(() => setNotification(null), 4000);
  }, []);

  useEffect(() => {
    return () => {
      if (notificationTimer.current) window.clearTimeout(notificationTimer.current);
    };
  }, []);

  // Debounce free-text search so we don't fire a request per keystroke.
  useEffect(() => {
    const handle = window.setTimeout(() => {
      setSearchQuery(searchInput.trim());
      setPage(1);
    }, 300);
    return () => window.clearTimeout(handle);
  }, [searchInput]);

  const loadSummary = useCallback(async () => {
    try {
      const res = (await apiFetch(`${API_BASE}/summary`)) as FraudReviewSummaryDTO;
      if (res) setSummary(res);
    } catch (err: unknown) {
      console.error("Failed to load fraud review summary:", err);
    }
  }, []);

  const loadAlerts = useCallback(async () => {
    const seq = ++requestSeq.current;
    setLoading(true);
    try {
      const params = new URLSearchParams({
        page: String(page),
        size: String(PAGE_SIZE),
        sort,
      });
      if (statusFilter !== "ALL") params.append("reviewStatus", statusFilter);
      if (levelFilter !== "ALL") params.append("riskLevel", levelFilter);
      const min = Number(minScore);
      if (minScore.trim() !== "" && Number.isFinite(min)) params.append("minScore", String(min));
      if (searchQuery) params.append("query", searchQuery);

      const res = (await apiFetch(`${API_BASE}/alerts?${params.toString()}`)) as {
        records?: FraudAlertDTO[];
        total?: number;
      };
      // Ignore responses from superseded requests (fast filter changes).
      if (seq !== requestSeq.current) return;
      setAlerts(res?.records ?? []);
      setTotal(res?.total ?? 0);
    } catch (err: unknown) {
      if (seq !== requestSeq.current) return;
      showNotification("error", err instanceof Error ? err.message : "Failed to load fraud alerts");
    } finally {
      if (seq === requestSeq.current) setLoading(false);
    }
  }, [page, sort, statusFilter, levelFilter, minScore, searchQuery, showNotification]);

  useEffect(() => {
    loadAlerts();
  }, [loadAlerts]);

  useEffect(() => {
    loadSummary();
  }, [loadSummary]);

  const refreshAll = () => {
    loadSummary();
    loadAlerts();
  };

  const resetPageAnd = <T,>(setter: (v: T) => void) => (value: T) => {
    setter(value);
    setPage(1);
  };

  const openAlert = async (alertId: number) => {
    try {
      const res = (await apiFetch(`${API_BASE}/alerts/${alertId}`)) as FraudAlertDTO;
      if (res) {
        setSelected(res);
        setNote("");
      }
    } catch (err: unknown) {
      showNotification("error", err instanceof Error ? err.message : "Failed to load alert details");
    }
  };

  const submitReview = async (action: ReviewAction) => {
    if (!selected) return;
    const trimmed = note.trim();
    if (!trimmed) {
      showNotification("error", "A review note is required for every decision.");
      return;
    }
    setActionLoading(true);
    try {
      const res = (await apiFetch(`${API_BASE}/alerts/${selected.id}/${action}`, {
        method: "POST",
        body: { note: trimmed },
      })) as FraudAlertDTO;
      if (res) {
        setSelected(res);
        setNote("");
        showNotification("success", `Alert marked ${STATUS_LABELS[res.reviewStatus] ?? res.reviewStatus}`);
        refreshAll();
      }
    } catch (err: unknown) {
      showNotification("error", err instanceof Error ? err.message : "Failed to record decision");
    } finally {
      setActionLoading(false);
    }
  };

  const totalPages = Math.max(1, Math.ceil(total / PAGE_SIZE));
  const firstRow = total === 0 ? 0 : (page - 1) * PAGE_SIZE + 1;
  const lastRow = Math.min(page * PAGE_SIZE, total);
  const actions = selected ? allowedActions(selected.reviewStatus) : null;
  const noteReady = note.trim().length > 0;

  const kpis: { label: string; value: string; hint: string; tone: string }[] = [
    {
      label: "Awaiting review",
      value: String(summary?.pendingCount ?? 0),
      hint: `Oldest: ${formatAge(summary?.oldestPendingAt)}`,
      tone: "border-border",
    },
    {
      label: "High-risk in queue",
      value: String(summary?.pendingHighCount ?? 0),
      hint: `${summary?.pendingMediumCount ?? 0} medium · ${summary?.pendingLowCount ?? 0} low`,
      tone: "border-red-500/30 bg-red-500/5",
    },
    {
      label: "Escalated",
      value: String(summary?.escalatedCount ?? 0),
      hint: "Second opinion needed",
      tone: "border-purple-500/30 bg-purple-500/5",
    },
    {
      label: "Confirmed fraud",
      value: String(summary?.confirmedFraudCount ?? 0),
      hint: "Reviewer-verified",
      tone: "border-orange-500/30 bg-orange-500/5",
    },
    {
      label: "False positives",
      value: String(summary?.falsePositiveCount ?? 0),
      hint:
        summary?.falsePositiveRatePct != null
          ? `${summary.falsePositiveRatePct}% of decided alerts`
          : "No decisions yet",
      tone: "border-emerald-500/30 bg-emerald-500/5",
    },
  ];

  const selectClass =
    "bg-background border border-border text-foreground text-xs rounded-md px-2.5 py-1.5";

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-foreground flex items-center gap-2">
            <ShieldAlert className="w-7 h-7 text-primary" />
            Behavioral Fraud Review Center
          </h1>
          <p className="text-sm text-muted-foreground">
            Review spending alerts raised on users&apos; devices, inspect the risk-score breakdown, and
            record a verdict.
          </p>
        </div>
        <Button
          id="fraud-review-refresh"
          variant="outline"
          size="sm"
          onClick={refreshAll}
          className="flex items-center gap-1.5"
        >
          <RefreshCw className="w-4 h-4" />
          Refresh
        </Button>
      </div>

      <div className="flex items-start gap-2 text-xs text-muted-foreground bg-muted/30 border border-border rounded-lg p-3">
        <Info className="w-4 h-4 mt-0.5 shrink-0" />
        <span>
          Verdicts are advisory records only. They never move money, block or suspend an account, or
          change any ledger entry. The user&apos;s device receives the verdict on its next sync and
          decides how to present it. Devices upload only the score, signal breakdown, amount and
          transaction reference — never transaction history.
        </span>
      </div>

      {notification && (
        <div
          role="status"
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

      {/* KPIs */}
      <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-5 gap-3">
        {kpis.map((k) => (
          <Card key={k.label} className={k.tone}>
            <CardContent className="p-4">
              <div className="text-xs text-muted-foreground font-medium">{k.label}</div>
              <div className="text-2xl font-bold text-foreground mt-1">{k.value}</div>
              <div className="text-[11px] text-muted-foreground mt-1">{k.hint}</div>
            </CardContent>
          </Card>
        ))}
      </div>

      {/* Filters */}
      <div className="flex flex-col lg:flex-row gap-3 items-stretch lg:items-center justify-between bg-card p-3 rounded-lg border border-border">
        <div className="w-full lg:w-72">
          <SearchBar
            value={searchInput}
            onChange={setSearchInput}
            placeholder="Search merchant, transaction ref, alert ID..."
          />
        </div>
        <div className="flex flex-wrap items-center gap-2">
          <select
            id="fraud-status-filter"
            aria-label="Review status"
            value={statusFilter}
            onChange={(e) => resetPageAnd(setStatusFilter)(e.target.value)}
            className={selectClass}
          >
            <option value="ACTIVE">Active queue (pending + escalated)</option>
            <option value="PENDING">Pending</option>
            <option value="ESCALATED">Escalated</option>
            <option value="CONFIRMED_FRAUD">Confirmed fraud</option>
            <option value="FALSE_POSITIVE">False positive</option>
            <option value="ALL">All statuses</option>
          </select>
          <select
            id="fraud-level-filter"
            aria-label="Risk level"
            value={levelFilter}
            onChange={(e) => resetPageAnd(setLevelFilter)(e.target.value)}
            className={selectClass}
          >
            <option value="ALL">All risk levels</option>
            <option value="HIGH">High</option>
            <option value="MEDIUM">Medium</option>
            <option value="LOW">Low</option>
          </select>
          <input
            id="fraud-min-score"
            aria-label="Minimum score"
            type="number"
            min={0}
            max={100}
            inputMode="numeric"
            placeholder="Min score"
            value={minScore}
            onChange={(e) => resetPageAnd(setMinScore)(e.target.value)}
            className={`${selectClass} w-24`}
          />
          <select
            id="fraud-sort"
            aria-label="Sort order"
            value={sort}
            onChange={(e) => resetPageAnd(setSort)(e.target.value)}
            className={selectClass}
          >
            <option value="risk">Riskiest first</option>
            <option value="recent">Most recent first</option>
          </select>
        </div>
      </div>

      {/* Table */}
      <div className="border border-border rounded-lg overflow-hidden bg-card">
        <div className="overflow-x-auto">
          <table className="w-full text-sm">
            <thead className="bg-muted border-b border-border">
              <tr className="text-left text-xs font-semibold text-foreground">
                <th className="px-4 py-3">Risk</th>
                <th className="px-4 py-3">Alert</th>
                <th className="px-4 py-3">User</th>
                <th className="px-4 py-3 text-right">Amount</th>
                <th className="px-4 py-3">Status</th>
                <th className="px-4 py-3">Detected</th>
                <th className="px-4 py-3 text-center">Action</th>
              </tr>
            </thead>
            <tbody>
              {loading && alerts.length === 0 ? (
                <tr>
                  <td colSpan={7} className="px-4 py-10 text-center text-muted-foreground">
                    Loading…
                  </td>
                </tr>
              ) : alerts.length === 0 ? (
                <tr>
                  <td colSpan={7} className="px-4 py-10 text-center text-muted-foreground">
                    <CheckCircle2 className="w-9 h-9 text-emerald-500 mx-auto mb-2 opacity-80" />
                    No alerts match the current filters.
                  </td>
                </tr>
              ) : (
                alerts.map((a) => (
                  <tr
                    key={a.id}
                    className={`border-b border-border hover:bg-accent/5 transition-colors ${
                      loading ? "opacity-60" : ""
                    }`}
                  >
                    <td className="px-4 py-3 whitespace-nowrap">
                      <div className="flex items-center gap-2">
                        <LevelBadge level={a.riskLevel} />
                        <span className="font-mono font-bold text-foreground">{a.riskScore}</span>
                      </div>
                    </td>
                    <td className="px-4 py-3 max-w-xs">
                      <div className="font-medium text-foreground truncate">{a.title}</div>
                      {a.reasons && a.reasons.length > 0 && (
                        <div className="text-xs text-muted-foreground truncate">{a.reasons[0]}</div>
                      )}
                      {a.transactionRef && (
                        <div className="text-[11px] text-muted-foreground/80 flex items-center gap-1">
                          Ref
                          <CopyableId
                            value={a.transactionRef}
                            label="transaction reference"
                            className="text-[11px]"
                          />
                        </div>
                      )}
                    </td>
                    <td className="px-4 py-3 whitespace-nowrap text-xs font-mono text-muted-foreground">
                      #{a.userId}
                    </td>
                    <td className="px-4 py-3 text-right font-mono whitespace-nowrap">
                      {formatAmount(a.amount)}
                    </td>
                    <td className="px-4 py-3">
                      <StatusBadge status={a.reviewStatus} />
                    </td>
                    <td className="px-4 py-3 whitespace-nowrap text-xs text-muted-foreground">
                      {new Date(a.detectedAt).toLocaleString()}
                      <div className="text-[11px]">{formatAge(a.detectedAt)} ago</div>
                    </td>
                    <td className="px-4 py-3 text-center">
                      <Button
                        variant="outline"
                        size="sm"
                        onClick={() => openAlert(a.id)}
                        className="h-7 px-2 text-xs flex items-center gap-1 mx-auto"
                      >
                        <Eye className="w-3.5 h-3.5" />
                        Review
                      </Button>
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
        <div className="flex items-center justify-between px-4 py-3 border-t border-border bg-muted/30 text-sm text-muted-foreground">
          <span>
            {firstRow}–{lastRow} of {total}
          </span>
          <div className="flex items-center gap-1">
            <button
              type="button"
              aria-label="Previous page"
              onClick={() => setPage((p) => Math.max(1, p - 1))}
              disabled={page <= 1 || loading}
              className="p-1 rounded hover:bg-accent disabled:opacity-40 disabled:cursor-not-allowed"
            >
              <ChevronLeft size={16} />
            </button>
            <span className="text-xs px-1">
              Page {page} / {totalPages}
            </span>
            <button
              type="button"
              aria-label="Next page"
              onClick={() => setPage((p) => Math.min(totalPages, p + 1))}
              disabled={page >= totalPages || loading}
              className="p-1 rounded hover:bg-accent disabled:opacity-40 disabled:cursor-not-allowed"
            >
              <ChevronRight size={16} />
            </button>
          </div>
        </div>
      </div>

      {/* Detail modal */}
      {selected && actions && (
        <Modal
          isOpen
          onClose={() => setSelected(null)}
          title={`Alert: ${selected.title}`}
          size="xl"
        >
          <div className="space-y-5">
            <div className="flex flex-wrap items-center gap-2">
              <LevelBadge level={selected.riskLevel} />
              <StatusBadge status={selected.reviewStatus} />
              <span className="text-xs text-muted-foreground">
                User #{selected.userId} · Amount {formatAmount(selected.amount)}
              </span>
            </div>

            <div>
              <div className="text-xs text-muted-foreground font-semibold mb-2">
                Risk score — {selected.riskScore} / 100
              </div>
              <ScoreGauge score={selected.riskScore} />
            </div>

            <div>
              <div className="text-xs text-muted-foreground font-semibold mb-2">Score breakdown</div>
              <ScoreBreakdown alert={selected} />
            </div>

            {selected.reasons && selected.reasons.length > 0 && (
              <div>
                <div className="text-xs text-muted-foreground font-semibold mb-1">
                  Reasons shown to the user
                </div>
                <ul className="list-disc pl-5 text-sm text-foreground space-y-0.5">
                  {selected.reasons.map((r, i) => (
                    <li key={i}>{r}</li>
                  ))}
                </ul>
              </div>
            )}

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-2 text-xs text-muted-foreground border-y border-border py-2.5">
              <div>Detected: {new Date(selected.detectedAt).toLocaleString()}</div>
              <div>Received: {new Date(selected.createTime).toLocaleString()}</div>
              <div className="flex items-center gap-1">
                Transaction ref:
                {selected.transactionRef ? (
                  <CopyableId value={selected.transactionRef} label="transaction reference" />
                ) : (
                  "—"
                )}
              </div>
              <div className="flex items-center gap-1">
                Alert ID: <CopyableId value={selected.clientAlertId} label="alert ID" />
              </div>
              {selected.reviewedBy && (
                <div className="sm:col-span-2">
                  Last decision by {selected.reviewedBy}
                  {selected.reviewedAt && ` · ${new Date(selected.reviewedAt).toLocaleString()}`}
                  {selected.reviewNote && (
                    <span className="block italic mt-0.5">“{selected.reviewNote}”</span>
                  )}
                </div>
              )}
            </div>

            {/* Review panel */}
            <div className="space-y-3 bg-muted/20 p-3 rounded-lg border border-border">
              <label htmlFor="fraud-review-note" className="text-xs font-semibold text-foreground block">
                Decision note (required)
              </label>
              <textarea
                id="fraud-review-note"
                rows={2}
                maxLength={MAX_NOTE}
                placeholder="Why this decision? Recorded in the audit trail and shown to the user's device."
                value={note}
                onChange={(e) => setNote(e.target.value)}
                className="w-full bg-background border border-border text-foreground text-xs rounded-md px-3 py-2"
              />
              <div className="flex items-center justify-between text-[11px] text-muted-foreground">
                <span>
                  {selected.riskLevel === "HIGH" &&
                    "Marking a HIGH-risk detection as a false positive overrides the detector."}
                </span>
                <span>
                  {note.length}/{MAX_NOTE}
                </span>
              </div>
              <div className="flex flex-wrap items-center gap-2">
                <Button
                  id="fraud-action-confirm"
                  size="sm"
                  onClick={() => submitReview("confirm-fraud")}
                  disabled={actionLoading || !noteReady || !actions["confirm-fraud"]}
                  className="text-xs bg-red-600 hover:bg-red-700 text-white flex items-center gap-1"
                >
                  <ShieldX className="w-3.5 h-3.5" />
                  Confirm fraud
                </Button>
                <Button
                  id="fraud-action-false-positive"
                  size="sm"
                  onClick={() => submitReview("false-positive")}
                  disabled={actionLoading || !noteReady || !actions["false-positive"]}
                  className="text-xs bg-emerald-600 hover:bg-emerald-700 text-white flex items-center gap-1"
                >
                  <ThumbsUp className="w-3.5 h-3.5" />
                  False positive
                </Button>
                <Button
                  id="fraud-action-escalate"
                  size="sm"
                  variant="outline"
                  onClick={() => submitReview("escalate")}
                  disabled={actionLoading || !noteReady || !actions.escalate}
                  className="text-xs flex items-center gap-1"
                >
                  <ArrowUpCircle className="w-3.5 h-3.5" />
                  Escalate
                </Button>
                <Button
                  id="fraud-action-reopen"
                  size="sm"
                  variant="outline"
                  onClick={() => submitReview("reopen")}
                  disabled={actionLoading || !noteReady || !actions.reopen}
                  className="text-xs flex items-center gap-1"
                >
                  <RotateCcw className="w-3.5 h-3.5" />
                  Reopen
                </Button>
              </div>
              {selected.reviewStatus !== "PENDING" && selected.reviewStatus !== "ESCALATED" && (
                <p className="text-[11px] text-muted-foreground">
                  A decided alert must be reopened before it can be escalated.
                </p>
              )}
            </div>

            {/* Audit trail */}
            {selected.events && selected.events.length > 0 && (
              <div>
                <div className="text-xs font-semibold text-muted-foreground mb-2 flex items-center gap-1.5">
                  <Clock className="w-3.5 h-3.5" />
                  Audit trail
                </div>
                <div className="space-y-2 max-h-44 overflow-y-auto pr-1">
                  {selected.events.map((ev) => (
                    <div
                      key={ev.id}
                      className="text-xs border-l-2 border-primary/50 pl-3 py-1 flex justify-between items-start gap-3"
                    >
                      <div>
                        <span className="font-semibold text-foreground">
                          {EVENT_LABELS[ev.action] ?? ev.action}
                        </span>
                        {ev.actorId && <span className="text-muted-foreground"> by {ev.actorId}</span>}
                        {ev.note && <p className="text-muted-foreground mt-0.5 italic">{ev.note}</p>}
                      </div>
                      <span className="text-[11px] text-muted-foreground whitespace-nowrap">
                        {new Date(ev.createTime).toLocaleString()}
                      </span>
                    </div>
                  ))}
                </div>
              </div>
            )}
          </div>
        </Modal>
      )}
    </div>
  );
}
