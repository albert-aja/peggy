import { useCallback, useEffect, useState } from "react";
import { History, RotateCcw, Search, RefreshCw, AlertCircle } from "lucide-react";
import { apiFetch } from "../../lib/apiClient";
import { Button } from "../../components/Button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "../../components/Card";
import { ConfirmDialog } from "../../components/ConfirmDialog";
import { Input } from "../../components/Input";
import { useToast } from "../../components/Toast";
import { cn } from "../../lib/utils";

type EntityType = "MERCHANT" | "CATEGORY" | "INSTITUTION";
type RevisionAction = "BASELINE" | "CREATE" | "UPDATE" | "DELETE" | "ROLLBACK";

interface Revision {
  id: string;
  entityType: EntityType;
  entityId: string;
  revisionNo: number;
  action: RevisionAction;
  snapshot: Record<string, unknown> | null;
  changedFields: string[];
  actorId?: string;
  reason?: string;
  rolledBackFromRevision?: number | null;
  createdAt?: string;
  latest: boolean;
}

const ENTITY_LABEL: Record<EntityType, string> = {
  MERCHANT: "Merchant",
  CATEGORY: "Category",
  INSTITUTION: "Institution",
};

const ACTION_STYLE: Record<RevisionAction, string> = {
  BASELINE: "bg-slate-500/15 text-slate-600 dark:text-slate-300",
  CREATE: "bg-emerald-500/15 text-emerald-600 dark:text-emerald-300",
  UPDATE: "bg-blue-500/15 text-blue-600 dark:text-blue-300",
  DELETE: "bg-red-500/15 text-red-600 dark:text-red-300",
  ROLLBACK: "bg-amber-500/15 text-amber-600 dark:text-amber-300",
};

const formatTime = (value?: string) => (value ? new Date(value).toLocaleString() : "-");

