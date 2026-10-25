import React, { useState, useEffect, useMemo } from "react";
import {
  Sliders,
  Sparkles,
  ToggleLeft,
  ToggleRight,
  ShieldCheck,
  ShieldAlert,
  Play,
  RotateCcw,
  Plus,
  Trash2,
  Edit3,
  Search,
  Filter,
  Layers,
  Code2,
  CheckCircle2,
  XCircle,
  Copy,
  Check,
  Terminal,
  Activity,
  Smartphone,
  Cpu,
  History,
  Info,
  ChevronDown,
  ChevronUp,
} from "lucide-react";
import { apiFetch } from "../lib/apiClient";
import { useToast } from "../components/Toast";
import { Modal } from "../components/Modal";
import { ConfirmDialog } from "../components/ConfirmDialog";

export interface FeatureFlag {
  id: number;
  key: string;
  name: string;
  description: string;
  category: "AI_ML" | "MARKET_DATA" | "CORE_LEDGER" | "UX_EXPERIMENT" | string;
  enabled: boolean;
  rolloutPercentage: number;
  targetAudience: "ALL" | "INTERNAL_TESTERS" | "BETA_COHORT" | "PRO_USERS" | "CUSTOM_USER_IDS" | string;
  customUserIds?: string;
  minAppVersion: string;
  clientPlatforms: string;
  payloadJson: string;
  isSticky: boolean;
  createTime?: string;
  updateTime?: string;
}

export interface FlagAuditLog {
  id: number;
  flagKey: string;
  action: string;
  changedBy: string;
  oldValue: string;
  newValue: string;
  reason: string;
  createTime: string;
}

export interface SimulationDetail {
  flagKey: string;
  flagName: string;
  category: string;
  enabled: boolean;
  rolloutPercentage: number;
  calculatedCohortBucket: number;
  withinRolloutBucket: boolean;
  decisionReason: string;
  payload: Record<string, any>;
}

export interface SimulationResult {
  userId: string;
  clientPlatform: string;
  appVersion: string;
  totalFlagsEvaluated: number;
  enabledFlagsCount: number;
  disabledFlagsCount: number;
  evaluations: SimulationDetail[];
}

