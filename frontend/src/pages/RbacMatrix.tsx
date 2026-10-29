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
import {
  ShieldCheck,
  ShieldAlert,
  RefreshCw,
  Plus,
  KeyRound,
  Download,
  CheckCircle2,
  Lock,
  Search,
  Filter,
  Sliders,
  Check,
  X,
  Trash2,
  Edit2,
  Copy,
  Zap,
  Info,
  Layers,
  FileSpreadsheet,
  AlertCircle,
  HelpCircle,
  CheckSquare,
  Square,
  ChevronRight,
  Timer,
} from "lucide-react";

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

export interface AuthRoleTemplateCapabilityDTO {
  id?: number;
  roleTemplateId: number;
  capabilityId: number;
}

export interface RbacStatsDTO {
  totalRoles: number;
  totalCapabilities: number;
  totalGrants: number;
  totalResources: number;
  averageGrantsPerRole: number;
  leastPrivilegeIndex: number;
}

export interface RbacMatrixDTO {
  roles: AuthRoleTemplateDTO[];
  capabilities: AuthCapabilityDTO[];
  grantsByRoleId: Record<number, number[]>;
  rawGrants: AuthRoleTemplateCapabilityDTO[];
  stats: RbacStatsDTO;
}

export interface RbacSimulationResult {
  permitted: boolean;
  roleName: string;
  roleTemplateId?: number;
  evaluatedCode: string;
  reason: string;
  matchedCapability?: AuthCapabilityDTO;
  evaluationTimestamp: string;
  username?: string;
  grantedViaEphemeral?: boolean;
  activeEphemeralGrant?: {
    id: number;
    grantType: string;
    granteeUsername: string;
    capabilityCode?: string;
    roleName?: string;
    ttlSeconds: number;
    remainingSeconds?: number;
    justification: string;
    expiresAt: string;
  };
}

