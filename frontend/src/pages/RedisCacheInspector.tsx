import { useEffect, useState, useMemo, useRef } from "react";
import {
  Database,
  RefreshCw,
  Search,
  Trash2,
  Clock,
  KeyRound,
  Copy,
  Check,
  Flame,
  ShieldAlert,
  Server,
  Activity,
  Zap,
  HardDrive,
  Eye,
  Plus,
  AlertTriangle,
  X,
  Layers,
  ChevronRight,
  ExternalLink,
  Sparkles,
} from "lucide-react";
import { Button } from "../components/Button";
import {
  Card,
  CardHeader,
  CardTitle,
  CardContent,
  CardDescription,
} from "../components/Card";
import { Modal } from "../components/Modal";
import { ConfirmDialog } from "../components/ConfirmDialog";
import { useToast } from "../components/Toast";
import { apiFetch } from "../lib/apiClient";
import { cn } from "../lib/utils";

export interface RedisServerOverviewDTO {
  connected: boolean;
  statusMessage?: string;
  version?: string;
  redisMode?: string;
  os?: string;
  uptimeDays?: number;
  uptimeSeconds?: number;
  connectedClients?: number;
  usedMemoryHuman?: string;
  usedMemoryBytes?: number;
  usedMemoryPeakHuman?: string;
  usedMemoryPeakBytes?: number;
  memFragmentationRatio?: number;
  totalKeys?: number;
  totalCommandsProcessed?: number;
  instantaneousOpsPerSec?: number;
  keyspaceHits?: number;
  keyspaceMisses?: number;
  hitRatioPercentage?: number;
  categoryCounts?: Record<string, number>;
}

export interface RedisKeySummaryDTO {
  key: string;
  type: string;
  ttlSeconds: number;
  size: number;
  category: string;
}

export interface RedisKeyDetailDTO {
  key: string;
  type: string;
  ttlSeconds: number;
  size: number;
  category: string;
  value?: unknown;
  valueString?: string;
  expiresAtEpochMs?: number;
}

const CATEGORIES = [
  "ALL",
  "Pockets Cache",
  "Transactions Cache",
  "Dashboard Aggregates",
  "Exchange Rates",
  "Commodity Prices",
  "Rate Limit (User)",
  "Rate Limit (IP)",
  "Idempotency & Locks",
  "Token Blacklist",
  "General Cache",
  "Other",
];

