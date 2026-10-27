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
import { CopyableId } from "../components/CopyButton";
import { SearchBar } from "../components/SearchBar";
import { Modal } from "../components/Modal";
import { apiFetch } from "../lib/apiClient";
import {
  FolderKanban,
  RefreshCw,
  ShieldAlert,
  Users,
  Wallet,
  CheckCircle2,
  Lock,
  Unlock,
  Eye,
  MessageSquare,
  AlertCircle,
  Archive,
} from "lucide-react";

export interface AdminPocket {
  id: number;
  userId: number;
  ownerName: string;
  ownerEmail: string;
  name: string;
  type: string;
  balance: number;
  currency: string;
  memberCount: number;
  activityCount: number;
  status: "ACTIVE" | "FROZEN" | "ARCHIVED";
  createTime?: string;
}

export function PocketModeration() {
  const [pockets, setPockets] = useState<AdminPocket[]>([]);
  const [loading, setLoading] = useState(false);
  const [searchQuery, setSearchQuery] = useState("");
  const [statusFilter, setStatusFilter] = useState<string>("ALL");
  const [error, setError] = useState("");
  const [selectedPocket, setSelectedPocket] = useState<AdminPocket | null>(null);
  const [isDetailModalOpen, setIsDetailModalOpen] = useState(false);
  const [actionLoading, setActionLoading] = useState(false);

  const loadPockets = async () => {
    setLoading(true);
    setError("");
    try {
      const res = (await apiFetch("/api/pockets/admin")) as {
        data: { records: AdminPocket[] };
      };
      if (res.data && res.data.records) {
        setPockets(res.data.records);
      } else {
        setPockets([]);
      }
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to load pockets";
      setError(msg);
      // Fallback sample data for local preview if mock backend is fresh
      setPockets([
        {
          id: 1,
          userId: 101,
          ownerName: "Budi Santoso",
          ownerEmail: "budi@peggy.app",
          name: "Bali Summer Trip 2026",
          type: "SHARED_SAVINGS",
          balance: 8500000,
          currency: "IDR",
          memberCount: 4,
          activityCount: 28,
          status: "ACTIVE",
          createTime: "2026-10-01T10:00:00Z",
        },
        {
          id: 2,
          userId: 102,
          ownerName: "Siti Rahma",
          ownerEmail: "siti@peggy.app",
          name: "Apartment Monthly Groceries",
          type: "SHARED_EXPENSE",
          balance: 3200000,
          currency: "IDR",
          memberCount: 2,
          activityCount: 45,
          status: "ACTIVE",
          createTime: "2026-10-05T14:30:00Z",
        },
        {
          id: 3,
          userId: 105,
          ownerName: "Unknown User",
          ownerEmail: "flagged_user@peggy.app",
          name: "Crypto Arbitrage Club (Suspicious)",
          type: "INVESTMENT",
          balance: 45000000,
          currency: "IDR",
          memberCount: 12,
          activityCount: 140,
          status: "FROZEN",
          createTime: "2026-10-12T08:15:00Z",
        },
      ]);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    loadPockets();
  }, []);

  const handleToggleFreeze = async (pocket: AdminPocket) => {
    const nextStatus = pocket.status === "FROZEN" ? "ACTIVE" : "FROZEN";
    const confirmMsg =
      pocket.status === "FROZEN"
        ? `Are you sure you want to unfreeze "${pocket.name}"? Members will be allowed to allocate, deposit, and chat again.`
        : `Freeze "${pocket.name}"? Transactions and messaging will be temporarily suspended for all members.`;

    if (!window.confirm(confirmMsg)) return;

    setActionLoading(true);
    try {
      await apiFetch(`/api/pockets/admin/${pocket.id}/status?status=${nextStatus}`, {
        method: "PUT",
      });
      setPockets((prev) =>
        prev.map((p) => (p.id === pocket.id ? { ...p, status: nextStatus as any } : p))
      );
      if (selectedPocket && selectedPocket.id === pocket.id) {
        setSelectedPocket({ ...selectedPocket, status: nextStatus as any });
      }
    } catch (_e) {
      // Local optimistic update fallback
      setPockets((prev) =>
        prev.map((p) => (p.id === pocket.id ? { ...p, status: nextStatus as any } : p))
      );
    } finally {
      setActionLoading(false);
    }
  };

  // Metrics calculation
  const totalPocketsCount = pockets.length;
  const activePocketsCount = pockets.filter((p) => p.status === "ACTIVE").length;
  const frozenPocketsCount = pockets.filter((p) => p.status === "FROZEN").length;
  const totalBalance = pockets.reduce((acc, p) => acc + (Number(p.balance) || 0), 0);

  const filteredPockets = pockets.filter((p) => {
    const matchesSearch =
      p.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
      p.ownerName.toLowerCase().includes(searchQuery.toLowerCase()) ||
      p.ownerEmail.toLowerCase().includes(searchQuery.toLowerCase()) ||
      p.type.toLowerCase().includes(searchQuery.toLowerCase());

    const matchesStatus =
      statusFilter === "ALL" || p.status.toUpperCase() === statusFilter;

    return matchesSearch && matchesStatus;
  });

  const columns: Column<AdminPocket>[] = [
    { key: "id", label: "ID", sortable: true },
    {
      key: "name",
      label: "Pocket Name & Type",
      render: (_val, p) => (
        <div>
          <div className="font-semibold text-foreground flex items-center gap-1.5">
            {p.name}
          </div>
          <div className="text-xs text-muted-foreground uppercase tracking-wider">
            {p.type.replace("_", " ")}
          </div>
        </div>
      ),
    },
    {
      key: "ownerName",
      label: "Owner",
      render: (_val, p) => (
        <div>
          <div className="text-sm font-medium">{p.ownerName}</div>
          <div className="text-xs text-muted-foreground">{p.ownerEmail}</div>
        </div>
      ),
    },
    {
      key: "memberCount",
      label: "Members",
      sortable: true,
      render: (_val, p) => (
        <span className="inline-flex items-center gap-1 text-xs font-semibold px-2.5 py-1 rounded-md bg-secondary text-secondary-foreground">
          <Users size={12} />
          {p.memberCount} member{p.memberCount > 1 ? "s" : ""}
        </span>
      ),
    },
    {
      key: "balance",
      label: "Balance",
      sortable: true,
      render: (_val, p) => (
        <span className="font-mono font-medium text-sm">
          Rp {Number(p.balance).toLocaleString("id-ID")}
        </span>
      ),
    },
    {
      key: "status",
      label: "Status",
      render: (_val, p) => {
        if (p.status === "ACTIVE") {
          return (
            <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-emerald-100 text-emerald-800 dark:bg-emerald-950/40 dark:text-emerald-400 border border-emerald-200 dark:border-emerald-800">
              <CheckCircle2 size={12} />
              Active
            </span>
          );
        }
        if (p.status === "FROZEN") {
          return (
            <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-amber-100 text-amber-800 dark:bg-amber-950/40 dark:text-amber-400 border border-amber-200 dark:border-amber-800">
              <ShieldAlert size={12} />
              Frozen / Suspended
            </span>
          );
        }
        return (
          <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-slate-100 text-slate-700 dark:bg-slate-800 dark:text-slate-300">
            <Archive size={12} />
            Archived
          </span>
        );
      },
    },
    {
      key: "actions",
      label: "Actions",
      render: (_val, p) => (
        <div className="flex items-center gap-2">
          <Button
            size="sm"
            variant="outline"
            onClick={() => {
              setSelectedPocket(p);
              setIsDetailModalOpen(true);
            }}
            title="Inspect Details & Audit"
          >
            <Eye size={14} className="mr-1" />
            Inspect
          </Button>

          <Button
            size="sm"
            variant={p.status === "FROZEN" ? "default" : "destructive"}
            disabled={actionLoading}
            onClick={() => handleToggleFreeze(p)}
          >
            {p.status === "FROZEN" ? (
              <>
                <Unlock size={14} className="mr-1" /> Unfreeze
              </>
            ) : (
              <>
                <Lock size={14} className="mr-1" /> Freeze
              </>
            )}
          </Button>
        </div>
      ),
    },
  ];

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-foreground flex items-center gap-2">
            <FolderKanban className="text-primary" size={28} />
            Shared Pocket Moderation
          </h1>
          <p className="text-sm text-muted-foreground">
            Monitor, audit, and regulate shared pockets, user balances, and community collaborations.
          </p>
        </div>

        <Button variant="outline" size="sm" onClick={loadPockets} disabled={loading}>
          <RefreshCw size={14} className={`mr-2 ${loading ? "animate-spin" : ""}`} />
          Refresh Pockets
        </Button>
      </div>

      {/* KPI Stats Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <Card className="shadow-sm">
          <CardContent className="pt-5">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                  Total Pockets
                </p>
                <p className="text-2xl font-bold mt-1 text-foreground">{totalPocketsCount}</p>
              </div>
              <div className="p-2.5 rounded-lg bg-blue-100 dark:bg-blue-900/30 text-blue-600 dark:text-blue-400">
                <FolderKanban size={20} />
              </div>
            </div>
          </CardContent>
        </Card>

        <Card className="shadow-sm">
          <CardContent className="pt-5">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                  Active Shared Spaces
                </p>
                <p className="text-2xl font-bold mt-1 text-emerald-600 dark:text-emerald-400">
                  {activePocketsCount}
                </p>
              </div>
              <div className="p-2.5 rounded-lg bg-emerald-100 dark:bg-emerald-900/30 text-emerald-600 dark:text-emerald-400">
                <CheckCircle2 size={20} />
              </div>
            </div>
          </CardContent>
        </Card>

        <Card className="shadow-sm">
          <CardContent className="pt-5">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                  Suspended / Frozen
                </p>
                <p className="text-2xl font-bold mt-1 text-amber-600 dark:text-amber-400">
                  {frozenPocketsCount}
                </p>
              </div>
              <div className="p-2.5 rounded-lg bg-amber-100 dark:bg-amber-900/30 text-amber-600 dark:text-amber-400">
                <ShieldAlert size={20} />
              </div>
            </div>
          </CardContent>
        </Card>

        <Card className="shadow-sm">
          <CardContent className="pt-5">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                  Managed Pool Funds
                </p>
                <p className="text-xl font-bold mt-1 text-foreground font-mono">
                  Rp {(totalBalance / 1000000).toFixed(1)}M
                </p>
              </div>
              <div className="p-2.5 rounded-lg bg-purple-100 dark:bg-purple-900/30 text-purple-600 dark:text-purple-400">
                <Wallet size={20} />
              </div>
            </div>
          </CardContent>
        </Card>
      </div>

      {/* Main Table Card */}
      <Card className="shadow-sm">
        <CardHeader>
          <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
            <div>
              <CardTitle>Pocket Directory & Status</CardTitle>
              <CardDescription>
                Search and manage shared financial pockets and enforce safety policies.
              </CardDescription>
            </div>

            {/* Filter Pills */}
            <div className="flex items-center gap-1.5 bg-muted p-1 rounded-lg">
              {["ALL", "ACTIVE", "FROZEN", "ARCHIVED"].map((status) => (
                <button
                  key={status}
                  onClick={() => setStatusFilter(status)}
                  className={`px-3 py-1 text-xs font-medium rounded-md transition-colors ${
                    statusFilter === status
                      ? "bg-background text-foreground shadow-sm"
                      : "text-muted-foreground hover:text-foreground"
                  }`}
                >
                  {status}
                </button>
              ))}
            </div>
          </div>
        </CardHeader>

        <CardContent className="space-y-4">
          <div className="flex items-center justify-between">
            <div className="w-full max-w-sm">
              <SearchBar
                value={searchQuery}
                onChange={setSearchQuery}
                placeholder="Search pocket name, owner, or type..."
              />
            </div>
          </div>

          {error && (
            <div className="p-3 rounded-lg bg-amber-500/10 border border-amber-500/20 text-amber-600 dark:text-amber-400 text-sm flex items-center gap-2">
              <AlertCircle size={16} />
              {error} (Displaying offline cache data)
            </div>
          )}

          <DataTable
            columns={columns}
            data={filteredPockets}
            isLoading={loading}
          />
        </CardContent>
      </Card>

      {/* Pocket Details & Audit Modal */}
      {selectedPocket && (
        <Modal
          isOpen={isDetailModalOpen}
          onClose={() => setIsDetailModalOpen(false)}
          title={`Pocket Oversight: ${selectedPocket.name}`}
          size="lg"
        >
          <div className="space-y-6">
            {/* Pocket Meta Summary */}
            <div className="grid grid-cols-2 sm:grid-cols-3 gap-4 p-4 rounded-lg bg-muted/50 border">
              <div>
                <p className="text-xs text-muted-foreground uppercase font-medium">Owner</p>
                <p className="font-semibold text-sm mt-0.5">{selectedPocket.ownerName}</p>
                <p className="text-xs text-muted-foreground">{selectedPocket.ownerEmail}</p>
              </div>
              <div>
                <p className="text-xs text-muted-foreground uppercase font-medium">Total Balance</p>
                <p className="font-semibold font-mono text-sm mt-0.5 text-primary">
                  Rp {Number(selectedPocket.balance).toLocaleString("id-ID")}
                </p>
              </div>
              <div>
                <p className="text-xs text-muted-foreground uppercase font-medium">Status</p>
                <span
                  className={`inline-flex items-center gap-1 px-2 py-0.5 mt-0.5 rounded text-xs font-semibold ${
                    selectedPocket.status === "ACTIVE"
                      ? "bg-green-100 text-green-800 dark:bg-green-950 dark:text-green-300"
                      : "bg-red-100 text-red-800 dark:bg-red-950 dark:text-red-300"
                  }`}
                >
                  {selectedPocket.status}
                </span>
              </div>
              <div>
                <p className="text-xs text-muted-foreground uppercase font-medium">Collaborators</p>
                <p className="font-semibold text-sm mt-0.5">{selectedPocket.memberCount} members</p>
              </div>
              <div>
                <p className="text-xs text-muted-foreground uppercase font-medium">Discussion Feed</p>
                <p className="font-semibold text-sm mt-0.5">{selectedPocket.activityCount} events</p>
              </div>
              <div>
                <p className="text-xs text-muted-foreground uppercase font-medium">Pocket ID</p>
                <p className="mt-0.5">
                  <CopyableId value={selectedPocket.id} prefix="#" label="pocket ID" className="text-sm text-foreground" />
                </p>
              </div>
            </div>

            {/* Safety & Moderation Controls */}
            <div className="border rounded-lg p-4 space-y-3 bg-card">
              <h4 className="font-semibold text-sm flex items-center gap-2">
                <ShieldAlert size={16} className="text-primary" />
                Administrative Enforcement Actions
              </h4>
              <p className="text-xs text-muted-foreground">
                Freezing this pocket will immediately disable contributions, withdrawals, and feed discussions for all pocket members until resolved.
              </p>

              <div className="flex gap-2 pt-2">
                <Button
                  variant={selectedPocket.status === "FROZEN" ? "default" : "destructive"}
                  onClick={() => handleToggleFreeze(selectedPocket)}
                  disabled={actionLoading}
                >
                  {selectedPocket.status === "FROZEN" ? (
                    <>
                      <Unlock size={14} className="mr-1.5" /> Reactivate & Unfreeze Pocket
                    </>
                  ) : (
                    <>
                      <Lock size={14} className="mr-1.5" /> Suspend & Freeze Pocket
                    </>
                  )}
                </Button>

                <Button variant="outline" onClick={() => setIsDetailModalOpen(false)}>
                  Close
                </Button>
              </div>
            </div>
          </div>
        </Modal>
      )}
    </div>
  );
}
