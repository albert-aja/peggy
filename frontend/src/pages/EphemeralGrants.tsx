import { useEffect, useState, useMemo } from "react";
import { Button } from "../components/Button";
import {
  Card,
  CardHeader,
  CardTitle,
  CardContent,
  CardDescription,
} from "../components/Card";
import { SearchBar } from "../components/SearchBar";
import { Modal } from "../components/Modal";
import { apiFetch } from "../lib/apiClient";
import { useToast } from "../components/Toast";
import { CopyButton } from "../components/CopyButton";
import {
  Timer,
  Clock,
  ShieldCheck,
  ShieldAlert,
  AlertTriangle,
  KeyRound,
  UserCheck,
  Plus,
  RefreshCw,
  Zap,
  CheckCircle2,
  XCircle,
  ArrowUpRight,
  Filter,
  Trash2,
  Calendar,
  FileText,
  User,
  Sparkles,
  Layers,
  ChevronRight,
  Lock,
  Unlock,
} from "lucide-react";

export interface AuthEphemeralGrantDTO {
  id: number;
  grantType: "CAPABILITY" | "ROLE_DELEGATION";
  granteeUsername: string;
  capabilityId?: number;
  capabilityCode?: string;
  roleTemplateId?: number;
  roleName?: string;
  status: "ACTIVE" | "EXPIRED" | "REVOKED";
  ttlSeconds: number;
  startsAt: string;
  expiresAt: string;
  justification: string;
  grantedBy: string;
  revokedBy?: string;
  revokedAt?: string;
  revocationReason?: string;
  remainingSeconds: number;
  isExpired: boolean;
  createTime: string;
  updateTime: string;
}

export interface EphemeralGrantsStatsDTO {
  totalCount: number;
  activeCount: number;
  expiringSoonCount: number;
  expiredCount: number;
  revokedCount: number;
  capabilityGrantsCount: number;
  roleDelegationsCount: number;
}

export interface AuthRoleTemplateDTO {
  id: number;
  name: string;
  description: string;
}

export interface AuthCapabilityDTO {
  id: number;
  code: string;
  resource: string;
  action: string;
  description?: string;
}

const TTL_PRESETS = [
  { label: "15 min", seconds: 900 },
  { label: "30 min", seconds: 1800 },
  { label: "1 hour", seconds: 3600 },
  { label: "2 hours", seconds: 7200 },
  { label: "4 hours", seconds: 14400 },
  { label: "8 hours", seconds: 28800 },
  { label: "24 hours", seconds: 86400 },
];

const COMMON_JUSTIFICATIONS = [
  "Q3 External Financial Audit Review Window",
  "Incident Troubleshooting & Ledger Reconciliation",
  "Temporary Shift Coverage for Senior Compliance Lead",
  "Emergency Money Envelope Anomaly Inspection",
  "Financial Data Quality Repair Verification",
];

