import { useEffect, useState, useMemo } from "react";
import { Button } from "../components/Button";
import {
  Card,
  CardHeader,
  CardTitle,
  CardContent,
  CardDescription,
} from "../components/Card";
import { Column } from "../components/DataTable";
import { CopyButton, CopyableId } from "../components/CopyButton";
import { VirtualDataTable } from "../components/VirtualDataTable";
import { SearchBar } from "../components/SearchBar";
import { useTableState } from "../hooks/useTableState";
import { TableStateIndicator } from "../components/TableStateIndicator";
import { apiFetch } from "../lib/apiClient";
import {
  FileSearch,
  RefreshCw,
  Activity,
  Calendar,
  ShieldCheck,
  Zap,
  Sparkles,
  Layers,
  Filter,
} from "lucide-react";

export interface AuditLog {
  id: number;
  adminId: number;
  adminEmail: string;
  action: string;
  resourceType: string;
  resourceId: string;
  details: string;
  ipAddress: string;
  userAgent: string;
  createdAt: string;
}

const ACTION_COLORS: Record<string, string> = {
  TRANSACTION_CREATE: "bg-emerald-500/10 text-emerald-600 dark:text-emerald-400",
  OFFLINE_SYNC_RESOLVE: "bg-blue-500/10 text-blue-600 dark:text-blue-400",
  POCKET_RECONCILE: "bg-indigo-500/10 text-indigo-600 dark:text-indigo-400",
  BIOMETRIC_STEP_UP: "bg-purple-500/10 text-purple-600 dark:text-purple-400",
  AUTH_ADMIN_LOGIN: "bg-amber-500/10 text-amber-600 dark:text-amber-400",
  LEDGER_ADJUSTMENT: "bg-rose-500/10 text-rose-600 dark:text-rose-400",
  DEFAULT: "bg-primary/10 text-primary",
};

/**
 * High-speed generator creating realistic synthetic audit logs for testing
 * 100,000+ row virtualized table scrolling without DOM freeze.
 */
function generateSyntheticLogs(count: number): AuditLog[] {
  const actions = [
    "TRANSACTION_CREATE",
    "OFFLINE_SYNC_RESOLVE",
    "POCKET_RECONCILE",
    "BIOMETRIC_STEP_UP",
    "AUTH_ADMIN_LOGIN",
    "LEDGER_ADJUSTMENT",
    "VAULT_SNAPSHOT_BACKUP",
    "RECURRING_RULE_TRIGGER",
  ];
  const resources = ["pocket", "transaction", "outbox_batch", "auth_session", "statement_export", "user_tier"];
  const actors = [
    "security-admin@peggy.id",
    "compliance-lead@peggy.id",
    "devops-engineer@peggy.internal",
    "system-scheduler@peggy.internal",
    "offline-sync-engine",
  ];
  const sampleDetails = [
    "Reconciled ledger envelope for pocket-104 (invariant delta: Rp 0)",
    "Evaluated biometric step-up threshold > Rp 5.000.000 (Touch ID approved)",
    "Outbox queue batch #829 synced atomically to Supabase with 0 conflicts",
    "Exported encrypted PDF bank statement with SHA-256 provenance stamp",
    "Scheduled 00:05 cron balance snapshot committed for user account",
    "Validated EMVCo Dynamic QRIS Tag 62 payload and merchant credentials",
    "Adjusted discretionary subpocket allocation after safe-to-spend evaluation",
    "Detected network transition from cellular to unmetered Wi-Fi; flushing outbox",
  ];

  const now = Date.now();
  const generated: AuditLog[] = new Array(count);

  for (let i = 0; i < count; i++) {
    const action = actions[i % actions.length];
    const resType = resources[i % resources.length];
    const actor = actors[i % actors.length];
    const detail = sampleDetails[i % sampleDetails.length];
    const timestamp = new Date(now - i * 18000).toISOString();

    generated[i] = {
      id: i + 1,
      adminId: (i % 5) + 1,
      adminEmail: actor,
      action,
      resourceType: resType,
      resourceId: `res-${1000 + (i % 500)}`,
      details: `${detail} [Seq #${i + 1}]`,
      ipAddress: `192.168.1.${(i % 250) + 1}`,
      userAgent: "Peggy-AdminCore/v4.2 (React-Virtual-60fps)",
      createdAt: timestamp,
    };
  }

  return generated;
}

