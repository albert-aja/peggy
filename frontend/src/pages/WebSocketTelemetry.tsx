import { useState, useEffect, useMemo, useRef } from "react";
import {
  Radio,
  Wifi,
  Activity,
  ArrowDownCircle,
  ArrowUpCircle,
  Users,
  FolderKanban,
  ShieldCheck,
  Play,
  Pause,
  RefreshCw,
  Send,
  AlertTriangle,
  Terminal,
  Search,
  CheckCircle,
  Info,
  Zap,
  Clock,
  MessageSquare,
  Copy,
  Check,
  UserX,
  ExternalLink,
} from "lucide-react";
import {
  ResponsiveContainer,
  AreaChart,
  Area,
  XAxis,
  YAxis,
  Tooltip,
  CartesianGrid,
  Legend,
} from "recharts";
import { apiFetch } from "../lib/apiClient";
import { Card, CardContent, CardHeader, CardTitle, CardDescription } from "../components/Card";
import { Modal } from "../components/Modal";
import { useToast } from "../components/Toast";

export interface ThroughputDataPoint {
  timestamp: number;
  timeLabel: string;
  inboundPerSec: number;
  outboundPerSec: number;
  activeSessions: number;
}

export interface RealtimeSessionMetadata {
  id?: string;
  sessionId: string;
  userId: number | null;
  userName?: string;
  remoteAddress: string;
  connectedAt: number;
  lastActiveAt: number;
  durationSeconds: number;
  messagesIn: number;
  messagesOut: number;
  subscribedPockets: number[];
  status: string;
}

export interface CollaboratorPresence {
  userId: number;
  userName: string;
  avatarUrl?: string;
  pocketId: number;
  status: string;
  action: string;
  lastActiveTime: number;
}

export interface PocketRoomPresence {
  pocketId: number;
  roomName: string;
  activeUserCount: number;
  collaborators: CollaboratorPresence[];
}

export interface RealtimeTelemetryEvent {
  id: string;
  timestamp: number;
  timeFormatted: string;
  type: string;
  sessionId?: string;
  userId?: number;
  userName?: string;
  pocketId?: number;
  details: string;
  level: "INFO" | "SUCCESS" | "WARN" | "ERROR";
}

export interface RealtimeTelemetryOverview {
  activeWebSocketSessions: number;
  connectedUsers: number;
  activePocketRooms: number;
  totalActiveCollaborators: number;
  totalMessagesIn: number;
  totalMessagesOut: number;
  totalErrors: number;
  inboundRatePerSec: number;
  outboundRatePerSec: number;
  peakConcurrentSessions: number;
  uptimeSeconds: number;
  serverStatus: string;
  throughputHistory: ThroughputDataPoint[];
  activeSessions: RealtimeSessionMetadata[];
  presenceRooms: PocketRoomPresence[];
  recentEvents: RealtimeTelemetryEvent[];
}

