import React, { useState, useEffect, useMemo } from "react";
import {
  Package,
  Layers,
  Search,
  Filter,
  CheckCircle2,
  XCircle,
  Lock,
  RefreshCw,
  Users,
  Smartphone,
  HardDrive,
  Info,
  ShieldCheck,
  AlertTriangle,
} from "lucide-react";
import { apiFetch } from "../lib/apiClient";
import { useToast } from "../components/Toast";
import { ConfirmDialog } from "../components/ConfirmDialog";
import { StatusBadge } from "../components/StatusBadge";
import { CopyButton, CopyableId } from "../components/CopyButton";

export interface AppModule {
  id: number;
  idKey: string;
  name: string;
  description: string;
  category: "CORE_FINANCE" | "INTELLIGENCE" | "EDUCATION" | "GAMIFICATION" | string;
  isCore: boolean;
  defaultEnabled: boolean;
  available: boolean;
  targetAudience: "ALL" | "INTERNAL_TESTERS" | "BETA_COHORT" | "PRO_USERS" | string;
  minAppVersion: string;
  clientPlatforms: string;
  dependencies: string[];
  estimatedSizeMb: number;
}

export function ModuleRegistryHub() {
  const toast = useToast();

  const [modules, setModules] = useState<AppModule[]>([]);
  const [loading, setLoading] = useState(true);
  const [searchTerm, setSearchTerm] = useState("");
  const [selectedCategory, setSelectedCategory] = useState<string>("ALL");
  const [selectedAvailability, setSelectedAvailability] = useState<string>("ALL");

  // Confirmation modal state
  const [confirmDialog, setConfirmDialog] = useState<{
    open: boolean;
    moduleKey: string;
    moduleName: string;
    newAvailable: boolean;
  }>({
    open: false,
    moduleKey: "",
    moduleName: "",
    newAvailable: false,
  });

  const fetchModules = async () => {
    setLoading(true);
    try {
      const res = (await apiFetch("/api/v1/admin/modules")) as any;
      if (res && Array.isArray(res)) {
        setModules(res);
      } else if (res && (res as any).data && Array.isArray((res as any).data)) {
        setModules((res as any).data);
      } else {
        // Fallback default modules
        setModules(getFallbackModules());
      }
    } catch {
      setModules(getFallbackModules());
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchModules();
  }, []);

  const getFallbackModules = (): AppModule[] => [
    {
      id: 1,
      idKey: "money_management",
      name: "Money Management Core",
      description: "Essential ledger management, pocket accounting, categorized budgeting, and financial balance integrity.",
      category: "CORE_FINANCE",
      isCore: true,
      defaultEnabled: true,
      available: true,
      targetAudience: "ALL",
      minAppVersion: "1.0.0",
      clientPlatforms: "ALL",
      dependencies: [],
      estimatedSizeMb: 0.0,
    },
    {
      id: 2,
      idKey: "financial_news",
      name: "Financial News & Macro Pulse",
      description: "Curated macroeconomic insights, central bank interest rate decisions, inflation indices, and market sentiment digests.",
      category: "INTELLIGENCE",
      isCore: false,
      defaultEnabled: false,
      available: true,
      targetAudience: "ALL",
      minAppVersion: "1.0.0",
      clientPlatforms: "ALL",
      dependencies: [],
      estimatedSizeMb: 1.2,
    },
    {
      id: 3,
      idKey: "financial_intelligence",
      name: "Financial Intelligence & FX",
      description: "Multi-currency live exchange rates, historical trend charts, daily staples commodity trackers, and crypto assets.",
      category: "INTELLIGENCE",
      isCore: false,
      defaultEnabled: false,
      available: true,
      targetAudience: "ALL",
      minAppVersion: "1.0.0",
      clientPlatforms: "ALL",
      dependencies: [],
      estimatedSizeMb: 2.5,
    },
    {
      id: 4,
      idKey: "financial_learning",
      name: "Financial Learning & Encyclopedia",
      description: "Interactive economic learning journeys, practical personal finance quizzes, and encyclopedic term definitions.",
      category: "EDUCATION",
      isCore: false,
      defaultEnabled: false,
      available: true,
      targetAudience: "ALL",
      minAppVersion: "1.0.0",
      clientPlatforms: "ALL",
      dependencies: [],
      estimatedSizeMb: 8.0,
    },
    {
      id: 5,
      idKey: "aquascape",
      name: "Virtual Aquascape Simulation",
      description: "Interactive aquatic ecosystem simulator powered by Flame engine, featuring fish progression and tank customization.",
      category: "GAMIFICATION",
      isCore: false,
      defaultEnabled: false,
      available: true,
      targetAudience: "ALL",
      minAppVersion: "1.0.0",
      clientPlatforms: "ALL",
      dependencies: [],
      estimatedSizeMb: 18.5,
    },
  ];

  const handleToggleClick = (module: AppModule) => {
    if (module.isCore) {
      toast.error("Core Money Management module cannot be deactivated or restricted.");
      return;
    }

    setConfirmDialog({
      open: true,
      moduleKey: module.idKey,
      moduleName: module.name,
      newAvailable: !module.available,
    });
  };

  const handleConfirmToggle = async () => {
    const { moduleKey, newAvailable } = confirmDialog;
    try {
      await apiFetch(`/api/v1/admin/modules/${moduleKey}/availability`, {
        method: "PUT",
        body: JSON.stringify({ available: newAvailable }),
      });
      toast.success(`Module ${moduleKey} availability set to ${newAvailable ? "Available" : "Restricted"}.`);
      setModules((prev) =>
        prev.map((m) => (m.idKey === moduleKey ? { ...m, available: newAvailable } : m))
      );
    } catch {
      toast.error("Failed to update module availability.");
    } finally {
      setConfirmDialog({ open: false, moduleKey: "", moduleName: "", newAvailable: false });
    }
  };

  const filteredModules = useMemo(() => {
    return modules.filter((m) => {
      const matchSearch =
        m.name.toLowerCase().includes(searchTerm.toLowerCase()) ||
        m.idKey.toLowerCase().includes(searchTerm.toLowerCase()) ||
        m.description.toLowerCase().includes(searchTerm.toLowerCase());

      const matchCategory =
        selectedCategory === "ALL" || m.category === selectedCategory;

      const matchAvailability =
        selectedAvailability === "ALL" ||
        (selectedAvailability === "AVAILABLE" && m.available) ||
        (selectedAvailability === "RESTRICTED" && !m.available);

      return matchSearch && matchCategory && matchAvailability;
    });
  }, [modules, searchTerm, selectedCategory, selectedAvailability]);

  const stats = useMemo(() => {
    const total = modules.length;
    const coreCount = modules.filter((m) => m.isCore).length;
    const optionalCount = total - coreCount;
    const availableCount = modules.filter((m) => m.available).length;
    const totalMb = modules.reduce((acc, m) => acc + (m.estimatedSizeMb || 0), 0);
    return { total, coreCount, optionalCount, availableCount, totalMb };
  }, [modules]);

  return (
    <div className="p-6 max-w-7xl mx-auto space-y-6">
      {/* Header */}
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-4">
        <div>
          <div className="flex items-center gap-2.5">
            <div className="p-2 bg-teal-500/10 text-teal-600 dark:text-teal-400 rounded-lg">
              <Package className="h-6 w-6" />
            </div>
            <div>
              <h1 className="text-2xl font-bold tracking-tight text-foreground">
                Modular Feature Registry
              </h1>
              <p className="text-sm text-muted-foreground">
                Manage extensible feature packs, runtime availability gates, and target audiences.
              </p>
            </div>
          </div>
        </div>

        <button
          onClick={fetchModules}
          disabled={loading}
          className="inline-flex items-center gap-2 px-3.5 py-2 text-sm font-medium border border-border rounded-lg bg-card hover:bg-muted text-foreground transition-colors disabled:opacity-50"
        >
          <RefreshCw className={`h-4 w-4 ${loading ? "animate-spin" : ""}`} />
          Refresh Registry
        </button>
      </div>

      {/* KPI Cards */}
      <div className="grid grid-cols-2 md:grid-cols-5 gap-4">
        <div className="bg-card border border-border p-4 rounded-xl shadow-xs">
          <p className="text-xs font-medium text-muted-foreground">Total Modules</p>
          <p className="text-2xl font-bold text-foreground mt-1">{stats.total}</p>
        </div>
        <div className="bg-card border border-border p-4 rounded-xl shadow-xs">
          <p className="text-xs font-medium text-muted-foreground">Core Invariant</p>
          <p className="text-2xl font-bold text-blue-600 dark:text-blue-400 mt-1">{stats.coreCount}</p>
        </div>
        <div className="bg-card border border-border p-4 rounded-xl shadow-xs">
          <p className="text-xs font-medium text-muted-foreground">Optional Extensions</p>
          <p className="text-2xl font-bold text-teal-600 dark:text-teal-400 mt-1">{stats.optionalCount}</p>
        </div>
        <div className="bg-card border border-border p-4 rounded-xl shadow-xs">
          <p className="text-xs font-medium text-muted-foreground">Globally Available</p>
          <p className="text-2xl font-bold text-emerald-600 dark:text-emerald-400 mt-1">{stats.availableCount}</p>
        </div>
        <div className="bg-card border border-border p-4 rounded-xl shadow-xs">
          <p className="text-xs font-medium text-muted-foreground">Total Package Size</p>
          <p className="text-2xl font-bold text-foreground mt-1">~{stats.totalMb.toFixed(1)} MB</p>
        </div>
      </div>

      {/* Filter and Search Bar */}
      <div className="flex flex-col md:flex-row items-center gap-3 bg-card border border-border p-3 rounded-xl shadow-xs">
        <div className="relative flex-1 w-full">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 h-4 w-4 text-muted-foreground" />
          <input
            type="text"
            placeholder="Search modules by key, name, or description..."
            value={searchTerm}
            onChange={(e) => setSearchTerm(e.target.value)}
            className="w-full pl-9 pr-4 py-1.5 text-sm rounded-lg border border-border bg-background focus:outline-hidden focus:ring-2 focus:ring-primary text-foreground"
          />
        </div>

        <div className="flex items-center gap-2 w-full md:w-auto">
          <select
            value={selectedCategory}
            onChange={(e) => setSelectedCategory(e.target.value)}
            className="px-3 py-1.5 text-sm rounded-lg border border-border bg-background text-foreground"
          >
            <option value="ALL">All Categories</option>
            <option value="CORE_FINANCE">Core Finance</option>
            <option value="INTELLIGENCE">Intelligence</option>
            <option value="EDUCATION">Education</option>
            <option value="GAMIFICATION">Gamification</option>
          </select>

          <select
            value={selectedAvailability}
            onChange={(e) => setSelectedAvailability(e.target.value)}
            className="px-3 py-1.5 text-sm rounded-lg border border-border bg-background text-foreground"
          >
            <option value="ALL">All Statuses</option>
            <option value="AVAILABLE">Available</option>
            <option value="RESTRICTED">Restricted</option>
          </select>
        </div>
      </div>

      {/* Module Table */}
      <div className="bg-card border border-border rounded-xl shadow-xs overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse text-sm">
            <thead>
              <tr className="border-b border-border bg-muted/40 text-muted-foreground font-medium">
                <th className="py-3 px-4">Module Identifier</th>
                <th className="py-3 px-4">Name & Description</th>
                <th className="py-3 px-4">Category</th>
                <th className="py-3 px-4">Type</th>
                <th className="py-3 px-4">Audience</th>
                <th className="py-3 px-4">Footprint</th>
                <th className="py-3 px-4 text-center">Admin Availability</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-border">
              {filteredModules.length === 0 ? (
                <tr>
                  <td colSpan={7} className="py-8 text-center text-muted-foreground">
                    No feature modules match the selected filters.
                  </td>
                </tr>
              ) : (
                filteredModules.map((m) => (
                  <tr key={m.idKey} className="hover:bg-muted/20 transition-colors">
                    <td className="py-3.5 px-4 font-mono text-xs">
                      <div className="flex items-center gap-1.5">
                        <CopyableId value={m.idKey} label="Module Key" />
                      </div>
                    </td>
                    <td className="py-3.5 px-4 max-w-sm">
                      <div className="font-semibold text-foreground flex items-center gap-1.5">
                        {m.name}
                        {m.isCore && (
                          <span title="Core Module (Cannot be disabled)">
                            <Lock className="h-3.5 w-3.5 text-blue-500" />
                          </span>
                        )}
                      </div>
                      <p className="text-xs text-muted-foreground mt-0.5 line-clamp-2">
                        {m.description}
                      </p>
                    </td>
                    <td className="py-3.5 px-4">
                      <span className="text-xs font-medium px-2 py-0.5 rounded-full bg-muted text-muted-foreground border border-border">
                        {m.category}
                      </span>
                    </td>
                    <td className="py-3.5 px-4">
                      {m.isCore ? (
                        <span className="text-xs font-semibold px-2 py-0.5 rounded-full bg-blue-500/10 text-blue-600 dark:text-blue-400 border border-blue-500/20">
                          CORE INVARIANT
                        </span>
                      ) : (
                        <span className="text-xs font-medium px-2 py-0.5 rounded-full bg-teal-500/10 text-teal-600 dark:text-teal-400 border border-teal-500/20">
                          OPTIONAL PACK
                        </span>
                      )}
                    </td>
                    <td className="py-3.5 px-4">
                      <div className="flex items-center gap-1.5 text-xs text-muted-foreground">
                        <Users className="h-3.5 w-3.5" />
                        <span>{m.targetAudience}</span>
                      </div>
                      <div className="text-[11px] text-muted-foreground/75 mt-0.5">
                        Min v{m.minAppVersion}
                      </div>
                    </td>
                    <td className="py-3.5 px-4 text-xs font-mono text-muted-foreground">
                      {m.estimatedSizeMb > 0 ? `~${m.estimatedSizeMb.toFixed(1)} MB` : "Bundled"}
                    </td>
                    <td className="py-3.5 px-4 text-center">
                      {m.isCore ? (
                        <div className="inline-flex items-center gap-1 text-xs font-medium text-blue-600 dark:text-blue-400 bg-blue-500/10 px-2.5 py-1 rounded-full border border-blue-500/20">
                          <ShieldCheck className="h-3.5 w-3.5" />
                          <span>Always Active</span>
                        </div>
                      ) : (
                        <button
                          onClick={() => handleToggleClick(m)}
                          className={`inline-flex items-center gap-1.5 px-3 py-1 text-xs font-semibold rounded-full transition-colors cursor-pointer ${
                            m.available
                              ? "bg-emerald-500/10 text-emerald-600 dark:text-emerald-400 hover:bg-emerald-500/20 border border-emerald-500/20"
                              : "bg-red-500/10 text-red-600 dark:text-red-400 hover:bg-red-500/20 border border-red-500/20"
                          }`}
                        >
                          {m.available ? (
                            <>
                              <CheckCircle2 className="h-3.5 w-3.5" />
                              <span>Available</span>
                            </>
                          ) : (
                            <>
                              <XCircle className="h-3.5 w-3.5" />
                              <span>Restricted</span>
                            </>
                          )}
                        </button>
                      )}
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* Confirmation Dialog */}
      <ConfirmDialog
        isOpen={confirmDialog.open}
        title={
          confirmDialog.newAvailable
            ? `Make ${confirmDialog.moduleName} Available?`
            : `Restrict ${confirmDialog.moduleName}?`
        }
        description={
          confirmDialog.newAvailable
            ? `This will permit users on supported client versions to discover and enable ${confirmDialog.moduleName} via their mobile Feature Center.`
            : `Restricting this module will mark it unavailable on mobile clients. Users who have already enabled it will see a friendly policy restriction notice without losing saved data.`
        }
        confirmLabel={confirmDialog.newAvailable ? "Make Available" : "Restrict Module"}
        onConfirm={handleConfirmToggle}
        onClose={() =>
          setConfirmDialog({ open: false, moduleKey: "", moduleName: "", newAvailable: false })
        }
      />
    </div>
  );
}