export function FeatureFlagsHub() {
  const toast = useToast();

  const [flags, setFlags] = useState<FeatureFlag[]>([]);
  const [loading, setLoading] = useState(true);
  const [searchTerm, setSearchTerm] = useState("");
  const [selectedCategory, setSelectedCategory] = useState<string>("ALL");
  const [selectedStatus, setSelectedStatus] = useState<string>("ALL");
  const [copiedKey, setCopiedKey] = useState<string | null>(null);

  // Stats
  const [stats, setStats] = useState({
    totalFlags: 0,
    activeFullRollout: 0,
    phasedRollout: 0,
    killSwitched: 0,
  });

  // Modal states
  const [isEditModalOpen, setIsEditModalOpen] = useState(false);
  const [editingFlag, setEditingFlag] = useState<Partial<FeatureFlag> | null>(null);
  const [isDeleting, setIsDeleting] = useState<FeatureFlag | null>(null);
  const [viewingPayloadFlag, setViewingPayloadFlag] = useState<FeatureFlag | null>(null);
  const [isAuditModalOpen, setIsAuditModalOpen] = useState(false);
  const [auditLogs, setAuditLogs] = useState<FlagAuditLog[]>([]);
  const [loadingAudit, setLoadingAudit] = useState(false);

  // Simulation probe states
  const [showSimulation, setShowSimulation] = useState(false);
  const [simUserId, setSimUserId] = useState("usr_beta_882");
  const [simPlatform, setSimPlatform] = useState("ANDROID");
  const [simAppVersion, setSimAppVersion] = useState("1.0.0");
  const [simIsPro, setSimIsPro] = useState(false);
  const [simIsInternal, setSimIsInternal] = useState(false);
  const [simulating, setSimulating] = useState(false);
  const [simulationResult, setSimulationResult] = useState<SimulationResult | null>(null);

  const fetchFlags = async () => {
    try {
      setLoading(true);
      const data = (await apiFetch("/api/v1/admin/feature-flags")) as FeatureFlag[];
      setFlags(data || []);
      const statsData = (await apiFetch("/api/v1/admin/feature-flags/stats")) as any;
      if (statsData) {
        setStats(statsData);
      }
    } catch (err: any) {
      toast.error(err.message || "Failed to load feature flags");
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchFlags();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const handleCopyKey = (key: string) => {
    navigator.clipboard.writeText(key);
    setCopiedKey(key);
    toast.info(`Copied flag key "${key}"`);
    setTimeout(() => setCopiedKey(null), 2000);
  };

  const handleToggle = async (flag: FeatureFlag) => {
    const newStatus = !flag.enabled;
    try {
      // Optimistic update
      setFlags((prev) =>
        prev.map((f) => (f.id === flag.id ? { ...f, enabled: newStatus } : f))
      );

      await apiFetch(`/api/v1/admin/feature-flags/${flag.id}/toggle`, {
        method: "POST",
        body: {
          enabled: newStatus,
          reason: newStatus ? "Quick toggle ON from Admin UI" : "Kill-switch activated from Admin UI",
        },
      });

      toast.success(
        newStatus
          ? `Feature "${flag.name}" enabled (100% rollout ready)`
          : `Kill-Switch ACTIVATED: "${flag.name}" disabled for all users`
      );
      fetchFlags();
    } catch (err: any) {
      toast.error(`Toggle failed: ${err.message}`);
      fetchFlags();
    }
  };

  const handleRolloutChange = async (flag: FeatureFlag, newRollout: number) => {
    try {
      setFlags((prev) =>
        prev.map((f) => (f.id === flag.id ? { ...f, rolloutPercentage: newRollout } : f))
      );

      await apiFetch(`/api/v1/admin/feature-flags/${flag.id}/rollout`, {
        method: "POST",
        body: {
          rolloutPercentage: newRollout,
          reason: `Rollout percentage adjusted to ${newRollout}% via slider`,
        },
      });

      toast.success(`Updated "${flag.key}" rollout to ${newRollout}%`);
      fetchFlags();
    } catch (err: any) {
      toast.error(`Rollout update failed: ${err.message}`);
      fetchFlags();
    }
  };

  const handleSeedDefaults = async () => {
    try {
      await apiFetch("/api/v1/admin/feature-flags/seed", { method: "POST" });
      toast.success("Seeded standard feature flags (OCR, Gemini AI, Live Crypto, Affordability Sim, QRIS 2.0)");
      fetchFlags();
    } catch (err: any) {
      toast.error(err.message || "Failed to seed flags");
    }
  };

  const handleSaveFlag = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!editingFlag) return;

    try {
      // Validate JSON payload
      if (editingFlag.payloadJson) {
        JSON.parse(editingFlag.payloadJson);
      }

      if (editingFlag.id) {
        // Update
        await apiFetch(`/api/v1/admin/feature-flags/${editingFlag.id}`, {
          method: "PUT",
          body: {
            ...editingFlag,
            reason: "Modified in Feature Flag Admin Console",
          },
        });
        toast.success(`Feature flag "${editingFlag.name}" updated successfully`);
      } else {
        // Create
        await apiFetch("/api/v1/admin/feature-flags", {
          method: "POST",
          body: editingFlag,
        });
        toast.success(`Created feature flag "${editingFlag.name}"`);
      }

      setIsEditModalOpen(false);
      setEditingFlag(null);
      fetchFlags();
    } catch (err: any) {
      toast.error(err.message || "Invalid JSON payload or save error");
    }
  };

  const handleDelete = async () => {
    if (!isDeleting) return;
    try {
      await apiFetch(`/api/v1/admin/feature-flags/${isDeleting.id}`, {
        method: "DELETE",
      });
      toast.success(`Feature flag "${isDeleting.key}" deleted`);
      setIsDeleting(null);
      fetchFlags();
    } catch (err: any) {
      toast.error(err.message || "Delete failed");
    }
  };

  const runSimulation = async () => {
    try {
      setSimulating(true);
      const res = (await apiFetch("/api/v1/admin/feature-flags/simulate", {
        method: "POST",
        body: {
          userId: simUserId,
          clientPlatform: simPlatform,
          appVersion: simAppVersion,
          isProUser: simIsPro,
          isInternalTester: simIsInternal,
        },
      })) as SimulationResult;
      setSimulationResult(res);
      toast.info(`Simulated cohort evaluation for User "${simUserId}" on ${simPlatform} v${simAppVersion}`);
    } catch (err: any) {
      toast.error(err.message || "Simulation failed");
    } finally {
      setSimulating(false);
    }
  };

  const openAuditLogs = async (flagKey?: string) => {
    try {
      setLoadingAudit(true);
      setIsAuditModalOpen(true);
      const logs = (await apiFetch(
        `/api/v1/admin/feature-flags/audit-logs${flagKey ? `?flagKey=${flagKey}` : "?limit=50"}`
      )) as FlagAuditLog[];
      setAuditLogs(logs || []);
    } catch (err: any) {
      toast.error(err.message || "Failed to fetch audit logs");
    } finally {
      setLoadingAudit(false);
    }
  };

  const filteredFlags = useMemo(() => {
    return flags.filter((flag) => {
      const matchSearch =
        flag.name.toLowerCase().includes(searchTerm.toLowerCase()) ||
        flag.key.toLowerCase().includes(searchTerm.toLowerCase()) ||
        (flag.description && flag.description.toLowerCase().includes(searchTerm.toLowerCase()));

      const matchCategory = selectedCategory === "ALL" || flag.category === selectedCategory;

      let matchStatus = true;
      if (selectedStatus === "ACTIVE_100") {
        matchStatus = flag.enabled && flag.rolloutPercentage === 100;
      } else if (selectedStatus === "PHASED") {
        matchStatus = flag.enabled && flag.rolloutPercentage > 0 && flag.rolloutPercentage < 100;
      } else if (selectedStatus === "DISABLED") {
        matchStatus = !flag.enabled || flag.rolloutPercentage === 0;
      }

      return matchSearch && matchCategory && matchStatus;
    });
  }, [flags, searchTerm, selectedCategory, selectedStatus]);

  const applyPreset = (presetKey: string) => {
    if (presetKey === "ocr") {
      setEditingFlag({
        key: "ocr_receipt_parsing",
        name: "OCR Receipt Parsing & Itemizer",
        description: "Instant receipt snapshot OCR with heuristic merchant, nominal, and category classification.",
        category: "AI_ML",
        enabled: true,
        rolloutPercentage: 100,
        targetAudience: "ALL",
        minAppVersion: "1.0.0",
        clientPlatforms: "ALL",
        payloadJson: JSON.stringify(
          {
            ocr_engine: "gemini_vision_and_regex",
            max_image_mb: 5,
            auto_categorize: true,
            confidence_threshold: 0.75,
          },
          null,
          2
        ),
        isSticky: true,
      });
    } else if (presetKey === "gemini") {
      setEditingFlag({
        key: "gemini_copilot",
        name: "Gemini Conversational AI Copilot",
        description: "Natural language financial advisor, contextual budget diagnostics, and query answering powered by Google Gemini 2.0.",
        category: "AI_ML",
        enabled: true,
        rolloutPercentage: 100,
        targetAudience: "ALL",
        minAppVersion: "1.0.0",
        clientPlatforms: "ALL",
        payloadJson: JSON.stringify(
          {
            model: "gemini-2.0-flash",
            free_quota_per_month: 500,
            temperature: 0.4,
            streaming_enabled: true,
          },
          null,
          2
        ),
        isSticky: true,
      });
    } else if (presetKey === "crypto") {
      setEditingFlag({
        key: "live_crypto_tickers",
        name: "Live Crypto & Commodity Market Tickers",
        description: "Real-time streaming ticker cards displaying market rates for Bitcoin, Ethereum, and daily staples (Sembako/BBM).",
        category: "MARKET_DATA",
        enabled: true,
        rolloutPercentage: 100,
        targetAudience: "ALL",
        minAppVersion: "1.0.0",
        clientPlatforms: "ALL",
        payloadJson: JSON.stringify(
          {
            supported_assets: ["BTC", "ETH", "SOL", "PERTALITE", "BERAS_PREMIUM"],
            refresh_interval_seconds: 60,
            source: "multi_provider_aggregator",
          },
          null,
          2
        ),
        isSticky: true,
      });
    }
  };

  const getCategoryBadgeClass = (category: string) => {
    switch (category) {
      case "AI_ML":
        return "bg-purple-500/10 text-purple-400 border-purple-500/20";
      case "MARKET_DATA":
        return "bg-amber-500/10 text-amber-400 border-amber-500/20";
      case "CORE_LEDGER":
        return "bg-emerald-500/10 text-emerald-400 border-emerald-500/20";
      case "UX_EXPERIMENT":
        return "bg-blue-500/10 text-blue-400 border-blue-500/20";
      default:
        return "bg-zinc-500/10 text-zinc-400 border-zinc-500/20";
    }
  };

  return (
    <div className="space-y-6 max-w-7xl mx-auto pb-16">
      {/* Top Banner / Header */}
      <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-4 border-b border-border/40 pb-5">
        <div>
          <div className="flex items-center gap-2.5">
            <div className="p-2.5 rounded-xl bg-primary/10 border border-primary/20 text-primary">
              <Sliders className="h-6 w-6" />
            </div>
            <div>
              <h1 className="text-2xl font-bold tracking-tight text-foreground flex items-center gap-2">
                Dynamic Feature Flags & Remote Config Hub
                <span className="text-xs px-2.5 py-0.5 rounded-full font-semibold bg-emerald-500/15 text-emerald-400 border border-emerald-500/30">
                  Instant Gating
                </span>
              </h1>
              <p className="text-sm text-muted-foreground mt-0.5">
                Manage runtime feature kill-switches (OCR receipt parsing, Gemini AI copilot, live crypto tickers) & deterministic rollout % without app releases.
              </p>
            </div>
          </div>
        </div>

        <div className="flex flex-wrap items-center gap-2.5">
          <button
            type="button"
            onClick={() => openAuditLogs()}
            className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-lg bg-card border border-border text-foreground text-xs font-medium hover:bg-accent hover:text-accent-foreground transition-all cursor-pointer shadow-xs"
          >
            <History className="h-4 w-4 text-muted-foreground" />
            Audit Trail
          </button>
          <button
            type="button"
            onClick={handleSeedDefaults}
            className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-lg bg-card border border-border text-foreground text-xs font-medium hover:bg-accent hover:text-accent-foreground transition-all cursor-pointer shadow-xs"
          >
            <RotateCcw className="h-4 w-4 text-primary" />
            Seed Baseline Flags
          </button>
          <button
            type="button"
            onClick={() => {
              setShowSimulation(!showSimulation);
              if (!showSimulation && !simulationResult) {
                runSimulation();
              }
            }}
            className={`inline-flex items-center gap-1.5 px-3.5 py-2 rounded-lg text-xs font-semibold transition-all cursor-pointer shadow-xs ${
              showSimulation
                ? "bg-purple-600 text-white shadow-purple-900/30"
                : "bg-purple-500/10 text-purple-400 border border-purple-500/30 hover:bg-purple-500/20"
            }`}
          >
            <Sparkles className="h-4 w-4" />
            {showSimulation ? "Hide Cohort Probe" : "Cohort Simulation Probe"}
          </button>
          <button
            type="button"
            onClick={() => {
              setEditingFlag({
                key: "",
                name: "",
                description: "",
                category: "CORE_LEDGER",
                enabled: true,
                rolloutPercentage: 100,
                targetAudience: "ALL",
                minAppVersion: "1.0.0",
                clientPlatforms: "ALL",
                payloadJson: "{}",
                isSticky: true,
              });
              setIsEditModalOpen(true);
            }}
            className="inline-flex items-center gap-1.5 px-4 py-2 rounded-lg bg-primary text-primary-foreground text-xs font-semibold hover:bg-primary/90 transition-all cursor-pointer shadow-sm"
          >
            <Plus className="h-4 w-4" />
            New Feature Flag
          </button>
        </div>
      </div>

      {/* Metrics HUD Row */}
      <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
        <div className="p-4 rounded-xl bg-card border border-border/60 shadow-xs relative overflow-hidden">
          <div className="flex items-center justify-between">
            <span className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
              Total Modules Gated
            </span>
            <Layers className="h-4 w-4 text-muted-foreground" />
          </div>
          <p className="text-2xl font-black text-foreground mt-2">{stats.totalFlags}</p>
          <p className="text-xs text-muted-foreground mt-1">Configured in remote schema</p>
        </div>

        <div className="p-4 rounded-xl bg-card border border-emerald-500/20 bg-gradient-to-br from-card via-card to-emerald-500/5 shadow-xs relative overflow-hidden">
          <div className="flex items-center justify-between">
            <span className="text-xs font-medium text-emerald-400 uppercase tracking-wider">
              100% Production Active
            </span>
            <CheckCircle2 className="h-4 w-4 text-emerald-400" />
          </div>
          <p className="text-2xl font-black text-emerald-400 mt-2">{stats.activeFullRollout}</p>
          <p className="text-xs text-muted-foreground mt-1">Full population rollout</p>
        </div>

        <div className="p-4 rounded-xl bg-card border border-blue-500/20 bg-gradient-to-br from-card via-card to-blue-500/5 shadow-xs relative overflow-hidden">
          <div className="flex items-center justify-between">
            <span className="text-xs font-medium text-blue-400 uppercase tracking-wider">
              Phased Rollouts
            </span>
            <Activity className="h-4 w-4 text-blue-400" />
          </div>
          <p className="text-2xl font-black text-blue-400 mt-2">{stats.phasedRollout}</p>
          <p className="text-xs text-muted-foreground mt-1">Canary percentage active</p>
        </div>

        <div className="p-4 rounded-xl bg-card border border-red-500/20 bg-gradient-to-br from-card via-card to-red-500/5 shadow-xs relative overflow-hidden">
          <div className="flex items-center justify-between">
            <span className="text-xs font-medium text-red-400 uppercase tracking-wider">
              Kill-Switched
            </span>
            <ShieldAlert className="h-4 w-4 text-red-400" />
          </div>
          <p className="text-2xl font-black text-red-400 mt-2">{stats.killSwitched}</p>
          <p className="text-xs text-muted-foreground mt-1">Globally silenced</p>
        </div>
      </div>

      {/* Cohort Simulation Workbench (Expandable) */}
      {showSimulation && (
        <div className="p-5 rounded-2xl bg-card border-2 border-purple-500/30 bg-gradient-to-b from-purple-950/10 via-card to-card shadow-lg space-y-4 animate-in fade-in duration-300">
          <div className="flex flex-col md:flex-row md:items-center justify-between gap-3 border-b border-border/40 pb-3">
            <div className="flex items-center gap-2">
              <Sparkles className="h-5 w-5 text-purple-400 animate-pulse" />
              <div>
                <h3 className="text-base font-bold text-foreground">Interactive User Cohort Simulation Probe</h3>
                <p className="text-xs text-muted-foreground">
                  Simulate live deterministic CRC32 bucket hashing and audience eligibility for any client user profile.
                </p>
              </div>
            </div>
            <button
              type="button"
              disabled={simulating}
              onClick={runSimulation}
              className="inline-flex items-center gap-1.5 px-4 py-1.5 rounded-lg bg-purple-600 hover:bg-purple-500 text-white text-xs font-bold transition-all shadow-xs cursor-pointer disabled:opacity-50"
            >
              <Play className="h-3.5 w-3.5 fill-white" />
              {simulating ? "Evaluating..." : "Run Cohort Probe"}
            </button>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-5 gap-3">
            <div>
              <label className="text-[11px] font-semibold text-muted-foreground uppercase">Test User ID / Hash</label>
              <input
                type="text"
                value={simUserId}
                onChange={(e) => setSimUserId(e.target.value)}
                placeholder="usr_beta_882"
                className="mt-1 w-full px-3 py-1.5 rounded-lg bg-background border border-border text-xs text-foreground focus:outline-none focus:ring-1 focus:ring-purple-500 font-mono"
              />
            </div>

            <div>
              <label className="text-[11px] font-semibold text-muted-foreground uppercase">Client Platform</label>
              <select
                value={simPlatform}
                onChange={(e) => setSimPlatform(e.target.value)}
                className="mt-1 w-full px-3 py-1.5 rounded-lg bg-background border border-border text-xs text-foreground focus:outline-none focus:ring-1 focus:ring-purple-500"
              >
                <option value="ANDROID">Android App</option>
                <option value="IOS">iOS App</option>
                <option value="WEB">Web Browser</option>
                <option value="ALL">All Platforms</option>
              </select>
            </div>

            <div>
              <label className="text-[11px] font-semibold text-muted-foreground uppercase">Client App Version</label>
              <input
                type="text"
                value={simAppVersion}
                onChange={(e) => setSimAppVersion(e.target.value)}
                placeholder="1.0.0"
                className="mt-1 w-full px-3 py-1.5 rounded-lg bg-background border border-border text-xs text-foreground focus:outline-none focus:ring-1 focus:ring-purple-500 font-mono"
              />
            </div>

            <div className="flex items-center gap-2 pt-5">
              <input
                type="checkbox"
                id="simPro"
                checked={simIsPro}
                onChange={(e) => setSimIsPro(e.target.checked)}
                className="rounded border-border text-purple-600 focus:ring-purple-500 cursor-pointer h-4 w-4"
              />
              <label htmlFor="simPro" className="text-xs font-semibold text-foreground cursor-pointer">
                Peggy Pro Subscriber
              </label>
            </div>

            <div className="flex items-center gap-2 pt-5">
              <input
                type="checkbox"
                id="simInternal"
                checked={simIsInternal}
                onChange={(e) => setSimIsInternal(e.target.checked)}
                className="rounded border-border text-purple-600 focus:ring-purple-500 cursor-pointer h-4 w-4"
              />
              <label htmlFor="simInternal" className="text-xs font-semibold text-foreground cursor-pointer">
                Internal QA Tester
              </label>
            </div>
          </div>

          {/* Simulation Output Table */}
          {simulationResult && (
            <div className="mt-3 overflow-x-auto rounded-xl border border-border/60 bg-background/50">
              <table className="w-full text-left text-xs">
                <thead className="bg-muted/40 text-muted-foreground font-semibold border-b border-border/50">
                  <tr>
                    <th className="py-2.5 px-3">Feature Flag</th>
                    <th className="py-2.5 px-3">Resolution</th>
                    <th className="py-2.5 px-3">Rollout %</th>
                    <th className="py-2.5 px-3">Cohort Bucket</th>
                    <th className="py-2.5 px-3">Evaluation Decision Reason</th>
                    <th className="py-2.5 px-3 text-right">Config Payload</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-border/30">
                  {simulationResult.evaluations.map((evalItem) => (
                    <tr key={evalItem.flagKey} className="hover:bg-muted/20 transition-colors">
                      <td className="py-2 px-3 font-medium text-foreground">
                        <div className="font-semibold">{evalItem.flagName}</div>
                        <span className="font-mono text-[10px] text-muted-foreground">{evalItem.flagKey}</span>
                      </td>
                      <td className="py-2 px-3">
                        {evalItem.enabled ? (
                          <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full font-bold bg-emerald-500/15 text-emerald-400 border border-emerald-500/30 text-[10px]">
                            <CheckCircle2 className="h-3 w-3" />
                            ACTIVE
                          </span>
                        ) : (
                          <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full font-bold bg-red-500/15 text-red-400 border border-red-500/30 text-[10px]">
                            <XCircle className="h-3 w-3" />
                            GATED / OFF
                          </span>
                        )}
                      </td>
                      <td className="py-2 px-3 font-mono">{evalItem.rolloutPercentage}%</td>
                      <td className="py-2 px-3 font-mono text-purple-400">
                        #{evalItem.calculatedCohortBucket}
                      </td>
                      <td className="py-2 px-3 text-muted-foreground">{evalItem.decisionReason}</td>
                      <td className="py-2 px-3 text-right">
                        <span className="font-mono text-[10px] text-muted-foreground">
                          {Object.keys(evalItem.payload || {}).length} keys delivered
                        </span>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>
      )}

      {/* Filter and Search Bar */}
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-3">
        <div className="flex flex-wrap items-center gap-2">
          {["ALL", "AI_ML", "MARKET_DATA", "CORE_LEDGER", "UX_EXPERIMENT"].map((cat) => (
            <button
              key={cat}
              type="button"
              onClick={() => setSelectedCategory(cat)}
              className={`px-3 py-1.5 rounded-lg text-xs font-semibold transition-all cursor-pointer ${
                selectedCategory === cat
                  ? "bg-foreground text-background shadow-xs"
                  : "bg-card border border-border text-muted-foreground hover:text-foreground hover:bg-muted/50"
              }`}
            >
              {cat === "ALL"
                ? "All Categories"
                : cat === "AI_ML"
                ? "AI & Machine Learning"
                : cat === "MARKET_DATA"
                ? "Market & Crypto Data"
                : cat === "CORE_LEDGER"
                ? "Core Ledger Envelopes"
                : "UX Experiments"}
            </button>
          ))}
        </div>

        <div className="flex items-center gap-2">
          <div className="relative min-w-[220px]">
            <Search className="h-3.5 w-3.5 absolute left-3 top-1/2 -translate-y-1/2 text-muted-foreground" />
            <input
              type="text"
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              placeholder="Filter flags by key or title..."
              className="w-full pl-9 pr-3 py-1.5 rounded-lg bg-card border border-border text-xs text-foreground placeholder:text-muted-foreground focus:outline-none focus:ring-1 focus:ring-primary"
            />
          </div>

          <select
            value={selectedStatus}
            onChange={(e) => setSelectedStatus(e.target.value)}
            className="px-3 py-1.5 rounded-lg bg-card border border-border text-xs text-foreground focus:outline-none focus:ring-1 focus:ring-primary"
          >
            <option value="ALL">All Statuses</option>
            <option value="ACTIVE_100">100% Active</option>
            <option value="PHASED">Phased Canary</option>
            <option value="DISABLED">Kill-Switched</option>
          </select>
        </div>
      </div>

      {/* Feature Flags Cards Grid */}
      {loading ? (
        <div className="py-20 text-center text-sm text-muted-foreground">
          <div className="inline-block animate-spin h-6 w-6 border-2 border-primary border-t-transparent rounded-full mb-2" />
          <p>Loading feature flags and remote configs...</p>
        </div>
      ) : filteredFlags.length === 0 ? (
        <div className="p-12 text-center rounded-2xl border border-dashed border-border bg-card/40">
          <Sliders className="h-10 w-10 text-muted-foreground/50 mx-auto mb-3" />
          <h3 className="text-base font-semibold text-foreground">No feature flags found</h3>
          <p className="text-xs text-muted-foreground mt-1 max-w-sm mx-auto">
            No feature flags match your search or category filter. Click "Seed Baseline Flags" to restore default modules.
          </p>
          <button
            type="button"
            onClick={handleSeedDefaults}
            className="mt-4 inline-flex items-center gap-1.5 px-4 py-2 rounded-lg bg-primary text-primary-foreground text-xs font-semibold hover:bg-primary/90 transition-all cursor-pointer shadow-xs"
          >
            <RotateCcw className="h-3.5 w-3.5" />
            Seed Standard Baseline Flags
          </button>
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
          {filteredFlags.map((flag) => {
            const isKillSwitched = !flag.enabled || flag.rolloutPercentage === 0;
            const isPhased = flag.enabled && flag.rolloutPercentage > 0 && flag.rolloutPercentage < 100;
            const isFullActive = flag.enabled && flag.rolloutPercentage === 100;

            return (
              <div
                key={flag.id}
                className={`p-5 rounded-2xl border transition-all shadow-xs flex flex-col justify-between ${
                  isKillSwitched
                    ? "bg-card/70 border-red-500/25 opacity-90"
                    : isPhased
                    ? "bg-card border-blue-500/30 hover:border-blue-500/50 shadow-blue-950/10"
                    : "bg-card border-border hover:border-primary/40 shadow-sm"
                }`}
              >
                <div>
                  {/* Card Header & Master Kill-Switch Toggle */}
                  <div className="flex items-start justify-between gap-3">
                    <div className="space-y-1">
                      <div className="flex items-center gap-2 flex-wrap">
                        <span
                          className={`text-[10px] font-bold px-2 py-0.5 rounded-full border uppercase tracking-wider ${getCategoryBadgeClass(
                            flag.category
                          )}`}
                        >
                          {flag.category.replace("_", " ")}
                        </span>

                        {isFullActive && (
                          <span className="text-[10px] font-bold px-2 py-0.5 rounded-full bg-emerald-500/15 text-emerald-400 border border-emerald-500/30 flex items-center gap-1">
                            <span className="h-1.5 w-1.5 rounded-full bg-emerald-400 animate-pulse" />
                            100% Production
                          </span>
                        )}

                        {isPhased && (
                          <span className="text-[10px] font-bold px-2 py-0.5 rounded-full bg-blue-500/15 text-blue-400 border border-blue-500/30 flex items-center gap-1">
                            <span className="h-1.5 w-1.5 rounded-full bg-blue-400 animate-pulse" />
                            {flag.rolloutPercentage}% Canary Phased
                          </span>
                        )}

                        {isKillSwitched && (
                          <span className="text-[10px] font-bold px-2 py-0.5 rounded-full bg-red-500/15 text-red-400 border border-red-500/30 flex items-center gap-1">
                            <ShieldAlert className="h-3 w-3" />
                            Kill-Switched
                          </span>
                        )}
                      </div>

                      <h3 className="text-base font-bold text-foreground leading-snug">{flag.name}</h3>

                      <div className="flex items-center gap-1.5">
                        <button
                          type="button"
                          onClick={() => handleCopyKey(flag.key)}
                          className="inline-flex items-center gap-1 px-2 py-0.5 rounded bg-muted/60 hover:bg-muted text-[11px] font-mono text-muted-foreground hover:text-foreground transition-colors cursor-pointer"
                          title="Click to copy flag key"
                        >
                          {copiedKey === flag.key ? (
                            <Check className="h-3 w-3 text-emerald-400" />
                          ) : (
                            <Copy className="h-3 w-3" />
                          )}
                          {flag.key}
                        </button>
                      </div>
                    </div>

                    {/* Master Switch Button */}
                    <button
                      type="button"
                      onClick={() => handleToggle(flag)}
                      className={`relative inline-flex h-7 w-13 shrink-0 cursor-pointer rounded-full border-2 border-transparent transition-colors duration-200 ease-in-out focus:outline-none ${
                        flag.enabled ? "bg-emerald-600" : "bg-zinc-700"
                      }`}
                      title={flag.enabled ? "Click to trigger kill switch" : "Click to activate feature"}
                    >
                      <span
                        className={`pointer-events-none inline-block h-6 w-6 transform rounded-full bg-white shadow-lg ring-0 transition duration-200 ease-in-out ${
                          flag.enabled ? "translate-x-6" : "translate-x-0"
                        }`}
                      />
                    </button>
                  </div>

                  {/* Description */}
                  <p className="text-xs text-muted-foreground mt-3 line-clamp-2 leading-relaxed">
                    {flag.description || "No description provided."}
                  </p>

                  {/* Rollout Percentage Controls */}
                  <div className="mt-4 p-3 rounded-xl bg-muted/30 border border-border/40 space-y-2">
                    <div className="flex items-center justify-between text-xs">
                      <span className="font-semibold text-foreground flex items-center gap-1.5">
                        <Cpu className="h-3.5 w-3.5 text-primary" />
                        Population Rollout Control
                      </span>
                      <span className="font-bold font-mono text-primary">{flag.rolloutPercentage}%</span>
                    </div>

                    <input
                      type="range"
                      min="0"
                      max="100"
                      step="5"
                      value={flag.rolloutPercentage}
                      onChange={(e) => handleRolloutChange(flag, parseInt(e.target.value, 10))}
                      className="w-full accent-primary h-1.5 bg-muted rounded-lg appearance-none cursor-pointer"
                    />

                    {/* Preset % buttons */}
                    <div className="flex items-center justify-between gap-1 pt-1">
                      {[0, 10, 25, 50, 75, 100].map((pct) => (
                        <button
                          key={pct}
                          type="button"
                          onClick={() => handleRolloutChange(flag, pct)}
                          className={`text-[10px] font-mono px-2 py-0.5 rounded transition-all cursor-pointer ${
                            flag.rolloutPercentage === pct
                              ? "bg-primary text-primary-foreground font-bold shadow-xs"
                              : "bg-card border border-border/60 text-muted-foreground hover:text-foreground hover:bg-muted"
                          }`}
                        >
                          {pct}%
                        </button>
                      ))}
                    </div>
                  </div>

                  {/* Metadata Chips: Audience, Min Version, Platforms */}
                  <div className="flex flex-wrap items-center gap-2 mt-3 text-[11px] text-muted-foreground">
                    <span className="px-2 py-0.5 rounded-md bg-muted/50 border border-border/40 flex items-center gap-1">
                      <ShieldCheck className="h-3 w-3 text-muted-foreground" />
                      Audience: <strong className="text-foreground">{flag.targetAudience}</strong>
                    </span>

                    <span className="px-2 py-0.5 rounded-md bg-muted/50 border border-border/40 flex items-center gap-1">
                      <Smartphone className="h-3 w-3 text-muted-foreground" />
                      Min v<strong className="text-foreground">{flag.minAppVersion}</strong>
                    </span>

                    <span className="px-2 py-0.5 rounded-md bg-muted/50 border border-border/40">
                      Platforms: <strong className="text-foreground">{flag.clientPlatforms}</strong>
                    </span>
                  </div>
                </div>

                {/* Footer Actions */}
                <div className="flex items-center justify-between border-t border-border/40 pt-3 mt-4">
                  <div className="flex items-center gap-1">
                    <button
                      type="button"
                      onClick={() => setViewingPayloadFlag(flag)}
                      className="inline-flex items-center gap-1 px-2.5 py-1 rounded-md bg-muted/50 hover:bg-muted text-xs font-medium text-foreground transition-colors cursor-pointer"
                    >
                      <Code2 className="h-3.5 w-3.5 text-primary" />
                      Remote Config JSON
                    </button>
                    <button
                      type="button"
                      onClick={() => openAuditLogs(flag.key)}
                      className="inline-flex items-center gap-1 px-2.5 py-1 rounded-md bg-muted/50 hover:bg-muted text-xs font-medium text-muted-foreground hover:text-foreground transition-colors cursor-pointer"
                    >
                      <History className="h-3.5 w-3.5" />
                      Audit
                    </button>
                  </div>

                  <div className="flex items-center gap-1">
                    <button
                      type="button"
                      onClick={() => {
                        setEditingFlag({ ...flag });
                        setIsEditModalOpen(true);
                      }}
                      className="p-1.5 rounded-md text-muted-foreground hover:text-foreground hover:bg-muted transition-colors cursor-pointer"
                      title="Edit Flag Configuration"
                    >
                      <Edit3 className="h-4 w-4" />
                    </button>
                    <button
                      type="button"
                      onClick={() => setIsDeleting(flag)}
                      className="p-1.5 rounded-md text-muted-foreground hover:text-red-400 hover:bg-red-500/10 transition-colors cursor-pointer"
                      title="Delete Feature Flag"
                    >
                      <Trash2 className="h-4 w-4" />
                    </button>
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      )}

      {/* Flag Create / Edit Modal */}
      {isEditModalOpen && editingFlag && (
        <Modal
          isOpen={isEditModalOpen}
          onClose={() => {
            setIsEditModalOpen(false);
            setEditingFlag(null);
          }}
          title={editingFlag.id ? `Edit Feature Flag: ${editingFlag.name}` : "Create New Dynamic Feature Flag"}
        >
          <form onSubmit={handleSaveFlag} className="space-y-4">
            {!editingFlag.id && (
              <div className="p-3 rounded-xl bg-purple-500/10 border border-purple-500/20 text-xs">
                <span className="font-bold text-purple-300 block mb-1.5">Load Standard Preset Template:</span>
                <div className="flex flex-wrap gap-2">
                  <button
                    type="button"
                    onClick={() => applyPreset("ocr")}
                    className="px-2.5 py-1 rounded-lg bg-card border border-purple-500/30 text-purple-200 hover:bg-purple-500/20 text-[11px] font-semibold cursor-pointer"
                  >
                    📸 OCR Receipt Parsing
                  </button>
                  <button
                    type="button"
                    onClick={() => applyPreset("gemini")}
                    className="px-2.5 py-1 rounded-lg bg-card border border-purple-500/30 text-purple-200 hover:bg-purple-500/20 text-[11px] font-semibold cursor-pointer"
                  >
                    ✨ Gemini 2.0 Copilot
                  </button>
                  <button
                    type="button"
                    onClick={() => applyPreset("crypto")}
                    className="px-2.5 py-1 rounded-lg bg-card border border-purple-500/30 text-purple-200 hover:bg-purple-500/20 text-[11px] font-semibold cursor-pointer"
                  >
                    📈 Live Crypto & Commodity Tickers
                  </button>
                </div>
              </div>
            )}

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              <div>
                <label className="text-xs font-semibold text-foreground">Unique Flag Key Slug *</label>
                <input
                  type="text"
                  required
                  disabled={Boolean(editingFlag.id)}
                  value={editingFlag.key || ""}
                  onChange={(e) =>
                    setEditingFlag({
                      ...editingFlag,
                      key: e.target.value.toLowerCase().replace(/[^a-z0-9_]/g, ""),
                    })
                  }
                  placeholder="e.g. ocr_receipt_parsing"
                  className="mt-1 w-full px-3 py-2 rounded-lg bg-background border border-border text-xs text-foreground font-mono focus:outline-none focus:ring-1 focus:ring-primary disabled:opacity-50"
                />
              </div>

              <div>
                <label className="text-xs font-semibold text-foreground">Display Name *</label>
                <input
                  type="text"
                  required
                  value={editingFlag.name || ""}
                  onChange={(e) => setEditingFlag({ ...editingFlag, name: e.target.value })}
                  placeholder="e.g. OCR Receipt Parsing & Itemizer"
                  className="mt-1 w-full px-3 py-2 rounded-lg bg-background border border-border text-xs text-foreground focus:outline-none focus:ring-1 focus:ring-primary"
                />
              </div>
            </div>

            <div>
              <label className="text-xs font-semibold text-foreground">Description</label>
              <textarea
                rows={2}
                value={editingFlag.description || ""}
                onChange={(e) => setEditingFlag({ ...editingFlag, description: e.target.value })}
                placeholder="Explain what this flag gates and its intended lifecycle..."
                className="mt-1 w-full px-3 py-2 rounded-lg bg-background border border-border text-xs text-foreground focus:outline-none focus:ring-1 focus:ring-primary"
              />
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
              <div>
                <label className="text-xs font-semibold text-foreground">Category</label>
                <select
                  value={editingFlag.category || "CORE_LEDGER"}
                  onChange={(e) => setEditingFlag({ ...editingFlag, category: e.target.value })}
                  className="mt-1 w-full px-3 py-2 rounded-lg bg-background border border-border text-xs text-foreground focus:outline-none focus:ring-1 focus:ring-primary"
                >
                  <option value="AI_ML">AI & Machine Learning</option>
                  <option value="MARKET_DATA">Market & Crypto Data</option>
                  <option value="CORE_LEDGER">Core Ledger Envelope</option>
                  <option value="UX_EXPERIMENT">UX Experiment</option>
                </select>
              </div>

              <div>
                <label className="text-xs font-semibold text-foreground">Target Audience</label>
                <select
                  value={editingFlag.targetAudience || "ALL"}
                  onChange={(e) => setEditingFlag({ ...editingFlag, targetAudience: e.target.value })}
                  className="mt-1 w-full px-3 py-2 rounded-lg bg-background border border-border text-xs text-foreground focus:outline-none focus:ring-1 focus:ring-primary"
                >
                  <option value="ALL">All Users (Public)</option>
                  <option value="INTERNAL_TESTERS">Internal QA Testers</option>
                  <option value="BETA_COHORT">Beta Cohort</option>
                  <option value="PRO_USERS">Peggy Pro Subscribers Only</option>
                  <option value="CUSTOM_USER_IDS">Specific Custom User IDs</option>
                </select>
              </div>

              <div>
                <label className="text-xs font-semibold text-foreground">Min App Version</label>
                <input
                  type="text"
                  value={editingFlag.minAppVersion || "1.0.0"}
                  onChange={(e) => setEditingFlag({ ...editingFlag, minAppVersion: e.target.value })}
                  placeholder="1.0.0"
                  className="mt-1 w-full px-3 py-2 rounded-lg bg-background border border-border text-xs text-foreground font-mono focus:outline-none focus:ring-1 focus:ring-primary"
                />
              </div>
            </div>

            {/* Rollout slider inside modal */}
            <div className="space-y-1.5 p-3 rounded-xl bg-muted/40 border border-border/50">
              <div className="flex items-center justify-between text-xs">
                <span className="font-semibold text-foreground">Initial Rollout Percentage</span>
                <span className="font-bold font-mono text-primary">{editingFlag.rolloutPercentage ?? 100}%</span>
              </div>
              <input
                type="range"
                min="0"
                max="100"
                step="5"
                value={editingFlag.rolloutPercentage ?? 100}
                onChange={(e) =>
                  setEditingFlag({ ...editingFlag, rolloutPercentage: parseInt(e.target.value, 10) })
                }
                className="w-full accent-primary h-1.5 bg-muted rounded-lg appearance-none cursor-pointer"
              />
            </div>

            {/* Remote Config JSON Payload */}
            <div>
              <div className="flex items-center justify-between mb-1">
                <label className="text-xs font-semibold text-foreground">
                  Remote Config JSON Parameters (Key-Value)
                </label>
                <span className="text-[10px] text-muted-foreground font-mono">Must be valid JSON</span>
              </div>
              <textarea
                rows={4}
                value={editingFlag.payloadJson || "{}"}
                onChange={(e) => setEditingFlag({ ...editingFlag, payloadJson: e.target.value })}
                placeholder='{"max_tokens": 500, "rate_limit_rpm": 60}'
                className="w-full px-3 py-2 rounded-lg bg-background border border-border text-xs text-foreground font-mono focus:outline-none focus:ring-1 focus:ring-primary"
              />
            </div>

            <div className="flex items-center justify-end gap-2 pt-2 border-t border-border">
              <button
                type="button"
                onClick={() => {
                  setIsEditModalOpen(false);
                  setEditingFlag(null);
                }}
                className="px-4 py-2 rounded-lg border border-border text-xs font-semibold text-muted-foreground hover:bg-muted cursor-pointer"
              >
                Cancel
              </button>
              <button
                type="submit"
                className="px-4 py-2 rounded-lg bg-primary text-primary-foreground text-xs font-semibold hover:bg-primary/90 transition-all cursor-pointer shadow-xs"
              >
                {editingFlag.id ? "Save Changes" : "Create Flag"}
              </button>
            </div>
          </form>
        </Modal>
      )}

      {/* JSON Payload Viewer Modal */}
      {viewingPayloadFlag && (
        <Modal
          isOpen={Boolean(viewingPayloadFlag)}
          onClose={() => setViewingPayloadFlag(null)}
          title={`Remote Config: ${viewingPayloadFlag.name}`}
        >
          <div className="space-y-3">
            <div className="flex items-center justify-between text-xs text-muted-foreground">
              <span>Flag Key: <code className="text-foreground">{viewingPayloadFlag.key}</code></span>
              <button
                type="button"
                onClick={() => {
                  navigator.clipboard.writeText(viewingPayloadFlag.payloadJson);
                  toast.success("Payload copied to clipboard");
                }}
                className="inline-flex items-center gap-1 text-primary hover:underline cursor-pointer"
              >
                <Copy className="h-3 w-3" />
                Copy JSON
              </button>
            </div>

            <pre className="p-4 rounded-xl bg-zinc-950 text-emerald-400 font-mono text-xs overflow-x-auto border border-zinc-800">
              {(() => {
                try {
                  return JSON.stringify(JSON.parse(viewingPayloadFlag.payloadJson), null, 2);
                } catch {
                  return viewingPayloadFlag.payloadJson;
                }
              })()}
            </pre>

            <div className="flex justify-end pt-2">
              <button
                type="button"
                onClick={() => setViewingPayloadFlag(null)}
                className="px-4 py-1.5 rounded-lg bg-primary text-primary-foreground text-xs font-semibold cursor-pointer"
              >
                Close
              </button>
            </div>
          </div>
        </Modal>
      )}

      {/* Audit Logs Modal */}
      {isAuditModalOpen && (
        <Modal
          isOpen={isAuditModalOpen}
          onClose={() => setIsAuditModalOpen(false)}
          title="Feature Flag Governance Audit Trail"
        >
          <div className="space-y-3 max-h-[60vh] overflow-y-auto">
            {loadingAudit ? (
              <p className="text-xs text-muted-foreground py-8 text-center">Loading audit events...</p>
            ) : auditLogs.length === 0 ? (
              <p className="text-xs text-muted-foreground py-8 text-center">No change logs recorded yet.</p>
            ) : (
              <div className="space-y-2">
                {auditLogs.map((log) => (
                  <div key={log.id} className="p-3 rounded-xl bg-card border border-border/60 text-xs space-y-1">
                    <div className="flex items-center justify-between">
                      <span className="font-bold text-foreground font-mono">{log.flagKey}</span>
                      <span className="text-[10px] text-muted-foreground">{log.createTime}</span>
                    </div>
                    <div className="flex items-center gap-2">
                      <span className="px-1.5 py-0.5 rounded bg-primary/10 text-primary font-semibold text-[10px]">
                        {log.action}
                      </span>
                      <span className="text-muted-foreground">by {log.changedBy}</span>
                    </div>
                    <div className="text-muted-foreground text-[11px]">
                      {log.oldValue && <span className="line-through mr-2">{log.oldValue}</span>}
                      {log.newValue && <span className="text-foreground font-semibold">{log.newValue}</span>}
                      {log.reason && <p className="italic text-muted-foreground mt-0.5">"{log.reason}"</p>}
                    </div>
                  </div>
                ))}
              </div>
            )}
            <div className="flex justify-end pt-2">
              <button
                type="button"
                onClick={() => setIsAuditModalOpen(false)}
                className="px-4 py-1.5 rounded-lg bg-muted text-foreground text-xs font-semibold cursor-pointer"
              >
                Close
              </button>
            </div>
          </div>
        </Modal>
      )}

      {/* Delete Confirmation Dialog */}
      {isDeleting && (
        <ConfirmDialog
          isOpen={Boolean(isDeleting)}
          title="Delete Feature Flag"
          description={`Are you sure you want to delete feature flag "${isDeleting.name}" (${isDeleting.key})? Client apps evaluating this flag will fall back to their default values.`}
          confirmLabel="Yes, Delete Flag"
          onConfirm={handleDelete}
          onClose={() => setIsDeleting(null)}
        />
      )}
    </div>
  );
}