export function RedisCacheInspector() {
  const toast = useToast();

  // Primary Data
  const [overview, setOverview] = useState<RedisServerOverviewDTO | null>(null);
  const [keys, setKeys] = useState<RedisKeySummaryDTO[]>([]);
  const [loading, setLoading] = useState(false);
  const [inspectingKey, setInspectingKey] = useState<RedisKeyDetailDTO | null>(null);
  const [inspectorLoading, setInspectorLoading] = useState(false);

  // Filters & Search
  const [searchQuery, setSearchQuery] = useState("");
  const [categoryFilter, setCategoryFilter] = useState("ALL");
  const [selectedKeys, setSelectedKeys] = useState<Set<string>>(new Set());

  // Dynamic client TTL countdown storage (key -> current remaining seconds)
  const [ttlMap, setTtlMap] = useState<Record<string, number>>({});
  const [copiedKey, setCopiedKey] = useState<string | null>(null);
  const [copiedValue, setCopiedValue] = useState(false);

  // Dialog & Modal States
  const [showQuickEvictModal, setShowQuickEvictModal] = useState(false);
  const [showRateLimitModal, setShowRateLimitModal] = useState(false);
  const [showSetTestKeyModal, setShowSetTestKeyModal] = useState(false);
  const [showTtlEditModal, setShowTtlEditModal] = useState(false);
  const [confirmDeleteKey, setConfirmDeleteKey] = useState<string | null>(null);
  const [confirmBatchDelete, setConfirmBatchDelete] = useState(false);

  // Form Inputs
  const [rateLimitTarget, setRateLimitTarget] = useState<"USER" | "IP" | "ALL">("USER");
  const [rateLimitId, setRateLimitId] = useState("");
  const [customEvictPattern, setCustomEvictPattern] = useState("");
  const [newTtlInput, setNewTtlInput] = useState<string>("3600");
  const [testKeyName, setTestKeyName] = useState("CACHE:TEST:DEMO");
  const [testKeyValue, setTestKeyValue] = useState(
    JSON.stringify({ message: "Hello Redis Inspector", timestamp: Date.now() }, null, 2)
  );
  const [testKeyTtl, setTestKeyTtl] = useState("300");

  const [rawViewMode, setRawViewMode] = useState(false);

  // Fetch Overview & Keys
  const fetchAllData = async (pattern = searchQuery, cat = categoryFilter) => {
    setLoading(true);
    try {
      const catParam = cat !== "ALL" ? `&category=${encodeURIComponent(cat)}` : "";
      const searchParam = pattern.trim() ? `?pattern=${encodeURIComponent(pattern.trim())}` : "?pattern=*";

      const [overviewData, keysData] = await Promise.all([
        apiFetch("/api/v1/admin/redis/overview") as Promise<RedisServerOverviewDTO>,
        apiFetch(`/api/v1/admin/redis/keys${searchParam}${catParam}&limit=200`) as Promise<
          RedisKeySummaryDTO[]
        >,
      ]);

      setOverview(overviewData);
      const safeKeys = keysData || [];
      setKeys(safeKeys);

      // Initialize live TTL countdown map
      const initialTtls: Record<string, number> = {};
      safeKeys.forEach((k) => {
        initialTtls[k.key] = k.ttlSeconds;
      });
      setTtlMap(initialTtls);
      setSelectedKeys(new Set());
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to connect to Redis";
      toast.error(msg);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchAllData();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // Live TTL 1-second countdown tick interval
  useEffect(() => {
    const timer = setInterval(() => {
      setTtlMap((prev) => {
        const next: Record<string, number> = {};
        for (const [k, ttl] of Object.entries(prev)) {
          if (ttl > 0) {
            next[k] = ttl - 1;
          } else {
            next[k] = ttl; // Keep permanent (-1) or expired (-2 / 0)
          }
        }
        return next;
      });

      // Also decrement inspectingKey TTL if active
      setInspectingKey((curr) => {
        if (!curr || curr.ttlSeconds <= 0) return curr;
        return { ...curr, ttlSeconds: curr.ttlSeconds - 1 };
      });
    }, 1000);

    return () => clearInterval(timer);
  }, []);

  // Key inspection viewer
  const handleInspectKey = async (key: string) => {
    setInspectorLoading(true);
    try {
      const detail = (await apiFetch(
        `/api/v1/admin/redis/key?key=${encodeURIComponent(key)}`
      )) as RedisKeyDetailDTO;
      setInspectingKey(detail);
      setNewTtlInput(detail.ttlSeconds > 0 ? String(detail.ttlSeconds) : "3600");
    } catch (err: unknown) {
      toast.error(err instanceof Error ? err.message : "Failed to inspect key");
    } finally {
      setInspectorLoading(false);
    }
  };

  // Evict single key
  const handleExecuteDeleteKey = async (key: string) => {
    try {
      await apiFetch(`/api/v1/admin/redis/key?key=${encodeURIComponent(key)}`, {
        method: "DELETE",
      });
      toast.success(`Key '${key}' evicted successfully`);
      if (inspectingKey?.key === key) {
        setInspectingKey(null);
      }
      setConfirmDeleteKey(null);
      fetchAllData();
    } catch (err: unknown) {
      toast.error(err instanceof Error ? err.message : "Failed to evict key");
    }
  };

  // Batch delete selected keys
  const handleExecuteBatchDelete = async () => {
    if (selectedKeys.size === 0) return;
    try {
      const res = (await apiFetch("/api/v1/admin/redis/keys/delete-batch", {
        method: "POST",
        body: { keys: Array.from(selectedKeys) },
      })) as { deletedCount?: number; message?: string };
      toast.success(res.message || `Evicted ${res.deletedCount || selectedKeys.size} key(s)`);
      setConfirmBatchDelete(false);
      setSelectedKeys(new Set());
      if (inspectingKey && selectedKeys.has(inspectingKey.key)) {
        setInspectingKey(null);
      }
      fetchAllData();
    } catch (err: unknown) {
      toast.error(err instanceof Error ? err.message : "Batch eviction failed");
    }
  };

  // Evict by glob pattern or category
  const handleEvictPattern = async (pattern?: string, category?: string) => {
    try {
      const res = (await apiFetch("/api/v1/admin/redis/keys/evict-pattern", {
        method: "POST",
        body: { pattern, category },
      })) as { evictedCount?: number; message?: string };
      toast.success(res.message || `Evicted ${res.evictedCount} key(s)`);
      setShowQuickEvictModal(false);
      setCustomEvictPattern("");
      setInspectingKey(null);
      fetchAllData();
    } catch (err: unknown) {
      toast.error(err instanceof Error ? err.message : "Eviction failed");
    }
  };

  // Reset rate limits
  const handleResetRateLimit = async () => {
    try {
      const res = (await apiFetch("/api/v1/admin/redis/rate-limit/reset", {
        method: "POST",
        body: { targetType: rateLimitTarget, identifier: rateLimitId.trim() },
      })) as { resetCount?: number; message?: string };
      toast.success(res.message || `Reset ${res.resetCount} rate limit record(s)`);
      setShowRateLimitModal(false);
      setRateLimitId("");
      fetchAllData();
    } catch (err: unknown) {
      toast.error(err instanceof Error ? err.message : "Failed to reset rate limit");
    }
  };

  // Update key TTL
  const handleUpdateTtl = async () => {
    if (!inspectingKey) return;
    const ttl = parseInt(newTtlInput.trim(), 10);
    if (isNaN(ttl)) {
      toast.error("Please enter a valid TTL in seconds (-1 for permanent)");
      return;
    }
    try {
      const res = (await apiFetch("/api/v1/admin/redis/ttl", {
        method: "POST",
        body: { key: inspectingKey.key, ttlSeconds: ttl },
      })) as { updated?: boolean; message?: string };
      toast.success(res.message || "TTL updated successfully");
      setShowTtlEditModal(false);
      handleInspectKey(inspectingKey.key);
      fetchAllData();
    } catch (err: unknown) {
      toast.error(err instanceof Error ? err.message : "Failed to update TTL");
    }
  };

  // Seed test key
  const handleCreateTestKey = async () => {
    if (!testKeyName.trim()) {
      toast.error("Key name is required");
      return;
    }
    try {
      await apiFetch("/api/v1/admin/redis/test-key", {
        method: "POST",
        body: {
          key: testKeyName.trim(),
          value: testKeyValue,
          ttlSeconds: parseInt(testKeyTtl, 10) || 3600,
        },
      });
      toast.success(`Key '${testKeyName}' saved in Redis`);
      setShowSetTestKeyModal(false);
      fetchAllData();
      handleInspectKey(testKeyName.trim());
    } catch (err: unknown) {
      toast.error(err instanceof Error ? err.message : "Failed to create test key");
    }
  };

  // Copy helper
  const copyText = (text: string, isKey = true) => {
    navigator.clipboard.writeText(text);
    if (isKey) {
      setCopiedKey(text);
      setTimeout(() => setCopiedKey(null), 2000);
    } else {
      setCopiedValue(true);
      setTimeout(() => setCopiedValue(false), 2000);
    }
  };

  // Format TTL countdown display
  const formatTtl = (ttl?: number) => {
    if (ttl === undefined || ttl === null) return "--";
    if (ttl === -1) return "Permanent";
    if (ttl === -2 || ttl === 0) return "Expired";
    if (ttl < 60) return `${ttl}s`;
    const mins = Math.floor(ttl / 60);
    const secs = ttl % 60;
    if (mins < 60) return `${mins}m ${secs}s`;
    const hours = Math.floor(mins / 60);
    const remMins = mins % 60;
    return `${hours}h ${remMins}m ${secs}s`;
  };

  // Category counts
  const categoryCounts = overview?.categoryCounts || {};

  // Filtered keys
  const filteredKeys = useMemo(() => {
    return keys.filter((k) => {
      const matchesSearch =
        searchQuery === "" ||
        k.key.toLowerCase().includes(searchQuery.toLowerCase()) ||
        k.category.toLowerCase().includes(searchQuery.toLowerCase());
      const matchesCategory =
        categoryFilter === "ALL" || k.category.toLowerCase() === categoryFilter.toLowerCase();
      return matchesSearch && matchesCategory;
    });
  }, [keys, searchQuery, categoryFilter]);

  // Selection toggle
  const toggleSelectKey = (key: string) => {
    setSelectedKeys((prev) => {
      const next = new Set(prev);
      if (next.has(key)) next.delete(key);
      else next.add(key);
      return next;
    });
  };

  const toggleSelectAll = () => {
    if (selectedKeys.size === filteredKeys.length) {
      setSelectedKeys(new Set());
    } else {
      setSelectedKeys(new Set(filteredKeys.map((k) => k.key)));
    }
  };

  return (
    <div className="space-y-6">
      {/* Top Header & Quick Actions */}
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-4">
        <div>
          <div className="flex items-center gap-3">
            <div className="p-2.5 rounded-xl bg-primary/10 border border-primary/20 text-primary">
              <Database className="w-6 h-6" />
            </div>
            <div>
              <h1 className="text-2xl font-bold tracking-tight text-foreground flex items-center gap-2">
                Redis Cache & Key Visual Inspector
                <span className="text-xs px-2.5 py-0.5 rounded-full font-medium bg-emerald-500/10 text-emerald-500 border border-emerald-500/20 flex items-center gap-1.5">
                  <span className="w-1.5 h-1.5 rounded-full bg-emerald-500 animate-pulse" />
                  Live Reactive
                </span>
              </h1>
              <p className="text-sm text-muted-foreground mt-0.5">
                Direct web-based Redis key browser with TTL countdowns, key content viewer, and manual cache eviction / rate limit resets.
              </p>
            </div>
          </div>
        </div>

        {/* Global Toolbar Buttons */}
        <div className="flex flex-wrap items-center gap-2">
          <Button
            variant="outline"
            size="sm"
            onClick={() => fetchAllData()}
            disabled={loading}
            className="gap-2"
          >
            <RefreshCw className={cn("w-4 h-4", loading && "animate-spin")} />
            Refresh
          </Button>

          <Button
            variant="outline"
            size="sm"
            onClick={() => setShowRateLimitModal(true)}
            className="gap-2 border-amber-500/30 text-amber-500 hover:bg-amber-500/10"
          >
            <ShieldAlert className="w-4 h-4" />
            Rate Limit Console
          </Button>

          <Button
            variant="outline"
            size="sm"
            onClick={() => setShowQuickEvictModal(true)}
            className="gap-2 border-rose-500/30 text-rose-500 hover:bg-rose-500/10"
          >
            <Flame className="w-4 h-4" />
            Quick Evict
          </Button>

          <Button
            size="sm"
            onClick={() => setShowSetTestKeyModal(true)}
            className="gap-2"
          >
            <Plus className="w-4 h-4" />
            Add Test Key
          </Button>
        </div>
      </div>

      {/* Redis Server Health & Telemetry Metrics Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        {/* Status Card */}
        <Card className="border-border/60 shadow-sm">
          <CardContent className="p-4">
            <div className="flex items-center justify-between">
              <span className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                Connection & Engine
              </span>
              <Server className="w-4 h-4 text-primary" />
            </div>
            <div className="mt-2 flex items-baseline gap-2">
              <span className="text-xl font-bold">
                {overview?.connected ? (
                  <span className="text-emerald-500 flex items-center gap-1.5">
                    <span className="w-2.5 h-2.5 rounded-full bg-emerald-500" />
                    Online
                  </span>
                ) : (
                  <span className="text-rose-500 flex items-center gap-1.5">
                    <span className="w-2.5 h-2.5 rounded-full bg-rose-500" />
                    Offline
                  </span>
                )}
              </span>
              <span className="text-xs text-muted-foreground font-mono">
                v{overview?.version || "7.x"} ({overview?.redisMode || "standalone"})
              </span>
            </div>
            <p className="text-xs text-muted-foreground mt-2 truncate">
              Uptime: {overview?.uptimeDays ?? 0} days ({overview?.connectedClients ?? 1} clients active)
            </p>
          </CardContent>
        </Card>

        {/* Memory Consumption Card */}
        <Card className="border-border/60 shadow-sm">
          <CardContent className="p-4">
            <div className="flex items-center justify-between">
              <span className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                Memory Footprint
              </span>
              <HardDrive className="w-4 h-4 text-primary" />
            </div>
            <div className="mt-2 flex items-baseline gap-2">
              <span className="text-xl font-bold text-foreground">
                {overview?.usedMemoryHuman || "0 B"}
              </span>
              <span className="text-xs text-muted-foreground">
                Peak: {overview?.usedMemoryPeakHuman || "0 B"}
              </span>
            </div>
            <div className="mt-2 flex items-center justify-between text-xs text-muted-foreground">
              <span>Fragmentation Ratio:</span>
              <span className="font-mono font-medium">
                {overview?.memFragmentationRatio ? overview.memFragmentationRatio.toFixed(2) : "1.00"}
              </span>
            </div>
          </CardContent>
        </Card>

        {/* Key Inventory Card */}
        <Card className="border-border/60 shadow-sm">
          <CardContent className="p-4">
            <div className="flex items-center justify-between">
              <span className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                Keys & Throughput
              </span>
              <Activity className="w-4 h-4 text-primary" />
            </div>
            <div className="mt-2 flex items-baseline gap-2">
              <span className="text-xl font-bold text-foreground">
                {(overview?.totalKeys ?? keys.length).toLocaleString()}
              </span>
              <span className="text-xs text-muted-foreground">total keys</span>
            </div>
            <p className="text-xs text-muted-foreground mt-2">
              {overview?.instantaneousOpsPerSec ?? 0} ops/sec •{" "}
              {overview?.totalCommandsProcessed ? `${(overview.totalCommandsProcessed / 1000).toFixed(1)}k cmd` : "0 cmd"}
            </p>
          </CardContent>
        </Card>

        {/* Hit Ratio Card */}
        <Card className="border-border/60 shadow-sm">
          <CardContent className="p-4">
            <div className="flex items-center justify-between">
              <span className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                Cache Hit Ratio
              </span>
              <Zap className="w-4 h-4 text-amber-500" />
            </div>
            <div className="mt-2 flex items-baseline gap-2">
              <span className="text-xl font-bold text-foreground">
                {overview?.hitRatioPercentage !== undefined ? `${overview.hitRatioPercentage}%` : "100%"}
              </span>
              <span className="text-xs text-muted-foreground">efficiency</span>
            </div>
            {/* Visual Progress Bar */}
            <div className="w-full bg-muted rounded-full h-1.5 mt-2 overflow-hidden">
              <div
                className="bg-emerald-500 h-full rounded-full transition-all duration-500"
                style={{ width: `${Math.min(overview?.hitRatioPercentage ?? 100, 100)}%` }}
              />
            </div>
            <div className="flex justify-between items-center text-[10px] text-muted-foreground mt-1">
              <span>Hits: {overview?.keyspaceHits ?? 0}</span>
              <span>Misses: {overview?.keyspaceMisses ?? 0}</span>
            </div>
          </CardContent>
        </Card>
      </div>

      {/* Domain Category Filter Badges */}
      <div className="flex items-center gap-1.5 overflow-x-auto pb-1 scrollbar-thin">
        {CATEGORIES.map((cat) => {
          const count = cat === "ALL" ? keys.length : categoryCounts[cat] || 0;
          const isActive = categoryFilter === cat;
          return (
            <button
              key={cat}
              onClick={() => {
                setCategoryFilter(cat);
                fetchAllData(searchQuery, cat);
              }}
              className={cn(
                "px-3 py-1.5 rounded-lg text-xs font-medium transition-all whitespace-nowrap flex items-center gap-1.5 border",
                isActive
                  ? "bg-primary text-primary-foreground border-primary shadow-sm"
                  : "bg-card hover:bg-muted text-muted-foreground border-border/80"
              )}
            >
              <span>{cat === "ALL" ? "All Keys" : cat}</span>
              {count > 0 && (
                <span
                  className={cn(
                    "text-[10px] px-1.5 py-0.2 rounded-full font-mono",
                    isActive
                      ? "bg-primary-foreground/20 text-primary-foreground"
                      : "bg-muted text-muted-foreground"
                  )}
                >
                  {count}
                </span>
              )}
            </button>
          );
        })}
      </div>

      {/* Main Grid: Key Browser Table + Visual Inspector Drawer */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
        {/* Key Browser Table (Left 7 or 12 columns) */}
        <div className={cn(inspectingKey ? "lg:col-span-7" : "lg:col-span-12", "space-y-4")}>
          <Card className="border-border/60 shadow-sm">
            <CardHeader className="p-4 border-b border-border/60">
              <div className="flex flex-col sm:flex-row items-stretch sm:items-center justify-between gap-3">
                {/* Search Input */}
                <div className="relative flex-1">
                  <Search className="w-4 h-4 absolute left-3 top-1/2 -translate-y-1/2 text-muted-foreground" />
                  <input
                    type="text"
                    value={searchQuery}
                    onChange={(e) => setSearchQuery(e.target.value)}
                    onKeyDown={(e) => {
                      if (e.key === "Enter") fetchAllData(searchQuery, categoryFilter);
                    }}
                    placeholder="Search Redis keys or pattern (e.g. CACHE:*, RATE_LIMIT:*)..."
                    className="w-full bg-background border border-border rounded-lg pl-9 pr-24 py-1.5 text-sm focus:outline-none focus:ring-2 focus:ring-primary text-foreground placeholder:text-muted-foreground"
                  />
                  {searchQuery && (
                    <button
                      onClick={() => {
                        setSearchQuery("");
                        fetchAllData("", categoryFilter);
                      }}
                      className="absolute right-12 top-1/2 -translate-y-1/2 text-muted-foreground hover:text-foreground text-xs"
                    >
                      Clear
                    </button>
                  )}
                  <button
                    onClick={() => fetchAllData(searchQuery, categoryFilter)}
                    className="absolute right-2 top-1/2 -translate-y-1/2 text-xs font-medium text-primary hover:underline px-1.5 py-0.5 rounded"
                  >
                    Scan
                  </button>
                </div>

                {/* Batch Action Bar */}
                {selectedKeys.size > 0 && (
                  <div className="flex items-center gap-2 bg-destructive/10 text-destructive border border-destructive/20 px-3 py-1 rounded-lg">
                    <span className="text-xs font-semibold">{selectedKeys.size} selected</span>
                    <Button
                      variant="destructive"
                      size="sm"
                      onClick={() => setConfirmBatchDelete(true)}
                      className="h-7 text-xs px-2.5 gap-1.5"
                    >
                      <Trash2 className="w-3.5 h-3.5" />
                      Evict Selected
                    </Button>
                  </div>
                )}
              </div>
            </CardHeader>

            <CardContent className="p-0">
              <div className="overflow-x-auto">
                <table className="w-full text-left text-sm">
                  <thead className="bg-muted/50 text-muted-foreground text-xs uppercase tracking-wider font-semibold border-b border-border/60">
                    <tr>
                      <th className="py-3 px-3 w-8">
                        <input
                          type="checkbox"
                          checked={filteredKeys.length > 0 && selectedKeys.size === filteredKeys.length}
                          onChange={toggleSelectAll}
                          className="rounded border-border text-primary focus:ring-primary w-4 h-4"
                        />
                      </th>
                      <th className="py-3 px-3">Key Name</th>
                      <th className="py-3 px-3">Category</th>
                      <th className="py-3 px-3">Type</th>
                      <th className="py-3 px-3">
                        <span className="flex items-center gap-1">
                          <Clock className="w-3.5 h-3.5 text-primary" />
                          Live TTL
                        </span>
                      </th>
                      <th className="py-3 px-3">Size</th>
                      <th className="py-3 px-3 text-right">Actions</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-border/60">
                    {loading ? (
                      <tr>
                        <td colSpan={7} className="py-12 text-center text-muted-foreground">
                          <div className="flex flex-col items-center justify-center gap-2">
                            <RefreshCw className="w-6 h-6 animate-spin text-primary" />
                            <span>Scanning Redis keyspace...</span>
                          </div>
                        </td>
                      </tr>
                    ) : filteredKeys.length === 0 ? (
                      <tr>
                        <td colSpan={7} className="py-12 text-center text-muted-foreground">
                          <div className="flex flex-col items-center justify-center gap-2">
                            <Database className="w-8 h-8 opacity-40" />
                            <p className="font-medium text-foreground">No matching Redis keys found</p>
                            <p className="text-xs">
                              Try clearing filters, searching for <code className="bg-muted px-1.5 py-0.5 rounded">*</code>, or add a test key.
                            </p>
                            <Button
                              size="sm"
                              variant="outline"
                              onClick={() => setShowSetTestKeyModal(true)}
                              className="mt-2 gap-1.5"
                            >
                              <Plus className="w-4 h-4" /> Seed Test Key
                            </Button>
                          </div>
                        </td>
                      </tr>
                    ) : (
                      filteredKeys.map((item) => {
                        const currentTtl = ttlMap[item.key] ?? item.ttlSeconds;
                        const isSelected = selectedKeys.has(item.key);
                        const isInspected = inspectingKey?.key === item.key;

                        // TTL Styling Badges
                        let ttlBadgeStyle = "bg-emerald-500/10 text-emerald-500 border-emerald-500/20";
                        if (currentTtl === -1) {
                          ttlBadgeStyle = "bg-sky-500/10 text-sky-400 border-sky-500/20";
                        } else if (currentTtl <= 0 || currentTtl === -2) {
                          ttlBadgeStyle = "bg-muted text-muted-foreground border-border";
                        } else if (currentTtl < 300) {
                          ttlBadgeStyle = "bg-rose-500/10 text-rose-400 border-rose-500/20 animate-pulse";
                        } else if (currentTtl < 3600) {
                          ttlBadgeStyle = "bg-amber-500/10 text-amber-400 border-amber-500/20";
                        }

                        return (
                          <tr
                            key={item.key}
                            onClick={() => handleInspectKey(item.key)}
                            className={cn(
                              "cursor-pointer transition-colors hover:bg-muted/40",
                              isInspected && "bg-primary/10 border-l-4 border-l-primary",
                              isSelected && "bg-muted/30"
                            )}
                          >
                            <td className="py-2.5 px-3" onClick={(e) => e.stopPropagation()}>
                              <input
                                type="checkbox"
                                checked={isSelected}
                                onChange={() => toggleSelectKey(item.key)}
                                className="rounded border-border text-primary focus:ring-primary w-4 h-4"
                              />
                            </td>
                            <td className="py-2.5 px-3">
                              <div className="flex items-center gap-2 max-w-[260px] sm:max-w-xs md:max-w-sm">
                                <span className="font-mono text-xs font-semibold text-foreground truncate" title={item.key}>
                                  {item.key}
                                </span>
                                <button
                                  type="button"
                                  onClick={(e) => {
                                    e.stopPropagation();
                                    copyText(item.key, true);
                                  }}
                                  className="text-muted-foreground hover:text-foreground opacity-60 hover:opacity-100 transition-opacity"
                                  title="Copy key name"
                                >
                                  {copiedKey === item.key ? (
                                    <Check className="w-3.5 h-3.5 text-emerald-500" />
                                  ) : (
                                    <Copy className="w-3.5 h-3.5" />
                                  )}
                                </button>
                              </div>
                            </td>
                            <td className="py-2.5 px-3">
                              <span className="text-[11px] px-2 py-0.5 rounded-full bg-muted font-medium text-muted-foreground whitespace-nowrap">
                                {item.category}
                              </span>
                            </td>
                            <td className="py-2.5 px-3">
                              <span className="font-mono text-xs uppercase px-1.5 py-0.5 rounded bg-muted/80 text-foreground font-semibold">
                                {item.type}
                              </span>
                            </td>
                            <td className="py-2.5 px-3 font-mono text-xs">
                              <span
                                className={cn(
                                  "inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-xs font-semibold border",
                                  ttlBadgeStyle
                                )}
                              >
                                <Clock className="w-3 h-3" />
                                {formatTtl(currentTtl)}
                              </span>
                            </td>
                            <td className="py-2.5 px-3 text-xs text-muted-foreground font-mono">
                              {item.size > 0 ? `${item.size} items` : "--"}
                            </td>
                            <td className="py-2.5 px-3 text-right" onClick={(e) => e.stopPropagation()}>
                              <div className="flex items-center justify-end gap-1">
                                <Button
                                  variant="ghost"
                                  size="sm"
                                  onClick={() => handleInspectKey(item.key)}
                                  className="h-7 w-7 p-0 text-muted-foreground hover:text-foreground"
                                  title="Inspect key value"
                                >
                                  <Eye className="w-3.5 h-3.5" />
                                </Button>
                                <Button
                                  variant="ghost"
                                  size="sm"
                                  onClick={() => setConfirmDeleteKey(item.key)}
                                  className="h-7 w-7 p-0 text-destructive/70 hover:text-destructive hover:bg-destructive/10"
                                  title="Evict this key"
                                >
                                  <Trash2 className="w-3.5 h-3.5" />
                                </Button>
                              </div>
                            </td>
                          </tr>
                        );
                      })
                    )}
                  </tbody>
                </table>
              </div>
              <div className="p-3 border-t border-border/60 flex items-center justify-between text-xs text-muted-foreground">
                <span>
                  Showing {filteredKeys.length} of {keys.length} loaded keys
                </span>
                <span>Click any row to open the Key Visual Inspector</span>
              </div>
            </CardContent>
          </Card>
        </div>

        {/* Key Visual Content Inspector Drawer (Right 5 columns) */}
        {inspectingKey && (
          <div className="lg:col-span-5 sticky top-6 space-y-4 animate-in fade-in slide-in-from-right-4 duration-200">
            <Card className="border-border/80 shadow-lg bg-card">
              <CardHeader className="p-4 border-b border-border/60 flex flex-row items-start justify-between">
                <div className="space-y-1 max-w-[80%]">
                  <div className="flex items-center gap-2">
                    <span className="font-mono text-xs uppercase px-2 py-0.5 rounded bg-primary/10 text-primary font-bold border border-primary/20">
                      {inspectingKey.type}
                    </span>
                    <span className="text-xs px-2 py-0.5 rounded-full bg-muted font-medium text-muted-foreground">
                      {inspectingKey.category}
                    </span>
                  </div>
                  <CardTitle className="text-sm font-mono break-all leading-tight text-foreground">
                    {inspectingKey.key}
                  </CardTitle>
                </div>
                <button
                  onClick={() => setInspectingKey(null)}
                  className="text-muted-foreground hover:text-foreground p-1 rounded-md hover:bg-muted"
                >
                  <X className="w-4 h-4" />
                </button>
              </CardHeader>

              <CardContent className="p-4 space-y-4">
                {/* Key Metadata Grid */}
                <div className="grid grid-cols-2 gap-2 bg-muted/40 p-3 rounded-lg border border-border/60 text-xs">
                  <div>
                    <span className="text-muted-foreground">Live TTL Countdown:</span>
                    <div className="mt-0.5 font-mono font-semibold flex items-center gap-1.5 text-foreground">
                      <Clock className="w-3.5 h-3.5 text-amber-500" />
                      {formatTtl(inspectingKey.ttlSeconds)}
                    </div>
                  </div>
                  <div>
                    <span className="text-muted-foreground">Size / Elements:</span>
                    <div className="mt-0.5 font-mono font-semibold text-foreground">
                      {inspectingKey.size > 0 ? `${inspectingKey.size} bytes / items` : "N/A"}
                    </div>
                  </div>
                  {inspectingKey.expiresAtEpochMs && (
                    <div className="col-span-2 pt-1 border-t border-border/40 text-[11px] text-muted-foreground">
                      Expires At: {new Date(inspectingKey.expiresAtEpochMs).toLocaleString()}
                    </div>
                  )}
                </div>

                {/* Drawer Action Bar */}
                <div className="flex flex-wrap items-center gap-2 pt-1">
                  <Button
                    variant="outline"
                    size="sm"
                    onClick={() => setShowTtlEditModal(true)}
                    className="h-8 text-xs gap-1.5"
                  >
                    <Clock className="w-3.5 h-3.5" />
                    Modify TTL
                  </Button>

                  <Button
                    variant="outline"
                    size="sm"
                    onClick={() => handleInspectKey(inspectingKey.key)}
                    disabled={inspectorLoading}
                    className="h-8 text-xs gap-1.5"
                  >
                    <RefreshCw className={cn("w-3.5 h-3.5", inspectorLoading && "animate-spin")} />
                    Reload
                  </Button>

                  <Button
                    variant="destructive"
                    size="sm"
                    onClick={() => setConfirmDeleteKey(inspectingKey.key)}
                    className="h-8 text-xs gap-1.5 ml-auto"
                  >
                    <Trash2 className="w-3.5 h-3.5" />
                    Evict Key
                  </Button>
                </div>

                {/* Content Viewer Header & Toggle */}
                <div className="flex items-center justify-between pt-2">
                  <div className="flex items-center gap-2">
                    <span className="text-xs font-semibold uppercase tracking-wider text-muted-foreground">
                      Key Content
                    </span>
                    <button
                      onClick={() => setRawViewMode(!rawViewMode)}
                      className="text-[11px] text-primary hover:underline font-medium"
                    >
                      {rawViewMode ? "Pretty Formatted" : "Raw JSON"}
                    </button>
                  </div>

                  <Button
                    variant="ghost"
                    size="sm"
                    onClick={() => copyText(inspectingKey.valueString || "", false)}
                    className="h-7 text-xs px-2 gap-1 text-muted-foreground hover:text-foreground"
                  >
                    {copiedValue ? (
                      <>
                        <Check className="w-3.5 h-3.5 text-emerald-500" />
                        <span className="text-emerald-500">Copied</span>
                      </>
                    ) : (
                      <>
                        <Copy className="w-3.5 h-3.5" />
                        <span>Copy Content</span>
                      </>
                    )}
                  </Button>
                </div>

                {/* Formatted Code Box */}
                <div className="relative rounded-lg overflow-hidden border border-border/80 bg-slate-950 font-mono text-xs">
                  <div className="max-h-[380px] overflow-auto p-3 text-slate-100 whitespace-pre scrollbar-thin">
                    {inspectorLoading ? (
                      <div className="py-8 text-center text-slate-400">
                        <RefreshCw className="w-5 h-5 animate-spin mx-auto mb-2" />
                        Loading payload...
                      </div>
                    ) : inspectingKey.valueString ? (
                      inspectingKey.valueString
                    ) : (
                      <span className="text-slate-500 italic">(empty value or key expired)</span>
                    )}
                  </div>
                </div>
              </CardContent>
            </Card>
          </div>
        )}
      </div>

      {/* MODAL 1: Quick Evict Preset Modal */}
      <Modal
        isOpen={showQuickEvictModal}
        onClose={() => setShowQuickEvictModal(false)}
        title="Quick Cache Eviction Console"
        size="lg"
      >
        <div className="space-y-4">
          <p className="text-xs text-muted-foreground">
            Instantly invalidate cached microservice aggregates, exchange rates, or distributed locks without dropping the Redis server.
          </p>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
            <button
              onClick={() => handleEvictPattern("CACHE:*POCKET*")}
              className="text-left p-3 rounded-lg border border-border/80 bg-card hover:bg-muted transition-all group"
            >
              <div className="font-semibold text-xs text-foreground group-hover:text-primary flex items-center justify-between">
                User Pockets Caches
                <Flame className="w-3.5 h-3.5 text-rose-500" />
              </div>
              <p className="text-[11px] text-muted-foreground mt-1">
                Evicts <code className="font-mono">CACHE:*POCKET*</code>
              </p>
            </button>

            <button
              onClick={() => handleEvictPattern("CACHE:DASHBOARD:*")}
              className="text-left p-3 rounded-lg border border-border/80 bg-card hover:bg-muted transition-all group"
            >
              <div className="font-semibold text-xs text-foreground group-hover:text-primary flex items-center justify-between">
                Dashboard Aggregates
                <Flame className="w-3.5 h-3.5 text-rose-500" />
              </div>
              <p className="text-[11px] text-muted-foreground mt-1">
                Evicts <code className="font-mono">CACHE:DASHBOARD:*</code>
              </p>
            </button>

            <button
              onClick={() => handleEvictPattern("CACHE:RATES:*")}
              className="text-left p-3 rounded-lg border border-border/80 bg-card hover:bg-muted transition-all group"
            >
              <div className="font-semibold text-xs text-foreground group-hover:text-primary flex items-center justify-between">
                Exchange Rates Cache
                <Flame className="w-3.5 h-3.5 text-rose-500" />
              </div>
              <p className="text-[11px] text-muted-foreground mt-1">
                Evicts <code className="font-mono">CACHE:RATES:*</code>
              </p>
            </button>

            <button
              onClick={() => handleEvictPattern("CACHE:COMMODITY:*")}
              className="text-left p-3 rounded-lg border border-border/80 bg-card hover:bg-muted transition-all group"
            >
              <div className="font-semibold text-xs text-foreground group-hover:text-primary flex items-center justify-between">
                Commodity Prices Cache
                <Flame className="w-3.5 h-3.5 text-rose-500" />
              </div>
              <p className="text-[11px] text-muted-foreground mt-1">
                Evicts <code className="font-mono">CACHE:COMMODITY:*</code>
              </p>
            </button>

            <button
              onClick={() => handleEvictPattern("IDEMPOTENCY:*")}
              className="text-left p-3 rounded-lg border border-border/80 bg-card hover:bg-muted transition-all group"
            >
              <div className="font-semibold text-xs text-foreground group-hover:text-primary flex items-center justify-between">
                Idempotency & Locks
                <Flame className="w-3.5 h-3.5 text-rose-500" />
              </div>
              <p className="text-[11px] text-muted-foreground mt-1">
                Evicts <code className="font-mono">IDEMPOTENCY:*</code>
              </p>
            </button>

            <button
              onClick={() => handleEvictPattern("CACHE:*")}
              className="text-left p-3 rounded-lg border border-rose-500/30 bg-rose-500/5 hover:bg-rose-500/10 transition-all group"
            >
              <div className="font-semibold text-xs text-rose-500 flex items-center justify-between">
                Purge All Caches (CACHE:*)
                <Flame className="w-3.5 h-3.5 text-rose-500" />
              </div>
              <p className="text-[11px] text-muted-foreground mt-1">
                Full eviction of all cached entities
              </p>
            </button>
          </div>

          {/* Custom Glob Pattern Eviction */}
          <div className="pt-3 border-t border-border/60">
            <label className="text-xs font-semibold text-foreground block mb-1">
              Custom Glob Pattern Eviction
            </label>
            <div className="flex gap-2">
              <input
                type="text"
                value={customEvictPattern}
                onChange={(e) => setCustomEvictPattern(e.target.value)}
                placeholder="e.g. CACHE:USER_POCKETS:*, SESSION:*"
                className="flex-1 bg-background border border-border rounded-lg px-3 py-1.5 text-xs font-mono text-foreground focus:outline-none focus:ring-2 focus:ring-primary"
              />
              <Button
                variant="destructive"
                size="sm"
                onClick={() => handleEvictPattern(customEvictPattern)}
                disabled={!customEvictPattern.trim()}
                className="text-xs"
              >
                Evict Matching
              </Button>
            </div>
          </div>
        </div>
      </Modal>

      {/* MODAL 2: Rate Limit Reset Console Modal */}
      <Modal
        isOpen={showRateLimitModal}
        onClose={() => setShowRateLimitModal(false)}
        title="Rate Limit Reset Console"
        size="md"
      >
        <div className="space-y-4">
          <p className="text-xs text-muted-foreground">
            Clear Gateway token-bucket throttles for blocked users or IPs without restarting the API Gateway.
          </p>

          <div className="space-y-2">
            <label className="text-xs font-semibold text-foreground">Target Rate Limit Domain</label>
            <div className="grid grid-cols-3 gap-2">
              {(["USER", "IP", "ALL"] as const).map((mode) => (
                <button
                  key={mode}
                  type="button"
                  onClick={() => setRateLimitTarget(mode)}
                  className={cn(
                    "py-1.5 text-xs font-medium rounded-lg border transition-all",
                    rateLimitTarget === mode
                      ? "bg-primary text-primary-foreground border-primary"
                      : "bg-card text-muted-foreground border-border hover:bg-muted"
                  )}
                >
                  {mode === "USER" ? "User ID" : mode === "IP" ? "IP Address" : "All Rate Limits"}
                </button>
              ))}
            </div>
          </div>

          {rateLimitTarget !== "ALL" && (
            <div className="space-y-1.5">
              <label className="text-xs font-semibold text-foreground">
                {rateLimitTarget === "USER" ? "Target User ID" : "Target Client IP"}
              </label>
              <input
                type="text"
                value={rateLimitId}
                onChange={(e) => setRateLimitId(e.target.value)}
                placeholder={
                  rateLimitTarget === "USER"
                    ? "e.g. 42 (leave empty to reset all users)"
                    : "e.g. 192.168.1.100 (leave empty to reset all IPs)"
                }
                className="w-full bg-background border border-border rounded-lg px-3 py-1.5 text-xs font-mono text-foreground focus:outline-none focus:ring-2 focus:ring-primary"
              />
            </div>
          )}

          <div className="pt-2 flex justify-end gap-2">
            <Button variant="outline" size="sm" onClick={() => setShowRateLimitModal(false)}>
              Cancel
            </Button>
            <Button
              size="sm"
              onClick={handleResetRateLimit}
              className="bg-amber-600 hover:bg-amber-700 text-white gap-1.5"
            >
              <ShieldAlert className="w-4 h-4" />
              Reset Rate Limit
            </Button>
          </div>
        </div>
      </Modal>

      {/* MODAL 3: TTL Edit Popover Modal */}
      <Modal
        isOpen={showTtlEditModal}
        onClose={() => setShowTtlEditModal(false)}
        title="Modify Key TTL / Expiry"
        size="sm"
      >
        <div className="space-y-3">
          <p className="text-xs text-muted-foreground break-all">
            Target Key: <code className="font-mono text-foreground">{inspectingKey?.key}</code>
          </p>

          <div className="space-y-1.5">
            <label className="text-xs font-semibold text-foreground">
              New TTL in Seconds (-1 for Permanent)
            </label>
            <input
              type="number"
              value={newTtlInput}
              onChange={(e) => setNewTtlInput(e.target.value)}
              className="w-full bg-background border border-border rounded-lg px-3 py-1.5 text-xs font-mono text-foreground focus:outline-none focus:ring-2 focus:ring-primary"
            />
          </div>

          <div className="flex flex-wrap gap-1.5 pt-1">
            {[
              { label: "5m", sec: 300 },
              { label: "1h", sec: 3600 },
              { label: "24h", sec: 86400 },
              { label: "Permanent", sec: -1 },
            ].map((p) => (
              <button
                key={p.label}
                type="button"
                onClick={() => setNewTtlInput(String(p.sec))}
                className="text-xs px-2 py-1 rounded bg-muted hover:bg-muted/80 text-foreground font-mono"
              >
                {p.label}
              </button>
            ))}
          </div>

          <div className="pt-3 flex justify-end gap-2 border-t border-border/60">
            <Button variant="outline" size="sm" onClick={() => setShowTtlEditModal(false)}>
              Cancel
            </Button>
            <Button size="sm" onClick={handleUpdateTtl}>
              Save TTL
            </Button>
          </div>
        </div>
      </Modal>

      {/* MODAL 4: Test Key Seeder Modal */}
      <Modal
        isOpen={showSetTestKeyModal}
        onClose={() => setShowSetTestKeyModal(false)}
        title="Seed New Redis Test Key"
        size="md"
      >
        <div className="space-y-3">
          <p className="text-xs text-muted-foreground">
            Quickly insert a test key into Redis to verify serialization and test the visual inspector live.
          </p>

          <div className="space-y-1.5">
            <label className="text-xs font-semibold text-foreground">Key Name</label>
            <input
              type="text"
              value={testKeyName}
              onChange={(e) => setTestKeyName(e.target.value)}
              placeholder="CACHE:TEST:..."
              className="w-full bg-background border border-border rounded-lg px-3 py-1.5 text-xs font-mono text-foreground focus:outline-none focus:ring-2 focus:ring-primary"
            />
          </div>

          <div className="space-y-1.5">
            <label className="text-xs font-semibold text-foreground">TTL (Seconds)</label>
            <input
              type="number"
              value={testKeyTtl}
              onChange={(e) => setTestKeyTtl(e.target.value)}
              className="w-full bg-background border border-border rounded-lg px-3 py-1.5 text-xs font-mono text-foreground focus:outline-none focus:ring-2 focus:ring-primary"
            />
          </div>

          <div className="space-y-1.5">
            <label className="text-xs font-semibold text-foreground">Value (String or JSON)</label>
            <textarea
              rows={5}
              value={testKeyValue}
              onChange={(e) => setTestKeyValue(e.target.value)}
              className="w-full bg-slate-950 text-slate-100 font-mono border border-border rounded-lg p-2.5 text-xs focus:outline-none focus:ring-2 focus:ring-primary"
            />
          </div>

          <div className="pt-2 flex justify-end gap-2">
            <Button variant="outline" size="sm" onClick={() => setShowSetTestKeyModal(false)}>
              Cancel
            </Button>
            <Button size="sm" onClick={handleCreateTestKey} className="gap-1.5">
              <Sparkles className="w-4 h-4" />
              Save into Redis
            </Button>
          </div>
        </div>
      </Modal>

      {/* CONFIRMATION: Evict Single Key */}
      <ConfirmDialog
        isOpen={Boolean(confirmDeleteKey)}
        title="Evict Redis Key"
        description={
          <div>
            Are you sure you want to evict <code className="font-mono text-foreground font-semibold">{confirmDeleteKey}</code> from Redis?
            Any dependent microservice will recompute or query the database on next access.
          </div>
        }
        confirmLabel="Evict Key"
        onConfirm={() => confirmDeleteKey && handleExecuteDeleteKey(confirmDeleteKey)}
        onClose={() => setConfirmDeleteKey(null)}
      />

      {/* CONFIRMATION: Batch Evict Selected Keys */}
      <ConfirmDialog
        isOpen={confirmBatchDelete}
        title="Evict Selected Keys"
        description={`Are you sure you want to permanently evict ${selectedKeys.size} selected key(s) from Redis?`}
        confirmLabel={`Evict ${selectedKeys.size} Keys`}
        onConfirm={handleExecuteBatchDelete}
        onClose={() => setConfirmBatchDelete(false)}
      />
    </div>
  );
}