export function MasterDataVersionHistory() {
  const toast = useToast();
  const [typeFilter, setTypeFilter] = useState<"" | EntityType>("");
  const [entityId, setEntityId] = useState("");
  const [activeEntity, setActiveEntity] = useState<{ type: EntityType; id: string } | null>(null);
  const [revisions, setRevisions] = useState<Revision[]>([]);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");
  const [pending, setPending] = useState<Revision | null>(null);
  const [restoring, setRestoring] = useState(false);

  const load = useCallback(async () => {
    setLoading(true);
    setError("");
    try {
      const path = activeEntity
        ? `/api/masterdata/revisions/${activeEntity.type}/${activeEntity.id}`
        : `/api/masterdata/revisions?limit=100${typeFilter ? `&type=${typeFilter}` : ""}`;
      const data = await apiFetch(path);
      setRevisions(Array.isArray(data) ? (data as Revision[]) : []);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to load revisions");
    } finally {
      setLoading(false);
    }
  }, [activeEntity, typeFilter]);

  useEffect(() => {
    load();
  }, [load]);

  const openEntity = (type: EntityType, id: string) => {
    setTypeFilter(type);
    setEntityId(id);
    setActiveEntity({ type, id });
  };

  const applyLookup = () => {
    const id = entityId.trim();
    if (typeFilter && /^\d+$/.test(id)) {
      setActiveEntity({ type: typeFilter, id });
    } else if (!id) {
      setActiveEntity(null);
    } else {
      toast.warning("Pick an entity type and enter a numeric entity ID");
    }
  };

  const clearLookup = () => {
    setEntityId("");
    setActiveEntity(null);
  };

  const confirmRestore = async () => {
    if (!pending) return;
    setRestoring(true);
    try {
      await apiFetch(`/api/masterdata/revisions/${pending.id}/rollback`, { method: "POST" });
      toast.success(`Restored ${ENTITY_LABEL[pending.entityType]} to revision ${pending.revisionNo}`);
      setPending(null);
      await load();
    } catch (err) {
      toast.error(err instanceof Error ? err.message : "Rollback failed");
    } finally {
      setRestoring(false);
    }
  };

  const canRestore = (rev: Revision) => !rev.latest || rev.action === "DELETE";

  return (
    <div className="space-y-8">
      <div>
        <h1 className="text-3xl font-bold tracking-tight flex items-center gap-3">
          <History className="h-8 w-8 text-primary" />
          Master Data Version History
        </h1>
        <p className="text-muted-foreground mt-2">
          Every merchant, category and institution change is stored as an immutable revision.
          Restore any revision in one tap — a rollback is itself recorded and can be undone.
        </p>
      </div>

      <Card>
        <CardContent className="pt-6">
          <div className="flex flex-wrap items-end gap-3">
            <div className="space-y-1">
              <label className="text-xs font-medium text-muted-foreground">Entity type</label>
              <select
                value={typeFilter}
                onChange={(e) => {
                  setTypeFilter(e.target.value as "" | EntityType);
                  setActiveEntity(null);
                }}
                className="rounded-md border border-input bg-background px-3 py-2 text-sm min-w-[160px]"
              >
                <option value="">All types</option>
                <option value="MERCHANT">Merchant</option>
                <option value="CATEGORY">Category</option>
                <option value="INSTITUTION">Institution</option>
              </select>
            </div>
            <div className="space-y-1 flex-1 min-w-[220px]">
              <label className="text-xs font-medium text-muted-foreground">Entity ID (optional)</label>
              <Input
                value={entityId}
                onChange={(e) => setEntityId(e.target.value)}
                placeholder="Look up one entity's full history"
                className="font-mono text-sm"
              />
            </div>
            <Button onClick={applyLookup} className="gap-2">
              <Search size={16} /> Look up
            </Button>
            {activeEntity && (
              <Button variant="outline" onClick={clearLookup}>
                Show recent changes
              </Button>
            )}
            <Button variant="outline" onClick={load} disabled={loading} className="gap-2">
              <RefreshCw size={16} className={cn(loading && "animate-spin")} /> Refresh
            </Button>
          </div>
        </CardContent>
      </Card>

      {error && (
        <Card className="border-destructive bg-destructive/5">
          <CardContent className="flex gap-3 pt-6">
            <AlertCircle className="text-destructive shrink-0 mt-0.5" size={20} />
            <p className="text-sm text-destructive">{error}</p>
          </CardContent>
        </Card>
      )}

      <Card>
        <CardHeader>
          <CardTitle>
            {activeEntity
              ? `${ENTITY_LABEL[activeEntity.type]} ${activeEntity.id} — revisions`
              : "Recent changes"}
          </CardTitle>
          <CardDescription>
            {loading ? "Loading…" : `${revisions.length} revision${revisions.length === 1 ? "" : "s"}`}
          </CardDescription>
        </CardHeader>
        <CardContent className="space-y-3">
          {!loading && revisions.length === 0 && (
            <p className="text-sm text-muted-foreground py-6 text-center">
              No revisions yet. History starts with the next edit.
            </p>
          )}
          {revisions.map((rev) => (
            <div
              key={rev.id}
              className={cn(
                "rounded-xl border border-border/60 p-4 transition-colors hover:bg-accent/30",
                rev.latest && "border-primary/50 bg-primary/5",
              )}
            >
              <div className="flex flex-wrap items-center justify-between gap-3">
                <div className="flex flex-wrap items-center gap-2 min-w-0">
                  <span className="text-xs font-semibold px-2 py-0.5 rounded-full bg-muted">
                    {ENTITY_LABEL[rev.entityType]}
                  </span>
                  <span className="font-semibold truncate">
                    {String(rev.snapshot?.name ?? `#${rev.entityId}`)}
                  </span>
                  <span className="text-xs font-mono text-muted-foreground">rev {rev.revisionNo}</span>
                  <span className={cn("text-xs font-semibold px-2 py-0.5 rounded-full", ACTION_STYLE[rev.action])}>
                    {rev.action}
                    {rev.action === "ROLLBACK" && rev.rolledBackFromRevision
                      ? ` → rev ${rev.rolledBackFromRevision}`
                      : ""}
                  </span>
                  {rev.latest && (
                    <span className="text-xs font-semibold px-2 py-0.5 rounded-full bg-primary/15 text-primary">
                      current
                    </span>
                  )}
                </div>
                <div className="flex items-center gap-2">
                  {!activeEntity && (
                    <Button
                      variant="outline"
                      size="sm"
                      onClick={() => openEntity(rev.entityType, rev.entityId)}
                    >
                      History
                    </Button>
                  )}
                  <Button
                    size="sm"
                    className="gap-1.5"
                    disabled={!canRestore(rev)}
                    onClick={() => setPending(rev)}
                    title={canRestore(rev) ? "Restore this revision" : "Already the live version"}
                  >
                    <RotateCcw size={14} /> Restore
                  </Button>
                </div>
              </div>

              <div className="mt-2 text-xs text-muted-foreground flex flex-wrap gap-x-4 gap-y-1">
                <span>{formatTime(rev.createdAt)}</span>
                <span>by {rev.actorId || "admin"}</span>
                <span className="font-mono">id {rev.entityId}</span>
                {rev.changedFields.length > 0 && rev.action !== "CREATE" && rev.action !== "BASELINE" && (
                  <span>changed: {rev.changedFields.join(", ")}</span>
                )}
                {rev.reason && <span>{rev.reason}</span>}
              </div>

              <details className="mt-2">
                <summary className="text-xs cursor-pointer text-muted-foreground hover:text-foreground">
                  Snapshot
                </summary>
                <pre className="mt-2 text-xs bg-muted/50 rounded-lg p-3 overflow-auto max-h-56">
                  {JSON.stringify(rev.snapshot, null, 2)}
                </pre>
              </details>
            </div>
          ))}
        </CardContent>
      </Card>

      <ConfirmDialog
        isOpen={!!pending}
        title="Restore this revision?"
        description={
          pending ? (
            <>
              {ENTITY_LABEL[pending.entityType]} <strong>{String(pending.snapshot?.name ?? pending.entityId)}</strong>{" "}
              will be reset to revision {pending.revisionNo}
              {pending.action === "DELETE" ? " (and un-deleted)" : ""}. The current state stays in history.
            </>
          ) : null
        }
        confirmLabel={restoring ? "Restoring…" : "Restore"}
        onConfirm={confirmRestore}
        onClose={() => !restoring && setPending(null)}
      />
    </div>
  );
}

export default MasterDataVersionHistory;
