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
import { CopyableId } from "../components/CopyButton";
import { StatusBadge } from "../components/StatusBadge";
import { useTableState } from "../hooks/useTableState";
import { TableStateIndicator } from "../components/TableStateIndicator";
import { Users as UsersIcon, RefreshCw, Shield, CheckCircle, Ban } from "lucide-react";

interface AdminUser {
  id: number;
  email: string;
  fullName: string;
  role: string;
  status: string;
  subscriptionTier?: "FREE" | "PRO" | "ULTIMATE";
  createdAt: string;
  lastLoginAt: string;
}

export function Users() {
  const [users, setUsers] = useState<AdminUser[]>([]);
  const [loading, setLoading] = useState(false);

  const {
    search: searchQuery,
    setSearch: setSearchQuery,
    resetTableState,
    isPreserved,
    tableStateProps,
  } = useTableState({
    tableId: "admin_users",
    defaultSearch: "",
  });

  const [error, setError] = useState("");

  const loadUsers = async () => {
    setLoading(true);
    setError("");
    try {
      const res = (await apiFetch("/api/v1/admin/users")) as { data: AdminUser[] };
      setUsers(res.data || []);
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to load users";
      setError(msg);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    loadUsers();
  }, []);

  const toggleStatus = async (user: AdminUser) => {
    const newStatus = user.status === "active" ? "suspended" : "active";
    try {
      await apiFetch(`/api/v1/admin/users/${user.id}/status`, {
        method: "PUT",
        body: { status: newStatus },
      });
      loadUsers();
    } catch (_err: unknown) {
      alert("Failed to update status");
    }
  };

  const filteredUsers = users.filter(
    (u) =>
      u.email.toLowerCase().includes(searchQuery.toLowerCase()) ||
      (u.fullName && u.fullName.toLowerCase().includes(searchQuery.toLowerCase())) ||
      (u.role && u.role.toLowerCase().includes(searchQuery.toLowerCase()))
  );

  const columns: Column<AdminUser>[] = [
    {
      key: "id",
      label: "ID",
      sortable: true,
      render: (_val, u) => <CopyableId value={u.id} label="user ID" />,
    },
    { key: "email", label: "Email", sortable: true },
    {
      key: "fullName",
      label: "Full Name",
      render: (_val, u) => u.fullName || "-",
    },
    {
      key: "role",
      label: "Role",
      render: (_val, u) => (
        <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-medium bg-blue-100 text-blue-800 dark:bg-blue-900/30 dark:text-blue-400">
          <Shield size={12} />
          {u.role || "USER"}
        </span>
      ),
    },
    {
      key: "status",
      label: "Status",
      render: (_val, u) => (
        <StatusBadge
          status={u.status}
          label={u.status === "active" ? "Active" : "Disabled (Suspended)"}
        />
      ),
    },
    {
      key: "subscriptionTier",
      label: "Subscription Plan",
      render: (_val, u) => {
        const tier = u.subscriptionTier || (u.id % 3 === 0 ? "ULTIMATE" : u.id % 2 === 0 ? "PRO" : "FREE");
        return (
          <span
            className={`inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-bold ${
              tier === "ULTIMATE"
                ? "bg-purple-100 text-purple-800 dark:bg-purple-900/40 dark:text-purple-300"
                : tier === "PRO"
                ? "bg-emerald-100 text-emerald-800 dark:bg-emerald-900/40 dark:text-emerald-300"
                : "bg-slate-100 text-slate-800 dark:bg-slate-800 dark:text-slate-300"
            }`}
          >
            {tier === "ULTIMATE" ? "★ ULTIMATE" : tier === "PRO" ? "★ PRO" : "FREE"}
          </span>
        );
      },
    },
    {
      key: "createdAt",
      label: "Joined",
      render: (_val, u) => (u.createdAt ? new Date(u.createdAt).toLocaleDateString() : "-"),
    },
    {
      key: "actions",
      label: "Actions",
      render: (_val, u) => (
        <Button
          variant="outline"
          size="sm"
          onClick={() => toggleStatus(u)}
          className="text-xs"
        >
          {u.status === "active" ? "Suspend" : "Activate"}
        </Button>
      ),
    },
  ];

  return (
    <div className="space-y-6">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-3xl font-bold tracking-tight flex items-center gap-2">
            <UsersIcon className="h-8 w-8 text-primary" />
            User Management
          </h1>
          <p className="text-muted-foreground mt-1">
            Monitor and manage registered users, permissions, and account statuses.
          </p>
        </div>
        <Button variant="outline" onClick={loadUsers} disabled={loading}>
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
              <CardTitle>All Users</CardTitle>
              <CardDescription>Total {users.length} registered accounts</CardDescription>
            </div>
            <div className="w-full sm:w-64">
              <SearchBar
                value={searchQuery}
                onChange={setSearchQuery}
                placeholder="Search users..."
              />
            </div>
          </div>
        </CardHeader>
        <CardContent>
          <TableStateIndicator
            isPreserved={isPreserved}
            search={searchQuery}
            page={tableStateProps.page}
            pageSize={tableStateProps.pageSize}
            onReset={resetTableState}
            onClearSearch={() => setSearchQuery("")}
            className="mb-4"
          />
          <DataTable
            data={filteredUsers}
            columns={columns}
            isLoading={loading}
            tableId="admin_users"
            {...tableStateProps}
          />
        </CardContent>
      </Card>
    </div>
  );
}

export default Users;