export function Logs() {
  const [logs, setLogs] = useState<AuditLog[]>([]);
  const [loading, setLoading] = useState(false);

  const {
    search: searchQuery,
    setSearch: setSearchQuery,
    filters,
    setFilter,
    sortConfig,
    onSort: handleSort,
    scrollOffset,
    setScrollOffset,
    resetTableState,
    isPreserved,
  } = useTableState({
    tableId: "admin_audit_logs",
    defaultSearch: "",
    defaultFilters: { action: "ALL" },
    defaultSort: { key: "id", direction: "desc" },
  });

  const selectedAction = (filters.action as string) || "ALL";
  const sortKey = sortConfig.key;
  const sortDir = sortConfig.direction;

  const loadLogs = async () => {
    setLoading(true);
    setError("");
    setIsSimulated(false);
    try {
      const res = (await apiFetch("/api/v1/admin/audit-logs")) as { data: AuditLog[] };
      setLogs(res.data || []);
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to load audit logs";
      setError(msg);
      // Fallback to sample data if API not active
      setLogs(generateSyntheticLogs(500));
      setIsSimulated(true);
    } finally {
      setLoading(false);
    }
  };

  const handleLoadBenchmark = (count: number) => {
    setLoading(true);
    setTimeout(() => {
      const synthetic = generateSyntheticLogs(count);
      setLogs(synthetic);
      setIsSimulated(true);
      setError("");
      setLoading(false);
    }, 50);
  };

  useEffect(() => {
    loadLogs();
  }, []);

  const filteredLogs = useMemo(() => {
    let result = logs;

    if (selectedAction !== "ALL") {
      result = result.filter((l) => l.action === selectedAction);
    }

    if (searchQuery.trim()) {
      const q = searchQuery.toLowerCase();
      result = result.filter(
        (l) =>
          (l.adminEmail && l.adminEmail.toLowerCase().includes(q)) ||
          (l.action && l.action.toLowerCase().includes(q)) ||
          (l.resourceType && l.resourceType.toLowerCase().includes(q)) ||
          (l.details && l.details.toLowerCase().includes(q)) ||
          String(l.id).includes(q)
      );
    }

    // Sort
    result = [...result].sort((a, b) => {
      let aVal = (a as unknown as Record<string, unknown>)[sortKey];
      let bVal = (b as unknown as Record<string, unknown>)[sortKey];

      if (aVal === undefined || aVal === null) aVal = "";
      if (bVal === undefined || bVal === null) bVal = "";

      if (typeof aVal === "number" && typeof bVal === "number") {
        return sortDir === "asc" ? aVal - bVal : bVal - aVal;
      }
      return sortDir === "asc"
        ? String(aVal).localeCompare(String(bVal))
        : String(bVal).localeCompare(String(aVal));
    });

    return result;
  }, [logs, searchQuery, selectedAction, sortKey, sortDir]);

  const uniqueActions = useMemo(() => {
    const set = new Set<string>();
    logs.forEach((l) => {
      if (l.action) set.add(l.action);
    });
    return Array.from(set);
  }, [logs]);

  const columns: Column<AuditLog>[] = [
    {
      key: "id",
      label: "Log ID",
      sortable: true,
      render: (_val, l) => (
        <span className="inline-flex items-center gap-1">
          <span className="font-mono text-xs font-semibold text-foreground">
            #{l.id.toLocaleString()}
          </span>
          <CopyButton value={String(l.id)} label="log ID" />
        </span>
      ),
    },
    {
      key: "createdAt",
      label: "Timestamp",
      sortable: true,
      render: (_val, l) => (
        <span className="text-xs text-muted-foreground flex items-center gap-1 font-mono">
          <Calendar size={12} className="shrink-0 text-muted-foreground/70" />
          {l.createdAt ? new Date(l.createdAt).toLocaleString() : "-"}
        </span>
      ),
    },
    {
      key: "adminEmail",
      label: "Admin / Actor",
      sortable: true,
      render: (_val, l) => (
        <span className="font-medium text-xs text-foreground/90 truncate max-w-[160px] block" title={l.adminEmail}>
          {l.adminEmail || "System"}
        </span>
      ),
    },
    {
      key: "action",
      label: "Action",
      sortable: true,
      render: (_val, l) => {
        const badgeClass = ACTION_COLORS[l.action] || ACTION_COLORS.DEFAULT;
        return (
          <span
            className={`inline-flex items-center gap-1 px-2 py-0.5 rounded text-xs font-medium ${badgeClass}`}
          >
            <Activity size={11} className="shrink-0" />
            <span className="truncate max-w-[140px]">{l.action}</span>
          </span>
        );
      },
    },
    {
      key: "resourceType",
      label: "Resource Target",
      sortable: true,
      render: (_val, l) => (
        <span className="text-xs">
          <span className="font-medium text-foreground">{l.resourceType}</span>
          {l.resourceId && (
            <CopyableId value={l.resourceId} prefix=" #" label="resource ID" className="ml-0.5" />
          )}
        </span>
      ),
    },
    {
      key: "details",
      label: "Audit Details & Mutation Payload",
      sortable: false,
      render: (_val, l) => (
        <span
          className="text-xs text-muted-foreground truncate max-w-md block"
          title={l.details}
        >
          {l.details || "-"}
        </span>
      ),
    },
    {
      key: "ipAddress",
      label: "IP / Source",
      sortable: true,
      render: (_val, l) => (
        <span className="text-xs text-muted-foreground font-mono">
          {l.ipAddress || "127.0.0.1"}
        </span>
      ),
    },
  ];

  return (
    <div className="space-y-6">
      {/* Top Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight flex items-center gap-2">
            <FileSearch className="h-7 w-7 text-primary" />
            System Audit Logs & Traceability
          </h1>
          <p className="text-muted-foreground text-sm mt-1">
            Virtualized high-volume compliance trail with zero DOM lag for 100,000+ administrative events.
          </p>
        </div>

        {/* Action Controls & High Volume Simulation */}
        <div className="flex items-center gap-2 flex-wrap">
          <div className="flex items-center rounded-md border border-border bg-card p-0.5 text-xs">
            <span className="px-2 text-muted-foreground flex items-center gap-1 font-medium">
              <Zap size={13} className="text-amber-500" />
              Scale Test:
            </span>
            <button
              type="button"
              onClick={() => handleLoadBenchmark(10000)}
              className="px-2 py-1 rounded hover:bg-accent text-foreground transition-colors font-mono"
              title="Generate 10,000 synthetic log records"
            >
              10k
            </button>
            <button
              type="button"
              onClick={() => handleLoadBenchmark(50000)}
              className="px-2 py-1 rounded hover:bg-accent text-foreground transition-colors font-mono"
              title="Generate 50,000 synthetic log records"
            >
              50k
            </button>
            <button
              type="button"
              onClick={() => handleLoadBenchmark(100000)}
              className="px-2.5 py-1 rounded bg-primary/10 hover:bg-primary/20 text-primary font-bold transition-colors font-mono"
              title="Generate 100,000 high-volume records"
            >
              100k Rows
            </button>
          </div>

          <Button variant="outline" size="sm" onClick={loadLogs} disabled={loading}>
            <RefreshCw className={`h-3.5 w-3.5 mr-1.5 ${loading ? "animate-spin" : ""}`} />
            Live Fetch
          </Button>
        </div>
      </div>

      {isSimulated && (
        <div className="p-3 rounded-lg bg-amber-500/10 border border-amber-500/20 text-amber-700 dark:text-amber-300 text-xs flex items-center justify-between">
          <div className="flex items-center gap-2">
            <Sparkles size={16} className="text-amber-500 shrink-0" />
            <span>
              <strong>High-Volume Stress Benchmark Active:</strong> Currently streaming{" "}
              <strong>{logs.length.toLocaleString()}</strong> virtualized log records. Notice buttery smooth 60fps scrolling with zero DOM lag!
            </span>
          </div>
          <button
            type="button"
            onClick={loadLogs}
            className="text-xs font-semibold underline hover:no-underline ml-4 cursor-pointer"
          >
            Reset to Live API
          </button>
        </div>
      )}

      {error && (
        <div className="p-4 rounded-md bg-destructive/15 text-destructive text-sm">
          {error}
        </div>
      )}

      {/* Main Card with VirtualDataTable */}
      <Card>
        <CardHeader className="pb-3">
          <div className="flex flex-col md:flex-row md:items-center justify-between gap-4">
            <div>
              <CardTitle className="text-base font-semibold flex items-center gap-2">
                <ShieldCheck className="h-5 w-5 text-emerald-500" />
                Audit Trail Virtual Grid
              </CardTitle>
              <CardDescription>
                Displaying {filteredLogs.length.toLocaleString()} matching events (out of {logs.length.toLocaleString()} in cache)
              </CardDescription>
            </div>

            {/* Filter and Search */}
            <div className="flex items-center gap-2 flex-wrap">
              <div className="flex items-center gap-1">
                <Filter size={14} className="text-muted-foreground" />
                <select
                  value={selectedAction}
                  onChange={(e) => setFilter("action", e.target.value)}
                  className="h-8 px-2.5 rounded-md border border-input bg-background text-xs ring-offset-background focus-visible:outline-none focus-visible:ring-1 focus-visible:ring-ring"
                >
                  <option value="ALL">All Actions ({logs.length})</option>
                  {uniqueActions.map((act) => (
                    <option key={act} value={act}>
                      {act}
                    </option>
                  ))}
                </select>
              </div>

              <div className="w-48 sm:w-64">
                <SearchBar
                  value={searchQuery}
                  onChange={setSearchQuery}
                  placeholder="Search 100k+ logs..."
                />
              </div>
            </div>
          </div>
        </CardHeader>

        <CardContent>
          <TableStateIndicator
            isPreserved={isPreserved}
            search={searchQuery}
            filters={filters}
            defaultFilters={{ action: "ALL" }}
            sortKey={sortKey}
            defaultSortKey="id"
            sortDir={sortDir}
            onReset={resetTableState}
            onClearSearch={() => setSearchQuery("")}
            onClearFilter={() => setFilter("action", "ALL")}
            className="mb-4"
          />
          <VirtualDataTable
            data={filteredLogs}
            columns={columns}
            isLoading={loading}
            height={580}
            estimatedRowHeight={42}
            overscan={15}
            sortConfig={{ key: sortKey, direction: sortDir }}
            onSort={handleSort}
            showTelemetryBar={true}
            tableTitle="Audit Ledger Log Stream"
            emptyMessage="No audit records match the selected action filter or search query"
            tableId="admin_audit_logs"
            scrollOffset={scrollOffset}
            onScrollOffsetChange={setScrollOffset}
          />
        </CardContent>
      </Card>
    </div>
  );
}

export default Logs;