export function WebSocketTelemetry() {
  const { showToast } = useToast();

  const [data, setData] = useState<RealtimeTelemetryOverview | null>(null);
  const [loading, setLoading] = useState<boolean>(true);
  const [refreshInterval, setRefreshInterval] = useState<number>(2000); // 2 seconds default
  const [activeTab, setActiveTab] = useState<"sessions" | "presence" | "events">("sessions");

  // Search & Filters
  const [sessionSearch, setSessionSearch] = useState<string>("");
  const [eventSearch, setEventSearch] = useState<string>("");
  const [eventLevelFilter, setEventLevelFilter] = useState<string>("ALL");
  const [autoScrollLogs, setAutoScrollLogs] = useState<boolean>(true);
  const [copiedId, setCopiedId] = useState<string | null>(null);

  // Modals state
  const [isBroadcastOpen, setIsBroadcastOpen] = useState<boolean>(false);
  const [isSimulateOpen, setIsSimulateOpen] = useState<boolean>(false);
  const [isDisconnectOpen, setIsDisconnectOpen] = useState<boolean>(false);
  const [sessionToDisconnect, setSessionToDisconnect] = useState<RealtimeSessionMetadata | null>(null);
  const [disconnectReason, setDisconnectReason] = useState<string>("Manual termination from admin console");

  // Broadcast Form
  const [broadcastType, setBroadcastType] = useState<string>("TOAST");
  const [broadcastPriority, setBroadcastPriority] = useState<string>("NORMAL");
  const [broadcastTitle, setBroadcastTitle] = useState<string>("System Notice");
  const [broadcastMessage, setBroadcastMessage] = useState<string>("Peggy real-time sync service is operating smoothly.");
  const [broadcastTargetPocket, setBroadcastTargetPocket] = useState<string>("");
  const [broadcastTargetUser, setBroadcastTargetUser] = useState<string>("");
  const [isSubmittingBroadcast, setIsSubmittingBroadcast] = useState<boolean>(false);

  // Simulation Form
  const [simMessageCount, setSimMessageCount] = useState<number>(40);
  const [simMockClients, setSimMockClients] = useState<number>(3);
  const [simPocketId, setSimPocketId] = useState<string>("101");
  const [isSubmittingSim, setIsSubmittingSim] = useState<boolean>(false);

  const logContainerRef = useRef<HTMLDivElement>(null);

  // Fetch telemetry overview
  const fetchTelemetry = async (silent = false) => {
    try {
      if (!silent) setLoading(true);
      const res = (await apiFetch("/api/realtime/admin/telemetry")) as RealtimeTelemetryOverview;
      setData(res);
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to load telemetry metrics";
      if (!silent) {
        showToast(msg, "error");
      }
    } finally {
      if (!silent) setLoading(false);
    }
  };

  useEffect(() => {
    fetchTelemetry(false);
  }, []);

  // Polling interval hook
  useEffect(() => {
    if (refreshInterval <= 0) return;
    const interval = setInterval(() => {
      fetchTelemetry(true);
    }, refreshInterval);

    return () => clearInterval(interval);
  }, [refreshInterval]);

  // Auto-scroll logs
  useEffect(() => {
    if (autoScrollLogs && logContainerRef.current) {
      logContainerRef.current.scrollTop = 0;
    }
  }, [data?.recentEvents, autoScrollLogs]);

  // Copy helper
  const handleCopy = (text: string) => {
    navigator.clipboard.writeText(text);
    setCopiedId(text);
    showToast("Copied to clipboard", "success");
    setTimeout(() => setCopiedId(null), 2000);
  };

  // Format uptime
  const formatUptime = (seconds: number) => {
    if (!seconds) return "0s";
    const d = Math.floor(seconds / (3600 * 24));
    const h = Math.floor((seconds % (3600 * 24)) / 3600);
    const m = Math.floor((seconds % 3600) / 60);
    const s = seconds % 60;
    if (d > 0) return `${d}d ${h}h ${m}m`;
    if (h > 0) return `${h}h ${m}m ${s}s`;
    if (m > 0) return `${m}m ${s}s`;
    return `${s}s`;
  };

  // Format Duration
  const formatDuration = (seconds: number) => {
    if (!seconds || seconds < 0) return "just now";
    const m = Math.floor(seconds / 60);
    const s = seconds % 60;
    if (m > 0) return `${m}m ${s}s`;
    return `${s}s`;
  };

  // Broadcast Handler
  const handleSendBroadcast = async () => {
    try {
      setIsSubmittingBroadcast(true);
      const payload = {
        type: broadcastType,
        priority: broadcastPriority,
        title: broadcastTitle,
        message: broadcastMessage,
        targetPocketId: broadcastTargetPocket ? Number(broadcastTargetPocket) : null,
        targetUserId: broadcastTargetUser ? Number(broadcastTargetUser) : null,
      };

      const res = (await apiFetch("/api/realtime/admin/broadcast", {
        method: "POST",
        body: payload,
      })) as { delivered: number; title: string };

      showToast(
        `Broadcast sent to ${res.delivered} active client${res.delivered === 1 ? "" : "s"}!`,
        "success"
      );
      setIsBroadcastOpen(false);
      await fetchTelemetry(true);
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to broadcast message";
      showToast(msg, "error");
    } finally {
      setIsSubmittingBroadcast(false);
    }
  };

  // Disconnect Handler
  const handleConfirmDisconnect = async () => {
    if (!sessionToDisconnect) return;
    try {
      await apiFetch(
        `/api/realtime/admin/sessions/${encodeURIComponent(sessionToDisconnect.sessionId)}/disconnect?reason=${encodeURIComponent(
          disconnectReason
        )}`,
        { method: "POST" }
      );
      showToast(`Session ${sessionToDisconnect.sessionId.substring(0, 8)} disconnected.`, "success");
      setIsDisconnectOpen(false);
      setSessionToDisconnect(null);
      await fetchTelemetry(true);
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to disconnect session";
      showToast(msg, "error");
    }
  };

  // Simulate Traffic Handler
  const handleSimulateTraffic = async () => {
    try {
      setIsSubmittingSim(true);
      const payload = {
        messageCount: simMessageCount,
        mockClients: simMockClients,
        pocketId: simPocketId ? Number(simPocketId) : 101,
      };

      await apiFetch("/api/realtime/admin/simulate-traffic", {
        method: "POST",
        body: payload,
      });

      showToast(`Traffic burst simulated with ${simMessageCount} msgs & ${simMockClients} mock collaborators!`, "success");
      setIsSimulateOpen(false);
      await fetchTelemetry(true);
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to simulate traffic";
      showToast(msg, "error");
    } finally {
      setIsSubmittingSim(false);
    }
  };

  // Filtered Sessions
  const filteredSessions = useMemo(() => {
    if (!data?.activeSessions) return [];
    return data.activeSessions.filter((sess) => {
      const matchesSearch =
        !sessionSearch ||
        sess.sessionId.toLowerCase().includes(sessionSearch.toLowerCase()) ||
        (sess.userId !== null && String(sess.userId).includes(sessionSearch)) ||
        sess.remoteAddress.toLowerCase().includes(sessionSearch.toLowerCase()) ||
        (sess.userName && sess.userName.toLowerCase().includes(sessionSearch.toLowerCase()));
      return matchesSearch;
    });
  }, [data?.activeSessions, sessionSearch]);

  // Filtered Events
  const filteredEvents = useMemo(() => {
    if (!data?.recentEvents) return [];
    return data.recentEvents.filter((ev) => {
      const matchesLevel = eventLevelFilter === "ALL" || ev.level === eventLevelFilter;
      const matchesSearch =
        !eventSearch ||
        ev.type.toLowerCase().includes(eventSearch.toLowerCase()) ||
        ev.details.toLowerCase().includes(eventSearch.toLowerCase()) ||
        (ev.sessionId && ev.sessionId.toLowerCase().includes(eventSearch.toLowerCase())) ||
        (ev.userId && String(ev.userId).includes(eventSearch));
      return matchesLevel && matchesSearch;
    });
  }, [data?.recentEvents, eventSearch, eventLevelFilter]);

  return (
    <div className="space-y-6 pb-12">
      {/* Top Header & Control Strip */}
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-4 border-b border-border pb-5">
        <div>
          <div className="flex items-center gap-3">
            <h1 className="text-2xl font-bold tracking-tight text-foreground flex items-center gap-2.5">
              <span className="p-2 rounded-lg bg-emerald-500/10 text-emerald-500 border border-emerald-500/20">
                <Radio className="w-5 h-5 animate-pulse" />
              </span>
              WebSocket Real-Time Telemetry Dashboard
            </h1>
            <span className="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-emerald-500/10 text-emerald-500 border border-emerald-500/20">
              <span className="w-2 h-2 rounded-full bg-emerald-500 animate-ping" />
              LIVE TELEMETRY
            </span>
          </div>
          <p className="text-sm text-muted-foreground mt-1">
            Real-time socket gateway health, message throughput, active socket sessions, and collaborator presence maps.
          </p>
        </div>

        {/* Action Controls */}
        <div className="flex items-center flex-wrap gap-2.5">
          {/* Refresh Interval Selector */}
          <div className="flex items-center rounded-lg border border-border bg-card p-1 text-xs">
            <span className="px-2 text-muted-foreground font-medium flex items-center gap-1">
              {refreshInterval > 0 ? (
                <Play className="w-3 h-3 text-emerald-500 fill-emerald-500" />
              ) : (
                <Pause className="w-3 h-3 text-amber-500 fill-amber-500" />
              )}
              Stream:
            </span>
            {[
              { label: "1s", val: 1000 },
              { label: "2s", val: 2000 },
              { label: "5s", val: 5000 },
              { label: "Paused", val: 0 },
            ].map((opt) => (
              <button
                key={opt.val}
                onClick={() => setRefreshInterval(opt.val)}
                className={`px-2.5 py-1 rounded font-medium transition-colors ${
                  refreshInterval === opt.val
                    ? "bg-primary text-primary-foreground shadow-xs"
                    : "text-muted-foreground hover:text-foreground hover:bg-accent"
                }`}
              >
                {opt.label}
              </button>
            ))}
          </div>

          <button
            onClick={() => fetchTelemetry(false)}
            disabled={loading}
            className="flex items-center gap-1.5 px-3 py-1.5 text-xs font-medium rounded-lg border border-border bg-card hover:bg-accent text-foreground transition-colors disabled:opacity-50"
            title="Manual refresh"
          >
            <RefreshCw className={`w-3.5 h-3.5 ${loading ? "animate-spin text-primary" : ""}`} />
            Refresh
          </button>

          <button
            onClick={() => setIsSimulateOpen(true)}
            className="flex items-center gap-1.5 px-3 py-1.5 text-xs font-medium rounded-lg border border-indigo-500/30 bg-indigo-500/10 hover:bg-indigo-500/20 text-indigo-400 transition-colors"
          >
            <Zap className="w-3.5 h-3.5" />
            Simulate Traffic
          </button>

          <button
            onClick={() => setIsBroadcastOpen(true)}
            className="flex items-center gap-1.5 px-3.5 py-1.5 text-xs font-medium rounded-lg bg-primary hover:bg-primary/90 text-primary-foreground shadow-xs transition-colors"
          >
            <Send className="w-3.5 h-3.5" />
            Broadcast Alert
          </button>
        </div>
      </div>

      {/* KPI Top Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-6 gap-4">
        {/* Active Sockets */}
        <Card className="relative overflow-hidden border-border bg-card/60 backdrop-blur-sm shadow-xs">
          <div className="absolute top-0 right-0 w-24 h-24 bg-primary/5 rounded-full blur-xl pointer-events-none" />
          <CardHeader className="p-4 pb-2">
            <div className="flex items-center justify-between text-muted-foreground">
              <span className="text-xs font-semibold uppercase tracking-wider">Active Sockets</span>
              <Wifi className="w-4 h-4 text-primary" />
            </div>
            <div className="text-2xl font-bold text-foreground mt-1">
              {data ? data.activeWebSocketSessions : 0}
            </div>
          </CardHeader>
          <CardContent className="p-4 pt-0">
            <div className="flex items-center justify-between text-xs text-muted-foreground">
              <span>Peak: {data ? data.peakConcurrentSessions : 0}</span>
              <span className="text-emerald-500 font-medium">Online</span>
            </div>
          </CardContent>
        </Card>

        {/* Authenticated Users */}
        <Card className="relative overflow-hidden border-border bg-card/60 backdrop-blur-sm shadow-xs">
          <div className="absolute top-0 right-0 w-24 h-24 bg-sky-500/5 rounded-full blur-xl pointer-events-none" />
          <CardHeader className="p-4 pb-2">
            <div className="flex items-center justify-between text-muted-foreground">
              <span className="text-xs font-semibold uppercase tracking-wider">Connected Users</span>
              <Users className="w-4 h-4 text-sky-500" />
            </div>
            <div className="text-2xl font-bold text-foreground mt-1">
              {data ? data.connectedUsers : 0}
            </div>
          </CardHeader>
          <CardContent className="p-4 pt-0">
            <div className="flex items-center justify-between text-xs text-muted-foreground">
              <span>Unique IDs</span>
              <span className="text-sky-400 font-medium">Auth Active</span>
            </div>
          </CardContent>
        </Card>

        {/* Ingest Throughput */}
        <Card className="relative overflow-hidden border-border bg-card/60 backdrop-blur-sm shadow-xs">
          <div className="absolute top-0 right-0 w-24 h-24 bg-emerald-500/5 rounded-full blur-xl pointer-events-none" />
          <CardHeader className="p-4 pb-2">
            <div className="flex items-center justify-between text-muted-foreground">
              <span className="text-xs font-semibold uppercase tracking-wider">Inbound Rate</span>
              <ArrowDownCircle className="w-4 h-4 text-emerald-500" />
            </div>
            <div className="text-2xl font-bold text-foreground mt-1 flex items-baseline gap-1">
              {data ? Math.round(data.inboundRatePerSec) : 0}
              <span className="text-xs font-normal text-muted-foreground">msg/s</span>
            </div>
          </CardHeader>
          <CardContent className="p-4 pt-0">
            <div className="flex items-center justify-between text-xs text-muted-foreground">
              <span>Total: {data ? data.totalMessagesIn.toLocaleString() : 0}</span>
              <span className="text-emerald-500 font-medium">Inbound</span>
            </div>
          </CardContent>
        </Card>

        {/* Egress Throughput */}
        <Card className="relative overflow-hidden border-border bg-card/60 backdrop-blur-sm shadow-xs">
          <div className="absolute top-0 right-0 w-24 h-24 bg-violet-500/5 rounded-full blur-xl pointer-events-none" />
          <CardHeader className="p-4 pb-2">
            <div className="flex items-center justify-between text-muted-foreground">
              <span className="text-xs font-semibold uppercase tracking-wider">Outbound Rate</span>
              <ArrowUpCircle className="w-4 h-4 text-violet-500" />
            </div>
            <div className="text-2xl font-bold text-foreground mt-1 flex items-baseline gap-1">
              {data ? Math.round(data.outboundRatePerSec) : 0}
              <span className="text-xs font-normal text-muted-foreground">msg/s</span>
            </div>
          </CardHeader>
          <CardContent className="p-4 pt-0">
            <div className="flex items-center justify-between text-xs text-muted-foreground">
              <span>Total: {data ? data.totalMessagesOut.toLocaleString() : 0}</span>
              <span className="text-violet-400 font-medium">Egress</span>
            </div>
          </CardContent>
        </Card>

        {/* Active Pocket Rooms */}
        <Card className="relative overflow-hidden border-border bg-card/60 backdrop-blur-sm shadow-xs">
          <div className="absolute top-0 right-0 w-24 h-24 bg-amber-500/5 rounded-full blur-xl pointer-events-none" />
          <CardHeader className="p-4 pb-2">
            <div className="flex items-center justify-between text-muted-foreground">
              <span className="text-xs font-semibold uppercase tracking-wider">Presence Rooms</span>
              <FolderKanban className="w-4 h-4 text-amber-500" />
            </div>
            <div className="text-2xl font-bold text-foreground mt-1">
              {data ? data.activePocketRooms : 0}
            </div>
          </CardHeader>
          <CardContent className="p-4 pt-0">
            <div className="flex items-center justify-between text-xs text-muted-foreground">
              <span>{data ? data.totalActiveCollaborators : 0} collaborators</span>
              <span className="text-amber-500 font-medium">Collab</span>
            </div>
          </CardContent>
        </Card>

        {/* Server Status & Uptime */}
        <Card className="relative overflow-hidden border-border bg-card/60 backdrop-blur-sm shadow-xs">
          <div className="absolute top-0 right-0 w-24 h-24 bg-emerald-500/5 rounded-full blur-xl pointer-events-none" />
          <CardHeader className="p-4 pb-2">
            <div className="flex items-center justify-between text-muted-foreground">
              <span className="text-xs font-semibold uppercase tracking-wider">Gateway Health</span>
              <ShieldCheck className="w-4 h-4 text-emerald-500" />
            </div>
            <div className="text-lg font-bold text-emerald-500 mt-1 flex items-center gap-1.5">
              <span className="w-2 h-2 rounded-full bg-emerald-500" />
              {data?.serverStatus || "HEALTHY"}
            </div>
          </CardHeader>
          <CardContent className="p-4 pt-0">
            <div className="flex items-center justify-between text-xs text-muted-foreground">
              <span title="System uptime">Up: {data ? formatUptime(data.uptimeSeconds) : "0s"}</span>
              <span className="text-muted-foreground">Err: {data ? data.totalErrors : 0}</span>
            </div>
          </CardContent>
        </Card>
      </div>

      {/* Real-time Message Velocity Throughput Chart */}
      <Card className="border-border bg-card/70 backdrop-blur-sm shadow-xs">
        <CardHeader className="p-5 pb-2 border-b border-border flex flex-row items-center justify-between">
          <div>
            <CardTitle className="text-base font-semibold text-foreground flex items-center gap-2">
              <Activity className="w-4 h-4 text-primary" />
              Live Message Throughput Velocity (Messages / Second)
            </CardTitle>
            <CardDescription className="text-xs text-muted-foreground mt-0.5">
              Continuous rolling 30-second window of inbound messages vs egress broadcasts across socket clusters.
            </CardDescription>
          </div>
          <div className="flex items-center gap-4 text-xs">
            <div className="flex items-center gap-1.5">
              <span className="w-3 h-3 rounded-full bg-emerald-500/20 border border-emerald-500 flex items-center justify-center">
                <span className="w-1.5 h-1.5 rounded-full bg-emerald-500" />
              </span>
              <span className="text-muted-foreground font-medium">Inbound (Ingest)</span>
            </div>
            <div className="flex items-center gap-1.5">
              <span className="w-3 h-3 rounded-full bg-violet-500/20 border border-violet-500 flex items-center justify-center">
                <span className="w-1.5 h-1.5 rounded-full bg-violet-500" />
              </span>
              <span className="text-muted-foreground font-medium">Outbound (Egress)</span>
            </div>
          </div>
        </CardHeader>
        <CardContent className="p-5 pt-4">
          <div className="h-64 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart
                data={data?.throughputHistory || []}
                margin={{ top: 10, right: 10, left: -20, bottom: 0 }}
              >
                <defs>
                  <linearGradient id="colorInbound" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#10b981" stopOpacity={0.4} />
                    <stop offset="95%" stopColor="#10b981" stopOpacity={0.0} />
                  </linearGradient>
                  <linearGradient id="colorOutbound" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#8b5cf6" stopOpacity={0.4} />
                    <stop offset="95%" stopColor="#8b5cf6" stopOpacity={0.0} />
                  </linearGradient>
                </defs>
                <CartesianGrid strokeDasharray="3 3" stroke="currentColor" opacity={0.1} />
                <XAxis
                  dataKey="timeLabel"
                  stroke="currentColor"
                  opacity={0.5}
                  fontSize={11}
                  tickLine={false}
                />
                <YAxis
                  stroke="currentColor"
                  opacity={0.5}
                  fontSize={11}
                  tickLine={false}
                  allowDecimals={false}
                />
                <Tooltip
                  content={({ active, payload, label }) => {
                    if (active && payload && payload.length) {
                      return (
                        <div className="rounded-lg border border-border bg-popover/95 p-3 shadow-lg backdrop-blur-md text-xs">
                          <div className="font-semibold text-foreground mb-1.5">{label}</div>
                          <div className="flex items-center gap-2 text-emerald-500 font-mono">
                            <span className="w-2 h-2 rounded-full bg-emerald-500" />
                            <span>Inbound: {payload[0]?.value} msg/s</span>
                          </div>
                          <div className="flex items-center gap-2 text-violet-400 font-mono mt-1">
                            <span className="w-2 h-2 rounded-full bg-violet-400" />
                            <span>Outbound: {payload[1]?.value} msg/s</span>
                          </div>
                          <div className="text-muted-foreground mt-1 pt-1 border-t border-border">
                            Active Sockets: {payload[0]?.payload?.activeSessions}
                          </div>
                        </div>
                      );
                    }
                    return null;
                  }}
                />
                <Area
                  type="monotone"
                  dataKey="inboundPerSec"
                  stroke="#10b981"
                  strokeWidth={2}
                  fillOpacity={1}
                  fill="url(#colorInbound)"
                  name="Inbound"
                />
                <Area
                  type="monotone"
                  dataKey="outboundPerSec"
                  stroke="#8b5cf6"
                  strokeWidth={2}
                  fillOpacity={1}
                  fill="url(#colorOutbound)"
                  name="Outbound"
                />
              </AreaChart>
            </ResponsiveContainer>
          </div>
        </CardContent>
      </Card>

      {/* Main Tabs Navigation */}
      <div className="flex items-center justify-between border-b border-border">
        <div className="flex items-center gap-2">
          <button
            onClick={() => setActiveTab("sessions")}
            className={`flex items-center gap-2 px-4 py-2.5 text-sm font-medium border-b-2 transition-colors ${
              activeTab === "sessions"
                ? "border-primary text-primary"
                : "border-transparent text-muted-foreground hover:text-foreground"
            }`}
          >
            <Wifi className="w-4 h-4" />
            Active Connected Sockets
            <span className="ml-1 px-2 py-0.5 rounded-full text-xs bg-primary/10 text-primary font-mono">
              {data?.activeWebSocketSessions || 0}
            </span>
          </button>

          <button
            onClick={() => setActiveTab("presence")}
            className={`flex items-center gap-2 px-4 py-2.5 text-sm font-medium border-b-2 transition-colors ${
              activeTab === "presence"
                ? "border-primary text-primary"
                : "border-transparent text-muted-foreground hover:text-foreground"
            }`}
          >
            <FolderKanban className="w-4 h-4" />
            Presence Maps & Pocket Rooms
            <span className="ml-1 px-2 py-0.5 rounded-full text-xs bg-amber-500/10 text-amber-500 font-mono">
              {data?.activePocketRooms || 0}
            </span>
          </button>

          <button
            onClick={() => setActiveTab("events")}
            className={`flex items-center gap-2 px-4 py-2.5 text-sm font-medium border-b-2 transition-colors ${
              activeTab === "events"
                ? "border-primary text-primary"
                : "border-transparent text-muted-foreground hover:text-foreground"
            }`}
          >
            <Terminal className="w-4 h-4" />
            Live Event Stream
            <span className="ml-1 px-2 py-0.5 rounded-full text-xs bg-muted text-muted-foreground font-mono">
              {data?.recentEvents?.length || 0}
            </span>
          </button>
        </div>
      </div>

      {/* TAB 1: Active Socket Sessions */}
      {activeTab === "sessions" && (
        <div className="space-y-4">
          <div className="flex flex-col sm:flex-row items-center justify-between gap-3">
            <div className="relative w-full sm:w-80">
              <Search className="w-4 h-4 absolute left-3 top-1/2 -translate-y-1/2 text-muted-foreground" />
              <input
                type="text"
                placeholder="Search by session ID, user ID, or IP..."
                value={sessionSearch}
                onChange={(e) => setSessionSearch(e.target.value)}
                className="w-full pl-9 pr-4 py-2 text-xs rounded-lg border border-border bg-card text-foreground placeholder:text-muted-foreground focus:outline-hidden focus:ring-1 focus:ring-primary"
              />
            </div>
            <div className="text-xs text-muted-foreground self-start sm:self-auto">
              Showing {filteredSessions.length} of {data?.activeSessions?.length || 0} active sessions
            </div>
          </div>

          <Card className="border-border overflow-hidden">
            <div className="overflow-x-auto">
              <table className="w-full text-left text-xs">
                <thead className="bg-muted/50 border-b border-border text-muted-foreground uppercase tracking-wider font-semibold">
                  <tr>
                    <th className="px-4 py-3">Session ID</th>
                    <th className="px-4 py-3">User Identity</th>
                    <th className="px-4 py-3">Remote Address</th>
                    <th className="px-4 py-3">Duration</th>
                    <th className="px-4 py-3">Throughput (In / Out)</th>
                    <th className="px-4 py-3">Subscribed Rooms</th>
                    <th className="px-4 py-3 text-right">Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-border font-sans">
                  {filteredSessions.length === 0 ? (
                    <tr>
                      <td colSpan={7} className="px-4 py-12 text-center text-muted-foreground">
                        <Wifi className="w-8 h-8 mx-auto mb-2 opacity-30" />
                        <p className="font-medium">No active WebSocket sessions found</p>
                        <p className="text-xs mt-1">
                          Use the "Simulate Traffic" button above to generate mock connected clients for testing.
                        </p>
                      </td>
                    </tr>
                  ) : (
                    filteredSessions.map((session) => (
                      <tr key={session.sessionId} className="hover:bg-muted/30 transition-colors">
                        <td className="px-4 py-3 font-mono font-medium text-foreground">
                          <div className="flex items-center gap-1.5">
                            <span className="w-2 h-2 rounded-full bg-emerald-500 animate-pulse" />
                            <span title={session.sessionId}>
                              {session.sessionId.length > 12
                                ? session.sessionId.substring(0, 10) + "…"
                                : session.sessionId}
                            </span>
                            <button
                              onClick={() => handleCopy(session.sessionId)}
                              className="text-muted-foreground hover:text-foreground p-0.5 rounded transition-colors"
                              title="Copy Session ID"
                            >
                              {copiedId === session.sessionId ? (
                                <Check className="w-3.5 h-3.5 text-emerald-500" />
                              ) : (
                                <Copy className="w-3.5 h-3.5" />
                              )}
                            </button>
                          </div>
                        </td>

                        <td className="px-4 py-3">
                          {session.userId ? (
                            <div className="flex items-center gap-2">
                              <div className="w-6 h-6 rounded-full bg-primary/20 text-primary flex items-center justify-center font-bold text-[10px]">
                                {session.userName ? session.userName.charAt(0).toUpperCase() : "U"}
                              </div>
                              <div>
                                <div className="font-semibold text-foreground">
                                  {session.userName || `User #${session.userId}`}
                                </div>
                                <div className="text-[10px] text-muted-foreground font-mono">
                                  ID: {session.userId}
                                </div>
                              </div>
                            </div>
                          ) : (
                            <span className="inline-flex items-center px-2 py-0.5 rounded text-[11px] font-medium bg-muted text-muted-foreground">
                              Anonymous Client
                            </span>
                          )}
                        </td>

                        <td className="px-4 py-3 font-mono text-muted-foreground">
                          {session.remoteAddress || "127.0.0.1"}
                        </td>

                        <td className="px-4 py-3 text-muted-foreground">
                          <span className="flex items-center gap-1 font-mono">
                            <Clock className="w-3 h-3 text-muted-foreground" />
                            {formatDuration(session.durationSeconds)}
                          </span>
                        </td>

                        <td className="px-4 py-3">
                          <div className="flex items-center gap-2 font-mono">
                            <span className="px-1.5 py-0.5 rounded bg-emerald-500/10 text-emerald-500 border border-emerald-500/20" title="Inbound messages">
                              ↓ {session.messagesIn || 0}
                            </span>
                            <span className="px-1.5 py-0.5 rounded bg-violet-500/10 text-violet-400 border border-violet-500/20" title="Outbound messages">
                              ↑ {session.messagesOut || 0}
                            </span>
                          </div>
                        </td>

                        <td className="px-4 py-3">
                          {session.subscribedPockets && session.subscribedPockets.length > 0 ? (
                            <div className="flex flex-wrap gap-1">
                              {session.subscribedPockets.map((pocketId) => (
                                <span
                                  key={pocketId}
                                  className="px-2 py-0.5 rounded text-[10px] font-mono font-medium bg-amber-500/10 text-amber-500 border border-amber-500/20"
                                >
                                  Pocket #{pocketId}
                                </span>
                              ))}
                            </div>
                          ) : (
                            <span className="text-muted-foreground italic text-[11px]">None</span>
                          )}
                        </td>

                        <td className="px-4 py-3 text-right">
                          <div className="flex items-center justify-end gap-1.5">
                            <button
                              onClick={() => {
                                setBroadcastTargetUser(String(session.userId || ""));
                                setIsBroadcastOpen(true);
                              }}
                              className="px-2.5 py-1 text-[11px] font-medium rounded border border-border bg-card hover:bg-accent text-foreground transition-colors"
                              title="Send Toast Message to this user"
                            >
                              Message
                            </button>
                            <button
                              onClick={() => {
                                setSessionToDisconnect(session);
                                setIsDisconnectOpen(true);
                              }}
                              className="px-2.5 py-1 text-[11px] font-medium rounded border border-rose-500/30 bg-rose-500/10 hover:bg-rose-500/20 text-rose-400 transition-colors"
                              title="Force disconnect socket session"
                            >
                              Disconnect
                            </button>
                          </div>
                        </td>
                      </tr>
                    ))
                  )}
                </tbody>
              </table>
            </div>
          </Card>
        </div>
      )}

      {/* TAB 2: Presence Maps & Pocket Collaboration Rooms */}
      {activeTab === "presence" && (
        <div className="space-y-4">
          <div className="flex items-center justify-between">
            <p className="text-xs text-muted-foreground">
              Live collaborator presence in shared budget pockets with typing activity and heartbeat indicators.
            </p>
            <span className="text-xs font-medium text-foreground">
              {data?.presenceRooms?.length || 0} Active Room{data?.presenceRooms?.length === 1 ? "" : "s"}
            </span>
          </div>

          {(!data?.presenceRooms || data.presenceRooms.length === 0) ? (
            <Card className="border-border p-12 text-center text-muted-foreground">
              <FolderKanban className="w-10 h-10 mx-auto mb-3 opacity-30 text-amber-500" />
              <p className="font-semibold text-foreground text-sm">No Active Pocket Presence Rooms</p>
              <p className="text-xs mt-1 text-muted-foreground max-w-md mx-auto">
                Users subscribe to pocket rooms in real-time when opening a pocket in the mobile app. Click "Simulate Traffic" to generate active pocket collaborators.
              </p>
              <button
                onClick={() => setIsSimulateOpen(true)}
                className="mt-4 px-3 py-1.5 text-xs font-medium rounded-lg bg-primary text-primary-foreground hover:bg-primary/90 transition-colors inline-flex items-center gap-1.5"
              >
                <Zap className="w-3.5 h-3.5" />
                Spawn Mock Collaborators
              </button>
            </Card>
          ) : (
            <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
              {data.presenceRooms.map((room) => (
                <Card key={room.pocketId} className="border-border bg-card/70 backdrop-blur-sm shadow-xs overflow-hidden flex flex-col justify-between">
                  <CardHeader className="p-4 pb-3 border-b border-border bg-muted/20">
                    <div className="flex items-center justify-between">
                      <div className="flex items-center gap-2">
                        <span className="p-1.5 rounded-md bg-amber-500/10 text-amber-500 border border-amber-500/20">
                          <FolderKanban className="w-4 h-4" />
                        </span>
                        <div>
                          <CardTitle className="text-sm font-bold text-foreground">
                            {room.roomName || `Pocket #${room.pocketId}`}
                          </CardTitle>
                          <span className="text-[10px] font-mono text-muted-foreground">
                            Pocket ID: {room.pocketId}
                          </span>
                        </div>
                      </div>
                      <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-emerald-500/10 text-emerald-500 border border-emerald-500/20">
                        <span className="w-1.5 h-1.5 rounded-full bg-emerald-500 animate-ping" />
                        {room.activeUserCount} Online
                      </span>
                    </div>
                  </CardHeader>

                  <CardContent className="p-4 space-y-2.5 flex-1">
                    <div className="text-[11px] font-semibold text-muted-foreground uppercase tracking-wider mb-1">
                      Active Collaborators
                    </div>
                    {room.collaborators.map((collab) => (
                      <div
                        key={collab.userId}
                        className="flex items-center justify-between p-2 rounded-lg border border-border bg-muted/30 text-xs"
                      >
                        <div className="flex items-center gap-2.5">
                          <div className="relative">
                            <div className="w-7 h-7 rounded-full bg-primary/20 text-primary flex items-center justify-center font-bold text-xs">
                              {collab.userName ? collab.userName.charAt(0).toUpperCase() : "U"}
                            </div>
                            <span
                              className={`absolute -bottom-0.5 -right-0.5 w-2.5 h-2.5 rounded-full border-2 border-background ${
                                collab.status === "TYPING"
                                  ? "bg-amber-500 animate-bounce"
                                  : collab.status === "ONLINE"
                                  ? "bg-emerald-500"
                                  : "bg-muted-foreground"
                              }`}
                            />
                          </div>
                          <div>
                            <div className="font-semibold text-foreground flex items-center gap-1.5">
                              {collab.userName}
                              {collab.status === "TYPING" && (
                                <span className="inline-flex items-center text-[10px] text-amber-500 font-mono italic animate-pulse">
                                  typing…
                                </span>
                              )}
                            </div>
                            <div className="text-[10px] text-muted-foreground">
                              {collab.action || "Viewing pocket"}
                            </div>
                          </div>
                        </div>

                        <div className="text-right font-mono text-[10px] text-muted-foreground">
                          {formatDuration(Math.floor((Date.now() - collab.lastActiveTime) / 1000))} ago
                        </div>
                      </div>
                    ))}
                  </CardContent>

                  <div className="p-3 border-t border-border bg-muted/10 flex items-center justify-end gap-2">
                    <button
                      onClick={() => {
                        setBroadcastTargetPocket(String(room.pocketId));
                        setIsBroadcastOpen(true);
                      }}
                      className="px-2.5 py-1 text-xs font-medium rounded border border-border bg-card hover:bg-accent text-foreground transition-colors flex items-center gap-1"
                    >
                      <Send className="w-3 h-3" />
                      Broadcast to Room
                    </button>
                  </div>
                </Card>
              ))}
            </div>
          )}
        </div>
      )}

      {/* TAB 3: Live Event Stream Terminal */}
      {activeTab === "events" && (
        <Card className="border-border bg-card/80 backdrop-blur-sm shadow-xs overflow-hidden">
          <CardHeader className="p-4 pb-3 border-b border-border bg-muted/30 flex flex-col sm:flex-row items-start sm:items-center justify-between gap-3">
            <div>
              <CardTitle className="text-sm font-semibold text-foreground flex items-center gap-2">
                <Terminal className="w-4 h-4 text-primary" />
                Live WebSocket Event Log Stream
              </CardTitle>
              <CardDescription className="text-xs text-muted-foreground mt-0.5">
                Real-time chronological trace of connections, messages, room events, and errors.
              </CardDescription>
            </div>

            <div className="flex items-center flex-wrap gap-2 w-full sm:w-auto">
              {/* Level Filter */}
              <select
                value={eventLevelFilter}
                onChange={(e) => setEventLevelFilter(e.target.value)}
                className="px-2.5 py-1 text-xs rounded border border-border bg-card text-foreground focus:outline-hidden"
              >
                <option value="ALL">All Levels</option>
                <option value="INFO">INFO</option>
                <option value="SUCCESS">SUCCESS</option>
                <option value="WARN">WARN</option>
                <option value="ERROR">ERROR</option>
              </select>

              {/* Search Log */}
              <div className="relative">
                <Search className="w-3.5 h-3.5 absolute left-2.5 top-1/2 -translate-y-1/2 text-muted-foreground" />
                <input
                  type="text"
                  placeholder="Filter logs..."
                  value={eventSearch}
                  onChange={(e) => setEventSearch(e.target.value)}
                  className="pl-8 pr-3 py-1 text-xs rounded border border-border bg-card text-foreground placeholder:text-muted-foreground focus:outline-hidden"
                />
              </div>

              {/* Auto Scroll Toggle */}
              <button
                onClick={() => setAutoScrollLogs(!autoScrollLogs)}
                className={`px-2.5 py-1 text-xs font-medium rounded border transition-colors ${
                  autoScrollLogs
                    ? "border-primary/40 bg-primary/10 text-primary"
                    : "border-border bg-card text-muted-foreground"
                }`}
                title="Lock to latest event"
              >
                Auto-scroll {autoScrollLogs ? "ON" : "OFF"}
              </button>
            </div>
          </CardHeader>

          <CardContent className="p-0">
            <div
              ref={logContainerRef}
              className="font-mono text-xs max-h-[500px] overflow-y-auto divide-y divide-border/50 bg-black/40 text-slate-200"
            >
              {filteredEvents.length === 0 ? (
                <div className="p-12 text-center text-muted-foreground font-sans">
                  <Terminal className="w-8 h-8 mx-auto mb-2 opacity-30" />
                  <p>No telemetry events matching the current criteria</p>
                </div>
              ) : (
                filteredEvents.map((ev) => {
                  let badgeColor = "bg-sky-500/10 text-sky-400 border-sky-500/20";
                  if (ev.level === "SUCCESS") badgeColor = "bg-emerald-500/10 text-emerald-400 border-emerald-500/20";
                  if (ev.level === "WARN") badgeColor = "bg-amber-500/10 text-amber-400 border-amber-500/20";
                  if (ev.level === "ERROR") badgeColor = "bg-rose-500/10 text-rose-400 border-rose-500/20";

                  return (
                    <div
                      key={ev.id}
                      className="p-3 hover:bg-white/5 transition-colors flex items-start gap-3 text-[11px]"
                    >
                      <span className="text-slate-500 shrink-0 select-none">[{ev.timeFormatted}]</span>
                      <span
                        className={`px-1.5 py-0.5 rounded text-[10px] font-semibold border shrink-0 ${badgeColor}`}
                      >
                        {ev.type}
                      </span>
                      {ev.sessionId && (
                        <span className="text-slate-400 shrink-0 font-mono" title={ev.sessionId}>
                          sess:{ev.sessionId.substring(0, 6)}…
                        </span>
                      )}
                      {ev.userId && (
                        <span className="text-sky-300 shrink-0 font-mono">
                          usr:#{ev.userId}
                        </span>
                      )}
                      {ev.pocketId && (
                        <span className="text-amber-300 shrink-0 font-mono">
                          pkt:#{ev.pocketId}
                        </span>
                      )}
                      <span className="text-slate-200 flex-1 break-all">{ev.details}</span>
                    </div>
                  );
                })
              )}
            </div>
          </CardContent>
        </Card>
      )}

      {/* Broadcast Modal */}
      <Modal
        isOpen={isBroadcastOpen}
        onClose={() => setIsBroadcastOpen(false)}
        title="Broadcast Real-Time WebSocket Announcement"
      >
        <div className="space-y-4">
          <p className="text-xs text-muted-foreground">
            Instantly push toasts or system alert banners to active clients over WebSocket gateway.
          </p>

          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-xs font-semibold text-foreground mb-1">Alert Type</label>
              <select
                value={broadcastType}
                onChange={(e) => setBroadcastType(e.target.value)}
                className="w-full p-2 text-xs rounded border border-border bg-card text-foreground focus:outline-hidden"
              >
                <option value="TOAST">TOAST (Transient Notification)</option>
                <option value="NOTIFICATION">NOTIFICATION (Actionable Item)</option>
                <option value="SYSTEM_ALERT">SYSTEM_ALERT (Gateway Warning)</option>
                <option value="BANNER">BANNER (Global Top Banner)</option>
              </select>
            </div>

            <div>
              <label className="block text-xs font-semibold text-foreground mb-1">Priority</label>
              <select
                value={broadcastPriority}
                onChange={(e) => setBroadcastPriority(e.target.value)}
                className="w-full p-2 text-xs rounded border border-border bg-card text-foreground focus:outline-hidden"
              >
                <option value="NORMAL">NORMAL</option>
                <option value="WARNING">WARNING</option>
                <option value="URGENT">URGENT</option>
              </select>
            </div>
          </div>

          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-xs font-semibold text-foreground mb-1">
                Target Pocket ID (Optional)
              </label>
              <input
                type="number"
                placeholder="Leave blank for all pockets"
                value={broadcastTargetPocket}
                onChange={(e) => setBroadcastTargetPocket(e.target.value)}
                className="w-full p-2 text-xs rounded border border-border bg-card text-foreground focus:outline-hidden"
              />
            </div>

            <div>
              <label className="block text-xs font-semibold text-foreground mb-1">
                Target User ID (Optional)
              </label>
              <input
                type="number"
                placeholder="Leave blank for all users"
                value={broadcastTargetUser}
                onChange={(e) => setBroadcastTargetUser(e.target.value)}
                className="w-full p-2 text-xs rounded border border-border bg-card text-foreground focus:outline-hidden"
              />
            </div>
          </div>

          <div>
            <label className="block text-xs font-semibold text-foreground mb-1">Title</label>
            <input
              type="text"
              value={broadcastTitle}
              onChange={(e) => setBroadcastTitle(e.target.value)}
              placeholder="e.g. System Maintenance at 02:00 WIB"
              className="w-full p-2 text-xs rounded border border-border bg-card text-foreground focus:outline-hidden"
            />
          </div>

          <div>
            <label className="block text-xs font-semibold text-foreground mb-1">Message Content</label>
            <textarea
              rows={3}
              value={broadcastMessage}
              onChange={(e) => setBroadcastMessage(e.target.value)}
              placeholder="Detailed message payload delivered to mobile clients..."
              className="w-full p-2 text-xs rounded border border-border bg-card text-foreground focus:outline-hidden resize-none"
            />
          </div>

          {/* Toast Preview */}
          <div className="p-3 rounded-lg border border-border bg-muted/40 space-y-1">
            <span className="text-[10px] font-semibold text-muted-foreground uppercase tracking-wider">
              Preview Toast (Mobile View)
            </span>
            <div className="flex items-start gap-2.5 p-2 rounded bg-card border border-border text-xs">
              <span className="p-1.5 rounded-full bg-primary/10 text-primary shrink-0 mt-0.5">
                <Radio className="w-3.5 h-3.5" />
              </span>
              <div>
                <div className="font-semibold text-foreground">{broadcastTitle || "Title"}</div>
                <div className="text-muted-foreground text-[11px] mt-0.5">{broadcastMessage || "Message"}</div>
              </div>
            </div>
          </div>

          <div className="flex items-center justify-end gap-2 pt-2">
            <button
              onClick={() => setIsBroadcastOpen(false)}
              className="px-3 py-1.5 text-xs font-medium rounded border border-border bg-card hover:bg-accent text-foreground transition-colors"
            >
              Cancel
            </button>
            <button
              onClick={handleSendBroadcast}
              disabled={isSubmittingBroadcast || !broadcastTitle || !broadcastMessage}
              className="px-4 py-1.5 text-xs font-medium rounded bg-primary hover:bg-primary/90 text-primary-foreground transition-colors disabled:opacity-50 flex items-center gap-1.5"
            >
              <Send className="w-3.5 h-3.5" />
              {isSubmittingBroadcast ? "Sending…" : "Send Broadcast"}
            </button>
          </div>
        </div>
      </Modal>

      {/* Simulate Traffic Modal */}
      <Modal
        isOpen={isSimulateOpen}
        onClose={() => setIsSimulateOpen(false)}
        title="Simulate Burst WebSocket Traffic"
      >
        <div className="space-y-4">
          <p className="text-xs text-muted-foreground">
            Inject synthetic message load and mock active collaborators to test real-time throughput graphs, charts, and presence maps.
          </p>

          <div className="space-y-3">
            <div>
              <label className="block text-xs font-semibold text-foreground mb-1">
                Burst Message Volume (1 - 500)
              </label>
              <input
                type="number"
                min={1}
                max={500}
                value={simMessageCount}
                onChange={(e) => setSimMessageCount(Number(e.target.value))}
                className="w-full p-2 text-xs rounded border border-border bg-card text-foreground focus:outline-hidden"
              />
            </div>

            <div>
              <label className="block text-xs font-semibold text-foreground mb-1">
                Mock Collaborators (0 - 10)
              </label>
              <input
                type="number"
                min={0}
                max={10}
                value={simMockClients}
                onChange={(e) => setSimMockClients(Number(e.target.value))}
                className="w-full p-2 text-xs rounded border border-border bg-card text-foreground focus:outline-hidden"
              />
            </div>

            <div>
              <label className="block text-xs font-semibold text-foreground mb-1">
                Target Pocket Room ID
              </label>
              <input
                type="number"
                value={simPocketId}
                onChange={(e) => setSimPocketId(e.target.value)}
                className="w-full p-2 text-xs rounded border border-border bg-card text-foreground focus:outline-hidden"
              />
            </div>
          </div>

          <div className="flex items-center justify-end gap-2 pt-2">
            <button
              onClick={() => setIsSimulateOpen(false)}
              className="px-3 py-1.5 text-xs font-medium rounded border border-border bg-card hover:bg-accent text-foreground transition-colors"
            >
              Cancel
            </button>
            <button
              onClick={handleSimulateTraffic}
              disabled={isSubmittingSim}
              className="px-4 py-1.5 text-xs font-medium rounded bg-indigo-600 hover:bg-indigo-700 text-white transition-colors disabled:opacity-50 flex items-center gap-1.5"
            >
              <Zap className="w-3.5 h-3.5" />
              {isSubmittingSim ? "Simulating…" : "Inject Traffic"}
            </button>
          </div>
        </div>
      </Modal>

      {/* Disconnect Confirmation Modal */}
      <Modal
        isOpen={isDisconnectOpen}
        onClose={() => setIsDisconnectOpen(false)}
        title="Force Disconnect Socket Session"
      >
        <div className="space-y-4">
          <div className="flex items-start gap-3 p-3 rounded-lg border border-rose-500/20 bg-rose-500/10 text-rose-300 text-xs">
            <AlertTriangle className="w-5 h-5 text-rose-400 shrink-0 mt-0.5" />
            <div>
              <div className="font-semibold text-rose-200">Terminate Active WebSocket Connection?</div>
              <div className="mt-0.5 text-rose-300/80">
                This will forcibly close the TCP socket connection and trigger disconnect cleanup on both server and client.
              </div>
            </div>
          </div>

          {sessionToDisconnect && (
            <div className="p-3 rounded-lg border border-border bg-muted/30 text-xs space-y-1 font-mono">
              <div>Session ID: <span className="text-foreground">{sessionToDisconnect.sessionId}</span></div>
              <div>User: <span className="text-foreground">{sessionToDisconnect.userName || sessionToDisconnect.userId || "Anonymous"}</span></div>
              <div>Remote IP: <span className="text-foreground">{sessionToDisconnect.remoteAddress}</span></div>
            </div>
          )}

          <div>
            <label className="block text-xs font-semibold text-foreground mb-1">Disconnection Reason</label>
            <input
              type="text"
              value={disconnectReason}
              onChange={(e) => setDisconnectReason(e.target.value)}
              placeholder="e.g. Administrative reset, rate violation"
              className="w-full p-2 text-xs rounded border border-border bg-card text-foreground focus:outline-hidden"
            />
          </div>

          <div className="flex items-center justify-end gap-2 pt-2">
            <button
              onClick={() => setIsDisconnectOpen(false)}
              className="px-3 py-1.5 text-xs font-medium rounded border border-border bg-card hover:bg-accent text-foreground transition-colors"
            >
              Cancel
            </button>
            <button
              onClick={handleConfirmDisconnect}
              className="px-4 py-1.5 text-xs font-medium rounded bg-rose-600 hover:bg-rose-700 text-white transition-colors flex items-center gap-1.5"
            >
              <UserX className="w-3.5 h-3.5" />
              Force Disconnect
            </button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