export function RbacMatrix() {
  const toast = useToast();

  const [loading, setLoading] = useState(true);
  const [matrix, setMatrix] = useState<RbacMatrixDTO | null>(null);
  const [searchQuery, setSearchQuery] = useState("");
  const [selectedResource, setSelectedResource] = useState<string>("ALL");
  const [togglingCell, setTogglingCell] = useState<string | null>(null);

  // Modals
  const [isRoleModalOpen, setIsRoleModalOpen] = useState(false);
  const [editingRole, setEditingRole] = useState<AuthRoleTemplateDTO | null>(null);
  const [roleForm, setRoleForm] = useState({ name: "", description: "" });
  const [isSavingRole, setIsSavingRole] = useState(false);

  const [isCapabilityModalOpen, setIsCapabilityModalOpen] = useState(false);
  const [capForm, setCapForm] = useState({ resource: "pockets", action: "read", code: "pockets:read", description: "" });
  const [isSavingCap, setIsSavingCap] = useState(false);

  const [isPresetModalOpen, setIsPresetModalOpen] = useState(false);
  const [presetTargetRoleId, setPresetTargetRoleId] = useState<number | null>(null);
  const [selectedPreset, setSelectedPreset] = useState<string>("LEAST_PRIVILEGE");
  const [isApplyingPreset, setIsApplyingPreset] = useState(false);

  const [isSimulatorOpen, setIsSimulatorOpen] = useState(false);
  const [simRoleTemplateId, setSimRoleTemplateId] = useState<number | null>(null);
  const [simCapabilityCode, setSimCapabilityCode] = useState<string>("");
  const [simUsername, setSimUsername] = useState<string>("");
  const [simulating, setSimulating] = useState(false);
  const [simulationResult, setSimulationResult] = useState<RbacSimulationResult | null>(null);

  const loadMatrix = async (silent = false) => {
    if (!silent) setLoading(true);
    try {
      const data = (await apiFetch("/api/auth/rbac/matrix")) as RbacMatrixDTO;
      setMatrix(data);
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to load RBAC permissions matrix";
      toast.error(msg);
    } finally {
      if (!silent) setLoading(false);
    }
  };

  useEffect(() => {
    loadMatrix();
  }, []);

  // Handle cell toggle
  const handleToggle = async (roleId: number, capId: number, currentlyGranted: boolean) => {
    const cellKey = `${roleId}-${capId}`;
    setTogglingCell(cellKey);

    // Optimistic UI update
    setMatrix((prev) => {
      if (!prev) return prev;
      const currentGrants = new Set(prev.grantsByRoleId[roleId] || []);
      if (currentlyGranted) {
        currentGrants.delete(capId);
      } else {
        currentGrants.add(capId);
      }
      return {
        ...prev,
        grantsByRoleId: {
          ...prev.grantsByRoleId,
          [roleId]: Array.from(currentGrants),
        },
      };
    });

    try {
      await apiFetch("/api/auth/rbac/toggle", {
        method: "POST",
        body: {
          roleTemplateId: roleId,
          capabilityId: capId,
          granted: !currentlyGranted,
        },
      });
      toast.success(
        currentlyGranted ? "Capability revoked" : "Capability granted"
      );
    } catch (err: unknown) {
      // Rollback on error
      toast.error("Failed to update permission grant");
      loadMatrix(true);
    } finally {
      setTogglingCell(null);
    }
  };

  // Bulk column actions (grant all / revoke all for a role)
  const handleBulkRoleAction = async (roleId: number, action: "GRANT_ALL" | "REVOKE_ALL") => {
    const role = matrix?.roles.find((r) => r.id === roleId);
    if (!confirm(`Are you sure you want to ${action === "GRANT_ALL" ? "grant all capabilities to" : "revoke all capabilities from"} ${role?.name}?`)) {
      return;
    }

    try {
      await apiFetch("/api/auth/rbac/bulk", {
        method: "POST",
        body: {
          roleTemplateId: roleId,
          action,
        },
      });
      toast.success(`Successfully executed ${action} for ${role?.name}`);
      loadMatrix(true);
    } catch (err: unknown) {
      toast.error("Bulk action failed");
    }
  };

  // Bulk row action (grant capability to all roles / revoke from all)
  const handleBulkCapabilityAction = async (capId: number, grantToAll: boolean) => {
    if (!matrix) return;
    const cap = matrix.capabilities.find((c) => c.id === capId);
    if (!confirm(`Are you sure you want to ${grantToAll ? "GRANT" : "REVOKE"} "${cap?.code}" across ALL role templates?`)) {
      return;
    }

    try {
      for (const role of matrix.roles) {
        const isGranted = (matrix.grantsByRoleId[role.id] || []).includes(capId);
        if (grantToAll && !isGranted) {
          await apiFetch("/api/auth/rbac/toggle", {
            method: "POST",
            body: { roleTemplateId: role.id, capabilityId: capId, granted: true },
          });
        } else if (!grantToAll && isGranted) {
          await apiFetch("/api/auth/rbac/toggle", {
            method: "POST",
            body: { roleTemplateId: role.id, capabilityId: capId, granted: false },
          });
        }
      }
      toast.success(`Updated "${cap?.code}" across all roles`);
      loadMatrix(true);
    } catch (err: unknown) {
      toast.error("Failed to execute bulk capability update");
    }
  };

  // Role CRUD
  const openNewRoleModal = () => {
    setEditingRole(null);
    setRoleForm({ name: "", description: "" });
    setIsRoleModalOpen(true);
  };

  const openEditRoleModal = (role: AuthRoleTemplateDTO) => {
    setEditingRole(role);
    setRoleForm({ name: role.name, description: role.description });
    setIsRoleModalOpen(true);
  };

  const handleSaveRole = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!roleForm.name.trim()) {
      toast.error("Role name is required");
      return;
    }

    setIsSavingRole(true);
    try {
      if (editingRole) {
        await apiFetch(`/api/auth/role-templates/${editingRole.id}`, {
          method: "PUT",
          body: {
            name: roleForm.name.trim().toUpperCase(),
            description: roleForm.description.trim(),
          },
        });
        toast.success("Role template updated");
      } else {
        await apiFetch("/api/auth/role-templates", {
          method: "POST",
          body: {
            name: roleForm.name.trim().toUpperCase(),
            description: roleForm.description.trim(),
          },
        });
        toast.success("Role template created");
      }
      setIsRoleModalOpen(false);
      loadMatrix(true);
    } catch (err: unknown) {
      toast.error(err instanceof Error ? err.message : "Failed to save role template");
    } finally {
      setIsSavingRole(false);
    }
  };

  const handleDeleteRole = async (role: AuthRoleTemplateDTO) => {
    if (role.name === "SUPER_ADMIN") {
      toast.error("Cannot delete root SUPER_ADMIN template");
      return;
    }
    if (!confirm(`Are you sure you want to delete role template "${role.name}"? This removes all its capability grants.`)) {
      return;
    }

    try {
      await apiFetch(`/api/auth/role-templates/${role.id}`, {
        method: "DELETE",
      });
      toast.success("Role template removed");
      loadMatrix(true);
    } catch (err: unknown) {
      toast.error("Failed to delete role template");
    }
  };

  // Capability Creation
  const openNewCapModal = () => {
    setCapForm({
      resource: "pockets",
      action: "read",
      code: "pockets:read",
      description: "",
    });
    setIsCapabilityModalOpen(true);
  };

  const handleCapResourceChange = (res: string) => {
    const code = `${res.trim().toLowerCase()}:${capForm.action.trim().toLowerCase()}`;
    setCapForm((prev) => ({ ...prev, resource: res, code }));
  };

  const handleCapActionChange = (action: string) => {
    const code = `${capForm.resource.trim().toLowerCase()}:${action.trim().toLowerCase()}`;
    setCapForm((prev) => ({ ...prev, action, code }));
  };

  const handleSaveCapability = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!capForm.code.trim() || !capForm.resource.trim() || !capForm.action.trim()) {
      toast.error("All capability fields are required");
      return;
    }

    setIsSavingCap(true);
    try {
      await apiFetch("/api/auth/capabilities", {
        method: "POST",
        body: {
          code: capForm.code.trim().toLowerCase(),
          resource: capForm.resource.trim().toLowerCase(),
          action: capForm.action.trim().toLowerCase(),
          description: capForm.description.trim(),
        },
      });
      toast.success("Granular capability registered");
      setIsCapabilityModalOpen(false);
      loadMatrix(true);
    } catch (err: unknown) {
      toast.error(err instanceof Error ? err.message : "Failed to create capability");
    } finally {
      setIsSavingCap(false);
    }
  };

  // Presets
  const openPresetModal = (roleId?: number) => {
    setPresetTargetRoleId(roleId ?? matrix?.roles[0]?.id ?? null);
    setSelectedPreset("LEAST_PRIVILEGE");
    setIsPresetModalOpen(true);
  };

  const handleApplyPreset = async () => {
    if (!presetTargetRoleId) {
      toast.error("Please select a target role");
      return;
    }

    setIsApplyingPreset(true);
    try {
      await apiFetch("/api/auth/rbac/presets", {
        method: "POST",
        body: {
          roleTemplateId: presetTargetRoleId,
          presetKey: selectedPreset,
        },
      });
      toast.success(`Applied ${selectedPreset} preset`);
      setIsPresetModalOpen(false);
      loadMatrix(true);
    } catch (err: unknown) {
      toast.error("Failed to apply governance preset");
    } finally {
      setIsApplyingPreset(false);
    }
  };

  // Simulator
  const openSimulator = () => {
    if (matrix && matrix.roles.length > 0 && !simRoleTemplateId) {
      setSimRoleTemplateId(matrix.roles[0].id);
    }
    if (matrix && matrix.capabilities.length > 0 && !simCapabilityCode) {
      setSimCapabilityCode(matrix.capabilities[0].code);
    }
    setSimulationResult(null);
    setIsSimulatorOpen(true);
  };

  const handleRunSimulation = async () => {
    if (!simRoleTemplateId || !simCapabilityCode.trim()) {
      toast.error("Please select a role and capability code");
      return;
    }

    setSimulating(true);
    try {
      const res = (await apiFetch("/api/auth/rbac/simulate", {
        method: "POST",
        body: {
          roleTemplateId: simRoleTemplateId,
          capabilityCode: simCapabilityCode.trim(),
          username: simUsername.trim() || undefined,
        },
      })) as RbacSimulationResult;
      setSimulationResult(res);
    } catch (err: unknown) {
      toast.error("Simulation failed");
    } finally {
      setSimulating(false);
    }
  };

  // Export Matrix
  const handleExportMatrixJson = () => {
    if (!matrix) return;
    const blob = new Blob([JSON.stringify(matrix, null, 2)], {
      type: "application/json",
    });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = `peggy_rbac_permissions_matrix_${new Date().toISOString().slice(0, 10)}.json`;
    a.click();
    URL.revokeObjectURL(url);
    toast.success("Exported RBAC Permissions Matrix JSON");
  };

  // Filtered Capabilities
  const resourcesList = useMemo(() => {
    if (!matrix) return [];
    const set = new Set<string>();
    matrix.capabilities.forEach((c) => set.add(c.resource));
    return Array.from(set).sort();
  }, [matrix]);

  const filteredCapabilities = useMemo(() => {
    if (!matrix) return [];
    return matrix.capabilities.filter((c) => {
      const matchesSearch =
        c.code.toLowerCase().includes(searchQuery.toLowerCase()) ||
        c.resource.toLowerCase().includes(searchQuery.toLowerCase()) ||
        c.action.toLowerCase().includes(searchQuery.toLowerCase()) ||
        (c.description && c.description.toLowerCase().includes(searchQuery.toLowerCase()));

      const matchesResource =
        selectedResource === "ALL" || c.resource.toLowerCase() === selectedResource.toLowerCase();

      return matchesSearch && matchesResource;
    });
  }, [matrix, searchQuery, selectedResource]);

  // Group capabilities by resource for matrix display
  const capabilitiesByResource = useMemo(() => {
    const map = new Map<string, AuthCapabilityDTO[]>();
    filteredCapabilities.forEach((cap) => {
      const list = map.get(cap.resource) || [];
      list.push(cap);
      map.set(cap.resource, list);
    });
    return map;
  }, [filteredCapabilities]);

  if (loading) {
    return (
      <div className="flex flex-col items-center justify-center min-h-[400px] space-y-4">
        <RefreshCw className="h-8 w-8 animate-spin text-primary" />
        <p className="text-sm font-medium text-muted-foreground">Loading Granular RBAC Permissions Matrix…</p>
      </div>
    );
  }

  const stats = matrix?.stats;

  return (
    <div className="space-y-6 pb-16">
      {/* Header Section */}
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-4 border-b border-border pb-6">
        <div>
          <div className="flex items-center gap-2 mb-1">
            <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-emerald-100 text-emerald-800 dark:bg-emerald-950/60 dark:text-emerald-400 border border-emerald-200 dark:border-emerald-800">
              <ShieldCheck className="h-3.5 w-3.5" />
              Security Governance
            </span>
            <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-blue-100 text-blue-800 dark:bg-blue-950/60 dark:text-blue-400 border border-blue-200 dark:border-blue-800">
              Money Management Isolation
            </span>
          </div>
          <h1 className="text-2xl font-bold tracking-tight text-foreground flex items-center gap-2">
            <KeyRound className="h-6 w-6 text-primary" />
            Granular RBAC Permissions Matrix
          </h1>
          <p className="text-sm text-muted-foreground mt-1 max-w-3xl">
            Customizable authorization matrix governing fine-grained action assignment (e.g., <code className="bg-muted px-1.5 py-0.5 rounded text-xs">pockets:read</code>, <code className="bg-muted px-1.5 py-0.5 rounded text-xs">users:write</code>, <code className="bg-muted px-1.5 py-0.5 rounded text-xs">reports:export</code>) across Peggy platform administrative role templates.
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2.5">
          <Button
            variant="default"
            size="sm"
            onClick={() => {
              window.location.hash = "#/ephemeral-grants";
            }}
            className="flex items-center gap-1.5 bg-indigo-600 hover:bg-indigo-700 text-white shadow-sm"
          >
            <Timer className="h-4 w-4" />
            Ephemeral Grants & TTL
          </Button>

          <Button
            variant="outline"
            size="sm"
            onClick={openSimulator}
            className="flex items-center gap-1.5"
          >
            <ShieldAlert className="h-4 w-4 text-amber-500" />
            Policy Simulator
          </Button>

          <Button
            variant="outline"
            size="sm"
            onClick={() => openPresetModal()}
            className="flex items-center gap-1.5"
          >
            <Sliders className="h-4 w-4 text-indigo-500" />
            Presets
          </Button>

          <Button
            variant="outline"
            size="sm"
            onClick={openNewCapModal}
            className="flex items-center gap-1.5"
          >
            <Plus className="h-4 w-4" />
            New Capability
          </Button>

          <Button
            variant="default"
            size="sm"
            onClick={openNewRoleModal}
            className="flex items-center gap-1.5 shadow-sm"
          >
            <Plus className="h-4 w-4" />
            New Role
          </Button>

          <Button
            variant="outline"
            size="sm"
            onClick={handleExportMatrixJson}
            title="Export Matrix JSON"
            className="p-2"
          >
            <Download className="h-4 w-4" />
          </Button>

          <Button
            variant="outline"
            size="sm"
            onClick={() => loadMatrix()}
            title="Refresh Matrix"
            className="p-2"
          >
            <RefreshCw className="h-4 w-4" />
          </Button>
        </div>
      </div>

      {/* KPI Stats Ribbon */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <Card className="border border-border/60 shadow-xs bg-card/60 backdrop-blur-xs">
          <CardContent className="p-4 flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                Role Templates
              </p>
              <h3 className="text-2xl font-bold mt-1 text-foreground">
                {stats?.totalRoles ?? matrix?.roles.length ?? 0}
              </h3>
              <p className="text-xs text-muted-foreground mt-0.5">
                Active administrative profiles
              </p>
            </div>
            <div className="h-10 w-10 rounded-lg bg-blue-500/10 flex items-center justify-center text-blue-600 dark:text-blue-400">
              <Layers className="h-5 w-5" />
            </div>
          </CardContent>
        </Card>

        <Card className="border border-border/60 shadow-xs bg-card/60 backdrop-blur-xs">
          <CardContent className="p-4 flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                Granular Capabilities
              </p>
              <h3 className="text-2xl font-bold mt-1 text-foreground">
                {stats?.totalCapabilities ?? matrix?.capabilities.length ?? 0}
              </h3>
              <p className="text-xs text-muted-foreground mt-0.5">
                Across {stats?.totalResources ?? resourcesList.length} functional domains
              </p>
            </div>
            <div className="h-10 w-10 rounded-lg bg-indigo-500/10 flex items-center justify-center text-indigo-600 dark:text-indigo-400">
              <KeyRound className="h-5 w-5" />
            </div>
          </CardContent>
        </Card>

        <Card className="border border-border/60 shadow-xs bg-card/60 backdrop-blur-xs">
          <CardContent className="p-4 flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                Active Grants
              </p>
              <h3 className="text-2xl font-bold mt-1 text-foreground">
                {stats?.totalGrants ?? 0}
              </h3>
              <p className="text-xs text-muted-foreground mt-0.5">
                Avg {stats?.averageGrantsPerRole ?? 0} grants per template
              </p>
            </div>
            <div className="h-10 w-10 rounded-lg bg-emerald-500/10 flex items-center justify-center text-emerald-600 dark:text-emerald-400">
              <CheckCircle2 className="h-5 w-5" />
            </div>
          </CardContent>
        </Card>

        <Card className="border border-border/60 shadow-xs bg-card/60 backdrop-blur-xs">
          <CardContent className="p-4 flex items-center justify-between">
            <div>
              <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                Least Privilege Index
              </p>
              <div className="flex items-baseline gap-2 mt-1">
                <h3 className="text-2xl font-bold text-foreground">
                  {stats?.leastPrivilegeIndex ?? 100}%
                </h3>
                <span className="text-xs font-semibold px-1.5 py-0.5 rounded bg-emerald-100 text-emerald-800 dark:bg-emerald-950/60 dark:text-emerald-400">
                  Strict
                </span>
              </div>
              <p className="text-xs text-muted-foreground mt-0.5">
                Surface area reduction posture
              </p>
            </div>
            <div className="h-10 w-10 rounded-lg bg-amber-500/10 flex items-center justify-center text-amber-600 dark:text-amber-400">
              <ShieldCheck className="h-5 w-5" />
            </div>
          </CardContent>
        </Card>
      </div>

      {/* Filter and Search Bar */}
      <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-4 bg-card/40 p-3 rounded-lg border border-border/60">
        <div className="flex items-center gap-2 flex-1 max-w-md">
          <SearchBar
            value={searchQuery}
            onChange={setSearchQuery}
            placeholder="Search capability code, resource, or action..."
          />
        </div>

        <div className="flex flex-wrap items-center gap-1.5">
          <span className="text-xs font-medium text-muted-foreground mr-1 flex items-center gap-1">
            <Filter className="h-3 w-3" />
            Domain:
          </span>
          <button
            onClick={() => setSelectedResource("ALL")}
            className={`px-2.5 py-1 rounded-md text-xs font-medium transition-colors cursor-pointer ${
              selectedResource === "ALL"
                ? "bg-primary text-primary-foreground shadow-xs"
                : "bg-muted hover:bg-accent text-muted-foreground hover:text-foreground"
            }`}
          >
            All ({matrix?.capabilities.length || 0})
          </button>
          {resourcesList.map((res) => {
            const count = matrix?.capabilities.filter((c) => c.resource === res).length || 0;
            return (
              <button
                key={res}
                onClick={() => setSelectedResource(res)}
                className={`px-2.5 py-1 rounded-md text-xs font-medium transition-colors cursor-pointer capitalize ${
                  selectedResource === res
                    ? "bg-primary text-primary-foreground shadow-xs"
                    : "bg-muted hover:bg-accent text-muted-foreground hover:text-foreground"
                }`}
              >
                {res} ({count})
              </button>
            );
          })}
        </div>
      </div>

      {/* Permissions Matrix Grid Table */}
      <Card className="border border-border/80 shadow-sm overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-sm border-collapse">
            <thead>
              <tr className="bg-muted/80 border-b border-border text-left">
                {/* Capability Column Header */}
                <th className="p-3.5 pl-4 font-semibold text-foreground min-w-[320px] max-w-[380px] sticky left-0 z-20 bg-muted/95 backdrop-blur-xs border-r border-border">
                  <div className="flex items-center justify-between">
                    <span className="text-xs uppercase tracking-wider text-muted-foreground font-bold">
                      Capability / Action Domain
                    </span>
                    <span className="text-xs text-muted-foreground font-normal">
                      {filteredCapabilities.length} shown
                    </span>
                  </div>
                </th>

                {/* Role Template Columns */}
                {matrix?.roles.map((role) => {
                  const roleGrantsCount = (matrix.grantsByRoleId[role.id] || []).length;
                  return (
                    <th
                      key={role.id}
                      className="p-3 font-semibold text-foreground text-center min-w-[170px] border-r border-border last:border-r-0 bg-muted/60"
                    >
                      <div className="flex flex-col items-center gap-1.5">
                        <div className="flex items-center gap-1.5">
                          <span
                            className="font-bold text-xs tracking-tight text-foreground truncate max-w-[130px]"
                            title={role.description || role.name}
                          >
                            {role.name}
                          </span>
                          <button
                            onClick={() => openEditRoleModal(role)}
                            className="text-muted-foreground hover:text-foreground transition-colors p-0.5"
                            title="Edit Role Template"
                          >
                            <Edit2 className="h-3 w-3" />
                          </button>
                          {role.name !== "SUPER_ADMIN" && (
                            <button
                              onClick={() => handleDeleteRole(role)}
                              className="text-muted-foreground hover:text-destructive transition-colors p-0.5"
                              title="Delete Role Template"
                            >
                              <Trash2 className="h-3 w-3" />
                            </button>
                          )}
                        </div>

                        <div className="flex items-center gap-1">
                          <span className="text-[10px] text-muted-foreground font-normal px-1.5 py-0.2 rounded bg-background/80 border border-border/60">
                            {roleGrantsCount} grants
                          </span>
                        </div>

                        {/* Column Quick Actions */}
                        <div className="flex items-center gap-1 pt-1">
                          <button
                            onClick={() => handleBulkRoleAction(role.id, "GRANT_ALL")}
                            className="text-[10px] px-1.5 py-0.5 rounded bg-emerald-50 text-emerald-700 hover:bg-emerald-100 dark:bg-emerald-950/50 dark:text-emerald-400 font-medium transition-colors"
                            title="Grant all capabilities to this role"
                          >
                            All
                          </button>
                          <button
                            onClick={() => handleBulkRoleAction(role.id, "REVOKE_ALL")}
                            className="text-[10px] px-1.5 py-0.5 rounded bg-red-50 text-red-700 hover:bg-red-100 dark:bg-red-950/50 dark:text-red-400 font-medium transition-colors"
                            title="Revoke all capabilities from this role"
                          >
                            None
                          </button>
                          <button
                            onClick={() => openPresetModal(role.id)}
                            className="text-[10px] px-1.5 py-0.5 rounded bg-indigo-50 text-indigo-700 hover:bg-indigo-100 dark:bg-indigo-950/50 dark:text-indigo-400 font-medium transition-colors"
                            title="Apply governance preset"
                          >
                            Preset
                          </button>
                        </div>
                      </div>
                    </th>
                  );
                })}
              </tr>
            </thead>

            <tbody className="divide-y divide-border">
              {Array.from(capabilitiesByResource.entries()).map(([resource, caps]) => (
                <div key={resource} style={{ display: "contents" }}>
                  {/* Resource Section Divider Row */}
                  <tr className="bg-accent/40 font-semibold text-xs text-foreground uppercase tracking-wider">
                    <td
                      colSpan={1 + (matrix?.roles.length || 0)}
                      className="p-2.5 pl-4 bg-muted/40 border-y border-border"
                    >
                      <div className="flex items-center justify-between">
                        <span className="flex items-center gap-2 font-bold text-foreground capitalize">
                          <Layers className="h-3.5 w-3.5 text-primary" />
                          {resource} Domain
                          <span className="text-[11px] font-normal lowercase text-muted-foreground">
                            ({caps.length} capabilities)
                          </span>
                        </span>
                      </div>
                    </td>
                  </tr>

                  {/* Capability Rows */}
                  {caps.map((cap) => (
                    <tr
                      key={cap.id}
                      className="hover:bg-accent/20 transition-colors group"
                    >
                      {/* Capability Metadata Cell */}
                      <td className="p-3 pl-4 sticky left-0 z-10 bg-card group-hover:bg-muted/40 transition-colors border-r border-border max-w-[380px]">
                        <div className="flex items-start justify-between gap-2">
                          <div className="min-w-0">
                            <div className="flex items-center gap-1.5 flex-wrap">
                              <span className="font-mono text-xs font-bold text-foreground bg-muted/80 px-1.5 py-0.5 rounded border border-border/60">
                                {cap.code}
                              </span>
                              <span className="text-[10px] font-medium px-1.5 py-0.2 rounded uppercase bg-blue-50 text-blue-700 dark:bg-blue-950/50 dark:text-blue-400 border border-blue-200/50">
                                {cap.action}
                              </span>
                            </div>
                            {cap.description && (
                              <p className="text-xs text-muted-foreground mt-1 line-clamp-2 leading-relaxed">
                                {cap.description}
                              </p>
                            )}
                          </div>

                          {/* Row tools: Grant/Revoke to all roles */}
                          <div className="shrink-0 flex items-center gap-0.5 opacity-0 group-hover:opacity-100 transition-opacity">
                            <button
                              onClick={() => handleBulkCapabilityAction(cap.id, true)}
                              className="p-1 rounded text-muted-foreground hover:text-emerald-600 hover:bg-emerald-50 dark:hover:bg-emerald-950/50"
                              title="Grant this capability to ALL roles"
                            >
                              <CheckSquare className="h-3.5 w-3.5" />
                            </button>
                            <button
                              onClick={() => handleBulkCapabilityAction(cap.id, false)}
                              className="p-1 rounded text-muted-foreground hover:text-red-600 hover:bg-red-50 dark:hover:bg-red-950/50"
                              title="Revoke this capability from ALL roles"
                            >
                              <Square className="h-3.5 w-3.5" />
                            </button>
                          </div>
                        </div>
                      </td>

                      {/* Matrix Toggle Cells */}
                      {matrix?.roles.map((role) => {
                        const isGranted = (matrix.grantsByRoleId[role.id] || []).includes(cap.id);
                        const cellKey = `${role.id}-${cap.id}`;
                        const isMutating = togglingCell === cellKey;

                        return (
                          <td
                            key={role.id}
                            className="p-2.5 text-center border-r border-border last:border-r-0 align-middle"
                          >
                            <button
                              type="button"
                              disabled={isMutating}
                              onClick={() => handleToggle(role.id, cap.id, isGranted)}
                              className={`group/btn inline-flex items-center justify-center gap-1.5 px-3 py-1.5 rounded-md text-xs font-medium transition-all cursor-pointer w-28 ${
                                isGranted
                                  ? "bg-emerald-500/15 text-emerald-700 dark:text-emerald-400 hover:bg-emerald-500/25 border border-emerald-500/30 shadow-2xs"
                                  : "bg-muted/60 text-muted-foreground hover:bg-muted/90 border border-transparent opacity-60 hover:opacity-100"
                              }`}
                              title={`${role.name} → ${cap.code}: ${isGranted ? "Granted (Click to revoke)" : "Denied (Click to grant)"}`}
                            >
                              {isMutating ? (
                                <RefreshCw className="h-3.5 w-3.5 animate-spin text-muted-foreground" />
                              ) : isGranted ? (
                                <>
                                  <Check className="h-3.5 w-3.5 text-emerald-600 dark:text-emerald-400 shrink-0" />
                                  <span className="font-semibold">Granted</span>
                                </>
                              ) : (
                                <>
                                  <Lock className="h-3 w-3 text-muted-foreground shrink-0" />
                                  <span>Denied</span>
                                </>
                              )}
                            </button>
                          </td>
                        );
                      })}
                    </tr>
                  ))}
                </div>
              ))}
            </tbody>
          </table>
        </div>
      </Card>

      {/* Role Template Modal (Create / Edit) */}
      <Modal
        isOpen={isRoleModalOpen}
        onClose={() => setIsRoleModalOpen(false)}
        title={editingRole ? `Edit Role: ${editingRole.name}` : "Create New Role Template"}
      >
        <form onSubmit={handleSaveRole} className="space-y-4">
          <div>
            <label className="block text-xs font-semibold text-foreground uppercase tracking-wider mb-1.5">
              Role Template Name *
            </label>
            <input
              type="text"
              required
              disabled={editingRole?.name === "SUPER_ADMIN"}
              value={roleForm.name}
              onChange={(e) => setRoleForm((prev) => ({ ...prev, name: e.target.value }))}
              placeholder="e.g. COMPLIANCE_OFFICER, AUDIT_MANAGER"
              className="w-full px-3 py-2 text-sm bg-background border border-border rounded-md uppercase font-mono tracking-wide focus:outline-none focus:ring-2 focus:ring-primary/40"
            />
            <p className="text-xs text-muted-foreground mt-1">
              Standard format uppercase with underscores.
            </p>
          </div>

          <div>
            <label className="block text-xs font-semibold text-foreground uppercase tracking-wider mb-1.5">
              Description *
            </label>
            <textarea
              required
              rows={3}
              value={roleForm.description}
              onChange={(e) => setRoleForm((prev) => ({ ...prev, description: e.target.value }))}
              placeholder="Summarize the operational responsibilities and scope of this role template..."
              className="w-full px-3 py-2 text-sm bg-background border border-border rounded-md focus:outline-none focus:ring-2 focus:ring-primary/40 leading-relaxed"
            />
          </div>

          <div className="flex justify-end gap-2 pt-2 border-t border-border">
            <Button
              type="button"
              variant="outline"
              onClick={() => setIsRoleModalOpen(false)}
            >
              Cancel
            </Button>
            <Button type="submit" disabled={isSavingRole}>
              {isSavingRole ? "Saving…" : editingRole ? "Update Role" : "Create Role"}
            </Button>
          </div>
        </form>
      </Modal>

      {/* Register Custom Capability Modal */}
      <Modal
        isOpen={isCapabilityModalOpen}
        onClose={() => setIsCapabilityModalOpen(false)}
        title="Register Granular Capability"
      >
        <form onSubmit={handleSaveCapability} className="space-y-4">
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-xs font-semibold text-foreground uppercase tracking-wider mb-1.5">
                Resource Domain *
              </label>
              <input
                type="text"
                required
                value={capForm.resource}
                onChange={(e) => handleCapResourceChange(e.target.value)}
                placeholder="e.g. pockets, users, reports"
                className="w-full px-3 py-2 text-sm bg-background border border-border rounded-md lowercase font-mono focus:outline-none focus:ring-2 focus:ring-primary/40"
              />
            </div>

            <div>
              <label className="block text-xs font-semibold text-foreground uppercase tracking-wider mb-1.5">
                Action *
              </label>
              <input
                type="text"
                required
                value={capForm.action}
                onChange={(e) => handleCapActionChange(e.target.value)}
                placeholder="e.g. read, write, export, audit"
                className="w-full px-3 py-2 text-sm bg-background border border-border rounded-md lowercase font-mono focus:outline-none focus:ring-2 focus:ring-primary/40"
              />
            </div>
          </div>

          <div>
            <label className="block text-xs font-semibold text-foreground uppercase tracking-wider mb-1.5">
              Capability Code *
            </label>
            <input
              type="text"
              required
              value={capForm.code}
              onChange={(e) => setCapForm((prev) => ({ ...prev, code: e.target.value }))}
              placeholder="e.g. reports:export"
              className="w-full px-3 py-2 text-sm bg-background border border-border rounded-md font-mono lowercase tracking-wide focus:outline-none focus:ring-2 focus:ring-primary/40"
            />
            <p className="text-xs text-muted-foreground mt-1">
              Standard identifier used in programmatic code authorization checks.
            </p>
          </div>

          <div>
            <label className="block text-xs font-semibold text-foreground uppercase tracking-wider mb-1.5">
              Description
            </label>
            <textarea
              rows={2}
              value={capForm.description}
              onChange={(e) => setCapForm((prev) => ({ ...prev, description: e.target.value }))}
              placeholder="What access does this permission grant?"
              className="w-full px-3 py-2 text-sm bg-background border border-border rounded-md focus:outline-none focus:ring-2 focus:ring-primary/40"
            />
          </div>

          <div className="flex justify-end gap-2 pt-2 border-t border-border">
            <Button
              type="button"
              variant="outline"
              onClick={() => setIsCapabilityModalOpen(false)}
            >
              Cancel
            </Button>
            <Button type="submit" disabled={isSavingCap}>
              {isSavingCap ? "Registering…" : "Register Capability"}
            </Button>
          </div>
        </form>
      </Modal>

      {/* Governance Presets Modal */}
      <Modal
        isOpen={isPresetModalOpen}
        onClose={() => setIsPresetModalOpen(false)}
        title="Apply Governance Preset"
      >
        <div className="space-y-4">
          <div>
            <label className="block text-xs font-semibold text-foreground uppercase tracking-wider mb-1.5">
              Target Role Template *
            </label>
            <select
              value={presetTargetRoleId ?? ""}
              onChange={(e) => setPresetTargetRoleId(Number(e.target.value))}
              className="w-full px-3 py-2 text-sm bg-background border border-border rounded-md focus:outline-none focus:ring-2 focus:ring-primary/40 font-medium"
            >
              {matrix?.roles.map((r) => (
                <option key={r.id} value={r.id}>
                  {r.name}
                </option>
              ))}
            </select>
          </div>

          <div>
            <label className="block text-xs font-semibold text-foreground uppercase tracking-wider mb-1.5">
              Standard Governance Profile *
            </label>
            <div className="grid grid-cols-1 gap-2">
              {[
                {
                  id: "LEAST_PRIVILEGE",
                  title: "Least Privilege (Read Only)",
                  desc: "Grants safe read-only access across pockets, reports, rules, and master data.",
                },
                {
                  id: "AUDITOR",
                  title: "Financial Auditor",
                  desc: "Read and export access for ledgers, reports, data quality checks, and compliance logs.",
                },
                {
                  id: "MODERATOR",
                  title: "Operations Moderator",
                  desc: "Moderates pockets, reviews users, manages rules, and approves crowdsourced master data.",
                },
                {
                  id: "SUPPORT",
                  title: "Customer Support",
                  desc: "Lookup permissions for users, pockets, and transaction ledgers.",
                },
                {
                  id: "FULL_ADMIN",
                  title: "Full Administrator",
                  desc: "Grants 100% of capabilities in the governance matrix.",
                },
                {
                  id: "ZERO_TRUST",
                  title: "Zero Trust Reset",
                  desc: "Revokes all capabilities from this role template.",
                },
              ].map((p) => (
                <div
                  key={p.id}
                  onClick={() => setSelectedPreset(p.id)}
                  className={`p-3 rounded-lg border cursor-pointer transition-all ${
                    selectedPreset === p.id
                      ? "border-primary bg-primary/10 shadow-xs"
                      : "border-border hover:bg-accent/40"
                  }`}
                >
                  <div className="flex items-center justify-between">
                    <span className="font-semibold text-xs text-foreground">
                      {p.title}
                    </span>
                    <span className="text-[10px] font-mono text-muted-foreground uppercase">
                      {p.id}
                    </span>
                  </div>
                  <p className="text-xs text-muted-foreground mt-1">
                    {p.desc}
                  </p>
                </div>
              ))}
            </div>
          </div>

          <div className="flex justify-end gap-2 pt-3 border-t border-border">
            <Button
              type="button"
              variant="outline"
              onClick={() => setIsPresetModalOpen(false)}
            >
              Cancel
            </Button>
            <Button
              onClick={handleApplyPreset}
              disabled={isApplyingPreset}
              className="bg-primary text-primary-foreground"
            >
              {isApplyingPreset ? "Applying…" : "Apply Preset Profile"}
            </Button>
          </div>
        </div>
      </Modal>

      {/* Policy Simulator & Policy Checker Modal */}
      <Modal
        isOpen={isSimulatorOpen}
        onClose={() => setIsSimulatorOpen(false)}
        title="RBAC Policy Authorization Simulator"
      >
        <div className="space-y-4">
          <p className="text-xs text-muted-foreground">
            Test and verify whether a specific role template possesses permission rights to execute a given action without modifying active production grants.
          </p>

          <div className="grid grid-cols-1 md:grid-cols-3 gap-3">
            <div>
              <label className="block text-xs font-semibold text-foreground uppercase tracking-wider mb-1.5">
                Role Template
              </label>
              <select
                value={simRoleTemplateId ?? ""}
                onChange={(e) => setSimRoleTemplateId(Number(e.target.value))}
                className="w-full px-3 py-2 text-sm bg-background border border-border rounded-md font-medium"
              >
                {matrix?.roles.map((r) => (
                  <option key={r.id} value={r.id}>
                    {r.name}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label className="block text-xs font-semibold text-foreground uppercase tracking-wider mb-1.5">
                Capability Code
              </label>
              <input
                type="text"
                list="capabilitiesList"
                value={simCapabilityCode}
                onChange={(e) => setSimCapabilityCode(e.target.value)}
                placeholder="e.g. reports:export"
                className="w-full px-3 py-2 text-sm bg-background border border-border rounded-md font-mono text-xs"
              />
              <datalist id="capabilitiesList">
                {matrix?.capabilities.map((c) => (
                  <option key={c.id} value={c.code} />
                ))}
              </datalist>
            </div>

            <div>
              <label className="block text-xs font-semibold text-foreground uppercase tracking-wider mb-1.5">
                Grantee Username (Optional)
              </label>
              <input
                type="text"
                value={simUsername}
                onChange={(e) => setSimUsername(e.target.value)}
                placeholder="e.g. auditor_lead (checks active TTL)"
                className="w-full px-3 py-2 text-sm bg-background border border-border rounded-md text-xs"
              />
            </div>
          </div>

          <div className="flex justify-end">
            <Button
              onClick={handleRunSimulation}
              disabled={simulating}
              className="flex items-center gap-1.5"
            >
              {simulating ? (
                <RefreshCw className="h-4 w-4 animate-spin" />
              ) : (
                <Zap className="h-4 w-4" />
              )}
              Evaluate Policy
            </Button>
          </div>

          {/* Simulation Output Card */}
          {simulationResult && (
            <div
              className={`p-4 rounded-lg border transition-all mt-4 ${
                simulationResult.permitted
                  ? "bg-emerald-500/10 border-emerald-500/40 text-emerald-950 dark:text-emerald-200"
                  : "bg-red-500/10 border-red-500/40 text-red-950 dark:text-red-200"
              }`}
            >
              <div className="flex items-center justify-between mb-2">
                <span className="flex items-center gap-1.5 font-bold text-sm">
                  {simulationResult.permitted ? (
                    <>
                      <CheckCircle2 className="h-5 w-5 text-emerald-600 dark:text-emerald-400" />
                      ACCESS GRANTED
                    </>
                  ) : (
                    <>
                      <ShieldAlert className="h-5 w-5 text-red-600 dark:text-red-400" />
                      ACCESS DENIED
                    </>
                  )}
                </span>
                <span className="text-[10px] font-mono text-muted-foreground">
                  {simulationResult.evaluationTimestamp.slice(11, 19)}
                </span>
              </div>

              <div className="space-y-1 text-xs">
                <p>
                  <strong>Role:</strong> {simulationResult.roleName}
                  {simulationResult.username && (
                    <span className="ml-2 text-muted-foreground font-normal">
                      (User: {simulationResult.username})
                    </span>
                  )}
                </p>
                <p>
                  <strong>Target Code:</strong>{" "}
                  <code className="bg-background/80 px-1 py-0.5 rounded font-mono">
                    {simulationResult.evaluatedCode}
                  </code>
                </p>
                {simulationResult.grantedViaEphemeral && (
                  <div className="my-1.5 p-2 rounded bg-indigo-50 dark:bg-indigo-950/60 border border-indigo-200 dark:border-indigo-800 text-indigo-900 dark:text-indigo-200 text-xs flex items-center gap-2 font-medium">
                    <Timer className="h-4 w-4 text-indigo-600 dark:text-indigo-400 shrink-0" />
                    <span>
                      Granted via Active Temporal Ephemeral Grant (Expires:{" "}
                      {simulationResult.activeEphemeralGrant?.expiresAt
                        ? new Date(
                            simulationResult.activeEphemeralGrant.expiresAt
                          ).toLocaleTimeString()
                        : "Active"}
                      )
                    </span>
                  </div>
                )}
                <p className="mt-1 leading-relaxed">
                  <strong>Evaluation Reason:</strong> {simulationResult.reason}
                </p>
              </div>
            </div>
          )}
        </div>
      </Modal>
    </div>
  );
}
