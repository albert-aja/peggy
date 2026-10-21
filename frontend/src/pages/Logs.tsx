import { useEffect, useState } from "react";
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
import { apiFetch } from "../lib/apiClient";
import { FileSearch, RefreshCw, Activity, Calendar, ShieldCheck } from "lucide-react";

interface AuditLog {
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

export function Logs() {
  const [logs, setLogs] = useState<AuditLog[]>([]);
  const [loading, setLoading] = useState(false);
  const [searchQuery, setSearchQuery] = useState("");
  const [error, setError] = useState("");

  const loadLogs = async () => {
    setLoading(true);
    setError("");
    try {
      const res = (await apiFetch("/api/v1/admin/audit-logs")) as { data: AuditLog[] };
      setLogs(res.data || []);
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to load audit logs";
      setError(msg);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    loadLogs();
  }, []);

  const filteredLogs = logs.filter(
    (l) =>
      (l.adminEmail && l.adminEmail.toLowerCase().includes(searchQuery.toLowerCase())) ||
      (l.action && l.action.toLowerCase().includes(searchQuery.toLowerCase())) ||
      (l.resourceType && l.resourceType.toLowerCase().includes(searchQuery.toLowerCase())) ||
      (l.details && l.details.toLowerCase().includes(searchQuery.toLowerCase()))
  );

  const columns: Column<AuditLog>[] = [
    { key: "id", label: "ID", sortable: true },
    {
      key: "createdAt",
      label: "Timestamp",
      render: (_val, l) => (
        <span className="text-xs text-muted-foreground flex items-center gap-1">
          <Calendar size={12} />
          {l.createdAt ? new Date(l.createdAt).toLocaleString() : "-"}
        </span>
      ),
    },
    {
      key: "adminEmail",
      label: "Admin / Actor",
      render: (_val, l) => (
        <span className="font-medium text-xs">
          {l.adminEmail || "System"}
        </span>
      ),
    },
    {
      key: "action",
      label: "Action",
      render: (_val, l) => (
        <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded text-xs font-semibold bg-primary/10 text-primary">
          <Activity size={12} />
          {l.action}
        </span>
      ),
    },
    {
      key: "resourceType",
      label: "Resource",
      render: (_val, l) => (
        <span className="text-xs">
          <span className="font-medium">{l.resourceType}</span>
          {l.resourceId && <span className="text-muted-foreground"> #{l.resourceId}</span>}
        </span>
      ),
    },
    {
      key: "details",
      label: "Details",
      render: (_val, l) => (
        <span className="text-xs text-muted-foreground truncate max-w-xs block" title={l.details}>
          {l.details || "-"}
        </span>
      ),
    },
    {
      key: "ipAddress",
      label: "IP / Source",
      render: (_val, l) => (
        <span className="text-xs text-muted-foreground font-mono">
          {l.ipAddress || "127.0.0.1"}
        </span>
      ),
    },
  ];

  return (
    <div className="space-y-6">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-3xl font-bold tracking-tight flex items-center gap-2">
            <FileSearch className="h-8 w-8 text-primary" />
            System Audit Logs
          </h1>
          <p className="text-muted-foreground mt-1">
            Complete traceability of administrative actions, compliance records, and security events.
          </p>
        </div>
        <Button variant="outline" onClick={loadLogs} disabled={loading}>
          <RefreshCw className={`h-4 w-4 mr-2 ${loading ? "animate-spin" : ""}`} />
          Refresh
        </Button>
      </div>

      {error && (
        <div className="p-4 rounded-md bg-destructive/15 text-destructive text-sm">
          {error}
        </div>
      )}

      <Card>
        <CardHeader>
          <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
            <div>
              <CardTitle className="flex items-center gap-2">
                <ShieldCheck className="h-5 w-5 text-green-500" />
                Audit Trail
              </CardTitle>
              <CardDescription>Found {logs.length} logged events</CardDescription>
            </div>
            <div className="w-full sm:w-64">
              <SearchBar
                value={searchQuery}
                onChange={setSearchQuery}
                placeholder="Search logs..."
              />
            </div>
          </div>
        </CardHeader>
        <CardContent>
          <DataTable
            data={filteredLogs}
            columns={columns}
            isLoading={loading}
          />
        </CardContent>
      </Card>
    </div>
  );
}

export default Logs;