export function EphemeralGrants() {
  const toast = useToast();

  const [loading, setLoading] = useState(true);
  const [grants, setGrants] = useState<AuthEphemeralGrantDTO[]>([]);
  const [stats, setStats] = useState<EphemeralGrantsStatsDTO | null>(null);
  const [capabilities, setCapabilities] = useState<AuthCapabilityDTO[]>([]);
  const [roles, setRoles] = useState<AuthRoleTemplateDTO[]>([]);

  // Filters
  const [statusFilter, setStatusFilter] = useState<string>("ALL");
  const [typeFilter, setTypeFilter] = useState<string>("ALL");
  const [searchQuery, setSearchQuery] = useState("");

  // Live timer tick
  const [currentTime, setCurrentTime] = useState<Date>(new Date());

  // Creation modal state
  const [isCreateModalOpen, setIsCreateModalOpen] = useState(false);
  const [formGrantType, setFormGrantType] = useState<"CAPABILITY" | "ROLE_DELEGATION">("CAPABILITY");
  const [formGrantee, setFormGrantee] = useState("");
  const [formCapabilityCode, setFormCapabilityCode] = useState("");
  const [formRoleName, setFormRoleName] = useState("");
  const [formTtlSeconds, setFormTtlSeconds] = useState<number>(7200);
  const [formJustification, setFormJustification] = useState("");
  const [formGrantedBy, setFormGrantedBy] = useState("admin");
  const [isSubmitting, setIsSubmitting] = useState(false);

  // Revocation modal state
  const [isRevokeModalOpen, setIsRevokeModalOpen] = useState(false);
  const [revokingGrant, setRevokingGrant] = useState<AuthEphemeralGrantDTO | null>(null);
  const [revocationReason, setRevocationReason] = useState("");
  const [isRevoking, setIsRevoking] = useState(false);

  // Reaping state
  const [isReaping, setIsReaping] = useState(false);

  // Update live clock every second
  useEffect(() => {
    const timer = setInterval(() => setCurrentTime(new Date()), 1000);
    return () => clearInterval(timer);
  }, []);

  const loadData = async (silent = false) => {
    if (!silent) setLoading(true);
    try {
      const [grantsRes, statsRes] = await Promise.all([
        apiFetch("/api/auth/ephemeral-grants") as Promise<AuthEphemeralGrantDTO[]>,
        apiFetch("/api/auth/ephemeral-grants/stats") as Promise<EphemeralGrantsStatsDTO>,
      ]);
      setGrants(grantsRes);
      setStats(statsRes);
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to load ephemeral grants";
      toast.error(msg);
    } finally {
      if (!silent) setLoading(false);
    }
  };

  const loadCatalogs = async () => {
    try {
      const [capsRes, rolesRes] = await Promise.all([
        apiFetch("/api/auth/capabilities") as Promise<AuthCapabilityDTO[]>,
        apiFetch("/api/auth/role-templates") as Promise<AuthRoleTemplateDTO[]>,
      ]);
      setCapabilities(capsRes);
      setRoles(rolesRes);
      if (capsRes.length > 0) setFormCapabilityCode(capsRes[0].code);
      if (rolesRes.length > 0) setFormRoleName(rolesRes[0].name);
    } catch {
      // Ignored
    }
  };

  useEffect(() => {
    loadData();
    loadCatalogs();
  }, []);

  // Filtered grants
  const filteredGrants = useMemo(() => {
    return grants.filter((g) => {
      const matchesStatus =
        statusFilter === "ALL" || g.status.toUpperCase() === statusFilter.toUpperCase();

      const matchesType =
        typeFilter === "ALL" || g.grantType.toUpperCase() === typeFilter.toUpperCase();

      const kw = searchQuery.trim().toLowerCase();
      const matchesSearch =
        !kw ||
        g.granteeUsername.toLowerCase().includes(kw) ||
        (g.capabilityCode && g.capabilityCode.toLowerCase().includes(kw)) ||
        (g.roleName && g.roleName.toLowerCase().includes(kw)) ||
        g.justification.toLowerCase().includes(kw) ||
        g.grantedBy.toLowerCase().includes(kw);

      return matchesStatus && matchesType && matchesSearch;
    });
  }, [grants, statusFilter, typeFilter, searchQuery]);

  // Handle open create modal
  const handleOpenCreateModal = () => {
    setFormGrantType("CAPABILITY");
    setFormGrantee("");
    setFormTtlSeconds(7200);
    setFormJustification("");
    setFormGrantedBy("admin");
    if (capabilities.length > 0) {
      const auditCap = capabilities.find((c) => c.code === "reports:export") || capabilities[0];
      setFormCapabilityCode(auditCap.code);
    }
    if (roles.length > 0) {
      const auditorRole = roles.find((r) => r.name === "FINANCE_AUDITOR") || roles[0];
      setFormRoleName(auditorRole.name);
    }
    setIsCreateModalOpen(true);
  };

  // Submit grant creation
  const handleCreateGrant = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!formGrantee.trim()) {
      toast.error("Please enter a grantee username");
      return;
    }
    if (!formJustification.trim()) {
      toast.error("Mandatory business justification required");
      return;
    }
    if (formTtlSeconds <= 0) {
      toast.error("TTL duration must be greater than 0");
      return;
    }

    setIsSubmitting(true);
    try {
      await apiFetch("/api/auth/ephemeral-grants", {
        method: "POST",
        body: {
          grantType: formGrantType,
          granteeUsername: formGrantee.trim(),
          capabilityCode: formGrantType === "CAPABILITY" ? formCapabilityCode.trim() : null,
          roleName: formGrantType === "ROLE_DELEGATION" ? formRoleName.trim() : null,
          ttlSeconds: formTtlSeconds,
          justification: formJustification.trim(),
          grantedBy: formGrantedBy.trim() || "admin",
        },
      });

      toast.success(
        `Ephemeral privilege elevated for ${formGrantee.trim()} (TTL: ${Math.round(
          formTtlSeconds / 60
        )} mins)`
      );
      setIsCreateModalOpen(false);
      loadData(true);
    } catch (err: unknown) {
      toast.error(err instanceof Error ? err.message : "Failed to create ephemeral grant");
    } finally {
      setIsSubmitting(false);
    }
  };

  // Open revoke modal
  const handleOpenRevokeModal = (grant: AuthEphemeralGrantDTO) => {
    setRevokingGrant(grant);
    setRevocationReason("Audit / elevation window concluded early");
    setIsRevokeModalOpen(true);
  };

  // Submit revocation
  const handleRevokeGrant = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!revokingGrant) return;
    if (!revocationReason.trim()) {
      toast.error("Revocation reason is required");
      return;
    }

    setIsRevoking(true);
    try {
      await apiFetch(`/api/auth/ephemeral-grants/${revokingGrant.id}/revoke`, {
        method: "POST",
        body: {
          revocationReason: revocationReason.trim(),
          revokedBy: "admin",
        },
      });

      toast.success(`Ephemeral grant revoked for ${revokingGrant.granteeUsername}`);
      setIsRevokeModalOpen(false);
      setRevokingGrant(null);
      loadData(true);
    } catch (err: unknown) {
      toast.error(err instanceof Error ? err.message : "Failed to revoke grant");
    } finally {
      setIsRevoking(false);
    }
  };

  // 1-Tap Reap expired grants
  const handleReapExpired = async () => {
    setIsReaping(true);
    try {
      const res = (await apiFetch("/api/auth/ephemeral-grants/reap", {
        method: "POST",
      })) as { reapedCount: number; message: string };

      if (res.reapedCount > 0) {
        toast.success(`Swept and transitioned ${res.reapedCount} expired grants`);
      } else {
        toast.info("All active grants are within their configured TTL");
      }
      loadData(true);
    } catch {
      toast.error("Failed to run expiration sweep");
    } finally {
      setIsReaping(false);
    }
  };

  // Format remaining seconds into HH:MM:SS
  const formatRemaining = (expiresAtStr: string, status: string) => {
    if (status !== "ACTIVE") {
      return status;
    }
    const exp = new Date(expiresAtStr).getTime();
    const now = currentTime.getTime();
    const diffSec = Math.floor((exp - now) / 1000);

    if (diffSec <= 0) {
      return "Expired (Pending sweep)";
    }

    const hours = Math.floor(diffSec / 3600);
    const minutes = Math.floor((diffSec % 3600) / 60);
    const seconds = diffSec % 60;

    if (hours > 0) {
      return `${hours}h ${minutes.toString().padStart(2, "0")}m ${seconds
        .toString()
        .padStart(2, "0")}s`;
    }
    return `${minutes}m ${seconds.toString().padStart(2, "0")}s`;
  };

  // Remaining badge style
  const getRemainingStyle = (expiresAtStr: string, status: string) => {
    if (status === "REVOKED") {
      return "bg-rose-100 text-rose-700 dark:bg-rose-950/50 dark:text-rose-400 border-rose-200 dark:border-rose-900 line-through";
    }
    if (status === "EXPIRED") {
      return "bg-muted text-muted-foreground border-border";
    }
    const exp = new Date(expiresAtStr).getTime();
    const now = currentTime.getTime();
    const diffSec = Math.floor((exp - now) / 1000);

    if (diffSec <= 0) {
      return "bg-muted text-muted-foreground border-border";
    }
    if (diffSec <= 900) {
      // Under 15m
      return "bg-rose-100 text-rose-700 dark:bg-rose-950/60 dark:text-rose-400 border-rose-300 dark:border-rose-800 animate-pulse font-semibold";
    }
    if (diffSec <= 3600) {
      // Under 1 hour
      return "bg-amber-100 text-amber-700 dark:bg-amber-950/60 dark:text-amber-400 border-amber-300 dark:border-amber-800 font-semibold";
    }
    return "bg-emerald-100 text-emerald-800 dark:bg-emerald-950/60 dark:text-emerald-400 border-emerald-300 dark:border-emerald-800 font-medium";
  };

  // Preview expiry time for creation modal
  const previewExpiryTime = useMemo(() => {
    const exp = new Date(currentTime.getTime() + formTtlSeconds * 1000);
    return exp.toLocaleString();
  }, [currentTime, formTtlSeconds]);

  if (loading) {
    return (
      <div className="flex flex-col items-center justify-center min-h-[400px] space-y-4">
        <RefreshCw className="h-8 w-8 animate-spin text-primary" />
        <p className="text-sm font-medium text-muted-foreground">
          Loading Ephemeral Grants & Temporal Delegations…
        </p>
      </div>
    );
  }

  return (
    <div className="space-y-6 pb-16">
      {/* Header */}
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-4 border-b border-border pb-6">
        <div>
          <div className="flex items-center gap-2 mb-1">
            <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-indigo-100 text-indigo-800 dark:bg-indigo-950/60 dark:text-indigo-400 border border-indigo-200 dark:border-indigo-800">
              <ShieldCheck className="h-3.5 w-3.5" />
              Security & Governance
            </span>
            <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-emerald-100 text-emerald-800 dark:bg-emerald-950/60 dark:text-emerald-400 border border-emerald-200 dark:border-emerald-800">
              Zero Perpetual Privilege
            </span>
          </div>
          <h1 className="text-2xl font-bold tracking-tight text-foreground flex items-center gap-2">
            <Timer className="h-6 w-6 text-primary" />
            Temporal Role Delegation & Ephemeral Grants
          </h1>
          <p className="text-sm text-muted-foreground mt-1 max-w-3xl">
            Time-bound privilege elevation with automated Time-To-Live (TTL) expiration. Grant temporary
            capabilities (e.g. <code className="bg-muted px-1.5 py-0.5 rounded text-xs">reports:export</code> during an audit window,
            or <code className="bg-muted px-1.5 py-0.5 rounded text-xs">data_quality:reconcile</code> for support shifts) or delegate full roles without leaving permanent administrative privileges open.
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2.5">
          <Button
            variant="outline"
            size="sm"
            onClick={() => {
              window.location.hash = "#/rbac-matrix";
            }}
            className="flex items-center gap-1.5"
          >
            <KeyRound className="h-4 w-4 text-primary" />
            Permissions Matrix
          </Button>

          <Button
            variant="outline"
            size="sm"
            onClick={handleReapExpired}
            disabled={isReaping}
            className="flex items-center gap-1.5"
            title="Clean sweep overdue grants"
          >
            <Zap className={`h-4 w-4 text-amber-500 ${isReaping ? "animate-spin" : ""}`} />
            Reap Expired (1-Tap)
          </Button>

          <Button
            variant="outline"
            size="sm"
            onClick={() => loadData(false)}
            className="flex items-center gap-1.5"
          >
            <RefreshCw className="h-4 w-4" />
            Refresh
          </Button>

          <Button
            variant="default"
            size="sm"
            onClick={handleOpenCreateModal}
            className="flex items-center gap-1.5 shadow-sm"
          >
            <Plus className="h-4 w-4" />
            New Ephemeral Grant
          </Button>
        </div>
      </div>

      {/* Metrics HUD Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <Card className="border-border">
          <CardContent className="p-4 flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                Active Ephemeral Grants
              </p>
              <div className="flex items-baseline gap-2 mt-1">
                <span className="text-2xl font-bold tracking-tight text-foreground">
                  {stats?.activeCount ?? 0}
                </span>
                <span className="flex items-center gap-1 text-xs text-emerald-600 font-semibold">
                  <span className="relative flex h-2 w-2">
                    <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-emerald-400 opacity-75"></span>
                    <span className="relative inline-flex rounded-full h-2 w-2 bg-emerald-500"></span>
                  </span>
                  Live Elevation
                </span>
              </div>
            </div>
            <div className="p-3 bg-emerald-50 dark:bg-emerald-950/40 rounded-xl border border-emerald-200 dark:border-emerald-800">
              <Unlock className="h-5 w-5 text-emerald-600 dark:text-emerald-400" />
            </div>
          </CardContent>
        </Card>

        <Card className="border-border">
          <CardContent className="p-4 flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                Expiring Soon (&lt; 30m)
              </p>
              <div className="flex items-baseline gap-2 mt-1">
                <span className="text-2xl font-bold tracking-tight text-amber-600">
                  {stats?.expiringSoonCount ?? 0}
                </span>
                <span className="text-xs text-muted-foreground">auto-deactivating</span>
              </div>
            </div>
            <div className="p-3 bg-amber-50 dark:bg-amber-950/40 rounded-xl border border-amber-200 dark:border-amber-800">
              <Clock className="h-5 w-5 text-amber-600 dark:text-amber-400" />
            </div>
          </CardContent>
        </Card>

        <Card className="border-border">
          <CardContent className="p-4 flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                Delegated Roles
              </p>
              <div className="flex items-baseline gap-2 mt-1">
                <span className="text-2xl font-bold tracking-tight text-indigo-600 dark:text-indigo-400">
                  {stats?.roleDelegationsCount ?? 0}
                </span>
                <span className="text-xs text-muted-foreground">
                  of {stats?.totalCount ?? 0} total
                </span>
              </div>
            </div>
            <div className="p-3 bg-indigo-50 dark:bg-indigo-950/40 rounded-xl border border-indigo-200 dark:border-indigo-800">
              <UserCheck className="h-5 w-5 text-indigo-600 dark:text-indigo-400" />
            </div>
          </CardContent>
        </Card>

        <Card className="border-border">
          <CardContent className="p-4 flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                Purged / Revoked
              </p>
              <div className="flex items-baseline gap-2 mt-1">
                <span className="text-2xl font-bold tracking-tight text-muted-foreground">
                  {(stats?.expiredCount ?? 0) + (stats?.revokedCount ?? 0)}
                </span>
                <span className="text-xs text-muted-foreground">
                  ({stats?.expiredCount ?? 0} exp, {stats?.revokedCount ?? 0} rev)
                </span>
              </div>
            </div>
            <div className="p-3 bg-slate-100 dark:bg-slate-800/60 rounded-xl border border-border">
              <Lock className="h-5 w-5 text-muted-foreground" />
            </div>
          </CardContent>
        </Card>
      </div>

      {/* Filter and Search Bar */}
      <Card className="border-border">
        <CardContent className="p-4 flex flex-col md:flex-row md:items-center justify-between gap-4">
          <div className="flex flex-wrap items-center gap-2">
            {/* Status Pills */}
            <div className="flex rounded-lg border border-border p-1 bg-muted/30">
              {(["ALL", "ACTIVE", "EXPIRED", "REVOKED"] as const).map((st) => (
                <button
                  key={st}
                  type="button"
                  onClick={() => setStatusFilter(st)}
                  className={`px-3 py-1 text-xs font-medium rounded-md transition-all cursor-pointer ${
                    statusFilter === st
                      ? "bg-primary text-primary-foreground shadow-xs font-semibold"
                      : "text-muted-foreground hover:text-foreground"
                  }`}
                >
                  {st === "ALL" ? "All Status" : st}
                  {st === "ACTIVE" && stats && stats.activeCount > 0 && (
                    <span className="ml-1 px-1.5 py-0.2 rounded-full text-[10px] bg-emerald-500 text-white">
                      {stats.activeCount}
                    </span>
                  )}
                </button>
              ))}
            </div>

            {/* Type Pills */}
            <div className="flex rounded-lg border border-border p-1 bg-muted/30">
              {(["ALL", "CAPABILITY", "ROLE_DELEGATION"] as const).map((tp) => (
                <button
                  key={tp}
                  type="button"
                  onClick={() => setTypeFilter(tp)}
                  className={`px-3 py-1 text-xs font-medium rounded-md transition-all cursor-pointer ${
                    typeFilter === tp
                      ? "bg-secondary text-secondary-foreground shadow-xs font-semibold"
                      : "text-muted-foreground hover:text-foreground"
                  }`}
                >
                  {tp === "ALL"
                    ? "All Types"
                    : tp === "CAPABILITY"
                    ? "Capabilities"
                    : "Roles"}
                </button>
              ))}
            </div>
          </div>

          <div className="w-full md:w-80">
            <SearchBar
              value={searchQuery}
              onChange={setSearchQuery}
              placeholder="Search user, capability, justification…"
            />
          </div>
        </CardContent>
      </Card>

      {/* Table Section */}
      <Card className="border-border overflow-hidden shadow-xs">
        <div className="overflow-x-auto">
          <table className="w-full text-sm text-left border-collapse">
            <thead className="bg-muted/60 text-xs font-semibold text-muted-foreground uppercase border-b border-border">
              <tr>
                <th className="px-4 py-3.5">Grantee Operator</th>
                <th className="px-4 py-3.5">Elevated Privilege</th>
                <th className="px-4 py-3.5">Live TTL Remaining</th>
                <th className="px-4 py-3.5">Time Window</th>
                <th className="px-4 py-3.5">Business Justification</th>
                <th className="px-4 py-3.5">Status & Governance</th>
                <th className="px-4 py-3.5 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-border">
              {filteredGrants.length === 0 ? (
                <tr>
                  <td colSpan={7} className="px-4 py-12 text-center text-muted-foreground">
                    <div className="flex flex-col items-center justify-center space-y-2">
                      <Timer className="h-8 w-8 text-muted-foreground/60" />
                      <p className="font-medium text-foreground">No ephemeral privilege grants found</p>
                      <p className="text-xs text-muted-foreground max-w-sm">
                        Use the "New Ephemeral Grant" button to provide time-bound privilege elevation for external audits or emergency maintenance.
                      </p>
                    </div>
                  </td>
                </tr>
              ) : (
                filteredGrants.map((grant) => {
                  const remFormatted = formatRemaining(grant.expiresAt, grant.status);
                  const remStyle = getRemainingStyle(grant.expiresAt, grant.status);

                  return (
                    <tr
                      key={grant.id}
                      className="hover:bg-muted/40 transition-colors group"
                    >
                      {/* Grantee */}
                      <td className="px-4 py-3.5">
                        <div className="flex items-center gap-2.5">
                          <div className="w-8 h-8 rounded-full bg-primary/10 text-primary flex items-center justify-center font-bold text-xs uppercase shrink-0">
                            {grant.granteeUsername.slice(0, 2)}
                          </div>
                          <div>
                            <div className="flex items-center gap-1.5 font-semibold text-foreground">
                              <span>{grant.granteeUsername}</span>
                              <CopyButton value={grant.granteeUsername} />
                            </div>
                            <span className="text-[11px] text-muted-foreground flex items-center gap-1">
                              ID: #{grant.id}
                            </span>
                          </div>
                        </div>
                      </td>

                      {/* Privilege */}
                      <td className="px-4 py-3.5">
                        {grant.grantType === "CAPABILITY" ? (
                          <div className="space-y-1">
                            <span className="inline-flex items-center gap-1 px-2.5 py-1 rounded-md text-xs font-mono font-bold bg-blue-100 text-blue-800 dark:bg-blue-950/60 dark:text-blue-300 border border-blue-200 dark:border-blue-800">
                              <Sparkles className="h-3 w-3 text-blue-500" />
                              {grant.capabilityCode}
                            </span>
                            <div className="text-[11px] text-muted-foreground">
                              Atomic Capability Elevation
                            </div>
                          </div>
                        ) : (
                          <div className="space-y-1">
                            <span className="inline-flex items-center gap-1 px-2.5 py-1 rounded-md text-xs font-semibold bg-indigo-100 text-indigo-800 dark:bg-indigo-950/60 dark:text-indigo-300 border border-indigo-200 dark:border-indigo-800">
                              <Layers className="h-3 w-3 text-indigo-500" />
                              {grant.roleName}
                            </span>
                            <div className="text-[11px] text-muted-foreground">
                              Full Role Template Delegation
                            </div>
                          </div>
                        )}
                      </td>

                      {/* Live TTL Remaining */}
                      <td className="px-4 py-3.5">
                        <div className="space-y-1">
                          <span
                            className={`inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs border ${remStyle}`}
                          >
                            <Clock className="h-3 w-3 shrink-0" />
                            {remFormatted}
                          </span>
                          <div className="text-[11px] text-muted-foreground">
                            Configured TTL: {Math.round(grant.ttlSeconds / 60)} mins
                          </div>
                        </div>
                      </td>

                      {/* Time Window */}
                      <td className="px-4 py-3.5">
                        <div className="text-xs space-y-0.5">
                          <div className="text-muted-foreground">
                            <strong className="text-foreground">Starts:</strong>{" "}
                            {new Date(grant.startsAt).toLocaleString(undefined, {
                              month: "short",
                              day: "numeric",
                              hour: "2-digit",
                              minute: "2-digit",
                            })}
                          </div>
                          <div className="text-muted-foreground">
                            <strong className="text-foreground">Expires:</strong>{" "}
                            {new Date(grant.expiresAt).toLocaleString(undefined, {
                              month: "short",
                              day: "numeric",
                              hour: "2-digit",
                              minute: "2-digit",
                            })}
                          </div>
                        </div>
                      </td>

                      {/* Justification */}
                      <td className="px-4 py-3.5 max-w-xs">
                        <div className="text-xs font-medium text-foreground line-clamp-2" title={grant.justification}>
                          {grant.justification}
                        </div>
                        {grant.status === "REVOKED" && grant.revocationReason && (
                          <div className="text-[11px] text-rose-600 dark:text-rose-400 mt-1 italic">
                            Revocation reason: {grant.revocationReason}
                          </div>
                        )}
                      </td>

                      {/* Status & Governance */}
                      <td className="px-4 py-3.5">
                        <div className="space-y-1">
                          {grant.status === "ACTIVE" ? (
                            <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-bold bg-emerald-100 text-emerald-800 dark:bg-emerald-950/60 dark:text-emerald-400 border border-emerald-300 dark:border-emerald-800">
                              <span className="w-1.5 h-1.5 rounded-full bg-emerald-500 animate-pulse"></span>
                              ACTIVE
                            </span>
                          ) : grant.status === "EXPIRED" ? (
                            <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-muted text-muted-foreground border border-border">
                              <Lock className="h-3 w-3" />
                              EXPIRED
                            </span>
                          ) : (
                            <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-rose-100 text-rose-700 dark:bg-rose-950/60 dark:text-rose-400 border border-rose-300 dark:border-rose-800">
                              <XCircle className="h-3 w-3" />
                              REVOKED
                            </span>
                          )}
                          <div className="text-[11px] text-muted-foreground">
                            By: {grant.grantedBy}
                          </div>
                        </div>
                      </td>

                      {/* Actions */}
                      <td className="px-4 py-3.5 text-right">
                        {grant.status === "ACTIVE" ? (
                          <Button
                            variant="destructive"
                            size="sm"
                            onClick={() => handleOpenRevokeModal(grant)}
                            className="text-xs py-1 px-2.5 flex items-center gap-1 ml-auto"
                            title="Revoke privilege immediately"
                          >
                            <Trash2 className="h-3.5 w-3.5" />
                            Revoke
                          </Button>
                        ) : (
                          <span className="text-xs text-muted-foreground italic">
                            Archived
                          </span>
                        )}
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>
      </Card>

      {/* Creation Modal */}
      <Modal
        isOpen={isCreateModalOpen}
        onClose={() => setIsCreateModalOpen(false)}
        title="Elevate Ephemeral Privilege / Role Delegation"
      >
        <form onSubmit={handleCreateGrant} className="space-y-4">
          {/* Grant Type Selector */}
          <div>
            <label className="text-xs font-semibold text-foreground mb-1 block">
              Elevation Modality
            </label>
            <div className="grid grid-cols-2 gap-3">
              <label
                className={`flex items-start gap-2.5 p-3 rounded-lg border cursor-pointer transition-all ${
                  formGrantType === "CAPABILITY"
                    ? "border-primary bg-primary/5 text-primary ring-1 ring-primary"
                    : "border-border hover:bg-muted/40"
                }`}
              >
                <input
                  type="radio"
                  name="grantType"
                  value="CAPABILITY"
                  checked={formGrantType === "CAPABILITY"}
                  onChange={() => setFormGrantType("CAPABILITY")}
                  className="mt-0.5"
                />
                <div>
                  <div className="text-xs font-bold text-foreground">
                    Atomic Capability
                  </div>
                  <div className="text-[11px] text-muted-foreground">
                    Grant single permission (e.g. <code className="text-[10px]">reports:export</code>)
                  </div>
                </div>
              </label>

              <label
                className={`flex items-start gap-2.5 p-3 rounded-lg border cursor-pointer transition-all ${
                  formGrantType === "ROLE_DELEGATION"
                    ? "border-primary bg-primary/5 text-primary ring-1 ring-primary"
                    : "border-border hover:bg-muted/40"
                }`}
              >
                <input
                  type="radio"
                  name="grantType"
                  value="ROLE_DELEGATION"
                  checked={formGrantType === "ROLE_DELEGATION"}
                  onChange={() => setFormGrantType("ROLE_DELEGATION")}
                  className="mt-0.5"
                />
                <div>
                  <div className="text-xs font-bold text-foreground">
                    Role Delegation
                  </div>
                  <div className="text-[11px] text-muted-foreground">
                    Delegate full role bundle (e.g. <code className="text-[10px]">FINANCE_AUDITOR</code>)
                  </div>
                </div>
              </label>
            </div>
          </div>

          {/* Grantee Username */}
          <div>
            <label className="text-xs font-semibold text-foreground mb-1 block">
              Grantee Username <span className="text-rose-500">*</span>
            </label>
            <input
              type="text"
              required
              value={formGrantee}
              onChange={(e) => setFormGrantee(e.target.value)}
              placeholder="e.g. auditor_lead, ops_junior, support_rep"
              className="w-full px-3 py-2 text-sm rounded-md border border-input bg-background focus:ring-2 focus:ring-primary focus:outline-none"
            />
            {/* Suggestions */}
            <div className="flex items-center gap-1.5 mt-1.5 flex-wrap">
              <span className="text-[11px] text-muted-foreground">Quick pick:</span>
              {["auditor_lead", "ops_junior", "support_lead", "admin"].map((u) => (
                <button
                  key={u}
                  type="button"
                  onClick={() => setFormGrantee(u)}
                  className="px-2 py-0.5 text-[10px] rounded bg-muted hover:bg-muted/80 text-foreground transition-all cursor-pointer"
                >
                  {u}
                </button>
              ))}
            </div>
          </div>

          {/* Target Capability / Role */}
          {formGrantType === "CAPABILITY" ? (
            <div>
              <label className="text-xs font-semibold text-foreground mb-1 block">
                Target Capability <span className="text-rose-500">*</span>
              </label>
              <select
                value={formCapabilityCode}
                onChange={(e) => setFormCapabilityCode(e.target.value)}
                className="w-full px-3 py-2 text-sm rounded-md border border-input bg-background focus:ring-2 focus:ring-primary focus:outline-none font-mono text-xs"
              >
                {capabilities.map((c) => (
                  <option key={c.id} value={c.code}>
                    {c.code} — {c.description || `${c.resource} ${c.action}`}
                  </option>
                ))}
              </select>
            </div>
          ) : (
            <div>
              <label className="text-xs font-semibold text-foreground mb-1 block">
                Target Role Template <span className="text-rose-500">*</span>
              </label>
              <select
                value={formRoleName}
                onChange={(e) => setFormRoleName(e.target.value)}
                className="w-full px-3 py-2 text-sm rounded-md border border-input bg-background focus:ring-2 focus:ring-primary focus:outline-none text-xs"
              >
                {roles.map((r) => (
                  <option key={r.id} value={r.name}>
                    {r.name} — {r.description}
                  </option>
                ))}
              </select>
            </div>
          )}

          {/* TTL Duration Presets */}
          <div>
            <label className="text-xs font-semibold text-foreground mb-1 block flex items-center justify-between">
              <span>Time-To-Live (TTL) Duration</span>
              <span className="text-xs text-primary font-bold">
                {Math.round(formTtlSeconds / 60)} minutes
              </span>
            </label>
            <div className="flex flex-wrap gap-1.5 mb-2">
              {TTL_PRESETS.map((p) => (
                <button
                  key={p.seconds}
                  type="button"
                  onClick={() => setFormTtlSeconds(p.seconds)}
                  className={`px-2.5 py-1 text-xs rounded-md border transition-all cursor-pointer ${
                    formTtlSeconds === p.seconds
                      ? "border-primary bg-primary text-primary-foreground font-bold"
                      : "border-border hover:bg-muted text-foreground"
                  }`}
                >
                  {p.label}
                </button>
              ))}
            </div>

            {/* Custom Minutes Input */}
            <div className="flex items-center gap-2">
              <span className="text-xs text-muted-foreground">Custom:</span>
              <input
                type="number"
                min={1}
                max={43200}
                value={Math.round(formTtlSeconds / 60)}
                onChange={(e) => {
                  const val = parseInt(e.target.value, 10);
                  if (!isNaN(val) && val > 0) setFormTtlSeconds(val * 60);
                }}
                className="w-24 px-2 py-1 text-xs rounded border border-input bg-background"
              />
              <span className="text-xs text-muted-foreground">minutes</span>
            </div>

            {/* Live Expiration Preview */}
            <div className="mt-2.5 p-2.5 bg-muted/50 rounded-md border border-border text-xs flex items-center gap-2 text-muted-foreground">
              <Calendar className="h-4 w-4 text-primary shrink-0" />
              <span>
                <strong>Auto-expires at:</strong> {previewExpiryTime}
              </span>
            </div>
          </div>

          {/* Business Justification */}
          <div>
            <label className="text-xs font-semibold text-foreground mb-1 block">
              Business Justification <span className="text-rose-500">*</span>
            </label>
            <textarea
              required
              rows={2}
              value={formJustification}
              onChange={(e) => setFormJustification(e.target.value)}
              placeholder="State the audit ticket, troubleshooting incident, or reason for elevation…"
              className="w-full px-3 py-2 text-sm rounded-md border border-input bg-background focus:ring-2 focus:ring-primary focus:outline-none"
            />
            {/* Common Justification shortcuts */}
            <div className="flex flex-wrap gap-1 mt-1">
              {COMMON_JUSTIFICATIONS.map((just) => (
                <button
                  key={just}
                  type="button"
                  onClick={() => setFormJustification(just)}
                  className="text-[10px] px-2 py-0.5 rounded bg-muted/80 text-muted-foreground hover:text-foreground transition-all cursor-pointer"
                >
                  {just}
                </button>
              ))}
            </div>
          </div>

          {/* Actions */}
          <div className="flex items-center justify-end gap-2 pt-3 border-t border-border">
            <Button
              type="button"
              variant="outline"
              size="sm"
              onClick={() => setIsCreateModalOpen(false)}
            >
              Cancel
            </Button>
            <Button
              type="submit"
              variant="default"
              size="sm"
              disabled={isSubmitting}
              className="flex items-center gap-1.5"
            >
              {isSubmitting ? <RefreshCw className="h-4 w-4 animate-spin" /> : <Timer className="h-4 w-4" />}
              Issue Ephemeral Grant
            </Button>
          </div>
        </form>
      </Modal>

      {/* Revocation Modal */}
      <Modal
        isOpen={isRevokeModalOpen}
        onClose={() => setIsRevokeModalOpen(false)}
        title="Revoke Ephemeral Privilege Early"
      >
        <form onSubmit={handleRevokeGrant} className="space-y-4">
          <div className="p-3 bg-rose-50 dark:bg-rose-950/40 rounded-lg border border-rose-200 dark:border-rose-900 flex items-start gap-3">
            <AlertTriangle className="h-5 w-5 text-rose-600 dark:text-rose-400 shrink-0 mt-0.5" />
            <div className="text-xs space-y-1">
              <p className="font-semibold text-rose-900 dark:text-rose-200">
                Early Administrative Revocation
              </p>
              <p className="text-rose-700 dark:text-rose-400">
                You are about to revoke the{" "}
                <strong>
                  {revokingGrant?.grantType === "CAPABILITY"
                    ? revokingGrant?.capabilityCode
                    : revokingGrant?.roleName}
                </strong>{" "}
                elevation granted to <strong>{revokingGrant?.granteeUsername}</strong>. This action is immediate and will be logged in the immutable security audit log.
              </p>
            </div>
          </div>

          <div>
            <label className="text-xs font-semibold text-foreground mb-1 block">
              Mandatory Revocation Reason <span className="text-rose-500">*</span>
            </label>
            <textarea
              required
              rows={3}
              value={revocationReason}
              onChange={(e) => setRevocationReason(e.target.value)}
              placeholder="e.g. Audit completed ahead of schedule, or access ticket closed…"
              className="w-full px-3 py-2 text-sm rounded-md border border-input bg-background focus:ring-2 focus:ring-primary focus:outline-none"
            />
          </div>

          <div className="flex items-center justify-end gap-2 pt-3 border-t border-border">
            <Button
              type="button"
              variant="outline"
              size="sm"
              onClick={() => setIsRevokeModalOpen(false)}
            >
              Cancel
            </Button>
            <Button
              type="submit"
              variant="destructive"
              size="sm"
              disabled={isRevoking}
              className="flex items-center gap-1.5"
            >
              {isRevoking ? <RefreshCw className="h-4 w-4 animate-spin" /> : <Trash2 className="h-4 w-4" />}
              Confirm Early Revocation
            </Button>
          </div>
        </form>
      </Modal>
    </div>
  );
}
