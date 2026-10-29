import { useEffect, useState } from "react";
import {
  useMasterDataRequestStore,
  MasterDataRequest,
} from "../../stores/masterDataRequestStore";
import { Button } from "../../components/Button";
import {
  Card,
  CardHeader,
  CardTitle,
  CardContent,
  CardDescription,
} from "../../components/Card";
import { DataTable, Column } from "../../components/DataTable";
import { CopyButton, CopyableId } from "../../components/CopyButton";
import { SearchBar } from "../../components/SearchBar";
import { Modal } from "../../components/Modal";
import { StatusBadge } from "../../components/StatusBadge";
import { StatusFilterGroup } from "../../components/StatusFilterGroup";
import {
  Building2,
  Store,
  Clock,
  CheckCircle2,
  XCircle,
  AlertTriangle,
  RefreshCw,
  Eye,
  Check,
  X,
  Link as LinkIcon,
  RotateCcw,
  Globe,
  FileText,
  User,
  Hash,
} from "lucide-react";
import { ExportExcelButton } from "../../components/ExportExcelButton";
import { exportToExcel, formatMasterDataRequestsForExport, getExportDateSuffix } from "../../lib/excelExport";
import { useTableState } from "../../hooks/useTableState";
import { TableStateIndicator } from "../../components/TableStateIndicator";

export function MasterDataRequests() {
  const {
    items,
    total,
    loading,
    actionLoading,
    error,
    selectedDetail,
    fetchRequests,
    fetchDetail,
    approveRequest,
    rejectRequest,
    addAlias,
    retryIntent,
    clearSelected,
  } = useMasterDataRequestStore();

  const {
    search: searchQuery,
    setSearch: setSearchQuery,
    filters,
    setFilter,
    resetTableState,
    isPreserved,
    tableStateProps,
  } = useTableState({
    tableId: "masterdata_requests",
    defaultSearch: "",
    defaultFilters: {
      category: "ALL",
      status: "ALL",
    },
  });

  const selectedCategory = (filters.category as string) || "ALL";
  const selectedStatus = (filters.status as string) || "ALL";
  const [isDetailModalOpen, setIsDetailModalOpen] = useState(false);

  // Review action modal state
  const [reviewNotes, setReviewNotes] = useState("");
  const [rejectionReason, setRejectionReason] = useState("");
  const [aliasMerchantId, setAliasMerchantId] = useState<number | "">("");
  const [actionSuccessMsg, setActionSuccessMsg] = useState("");
  const [rejectPromptOpen, setRejectPromptOpen] = useState(false);
  const [aliasPromptOpen, setAliasPromptOpen] = useState(false);

  useEffect(() => {
    fetchRequests({
      category: selectedCategory,
      status: selectedStatus,
      search: searchQuery,
    });
  }, [selectedCategory, selectedStatus, fetchRequests, searchQuery]);

  const handleSearch = (q: string) => {
    setSearchQuery(q);
  };

  const handleOpenDetail = async (req: MasterDataRequest) => {
    try {
      await fetchDetail(req.id);
      setReviewNotes("");
      setRejectionReason("");
      setAliasMerchantId("");
      setActionSuccessMsg("");
      setRejectPromptOpen(false);
      setAliasPromptOpen(false);
      setIsDetailModalOpen(true);
    } catch {
      // Handled by store
    }
  };

  const handleApprove = async () => {
    if (!selectedDetail) return;
    try {
      await approveRequest(selectedDetail.id, reviewNotes);
      setActionSuccessMsg("Request approved successfully! Master data created.");
      setTimeout(() => {
        setIsDetailModalOpen(false);
      }, 1500);
    } catch {
      // Handled by store
    }
  };

  const handleReject = async () => {
    if (!selectedDetail) return;
    if (!rejectionReason.trim()) {
      alert("Please provide a rejection reason.");
      return;
    }
    try {
      await rejectRequest(selectedDetail.id, rejectionReason, reviewNotes);
      setActionSuccessMsg("Request rejected.");
      setTimeout(() => {
        setIsDetailModalOpen(false);
      }, 1500);
    } catch {
      // Handled by store
    }
  };

  const handleAddAlias = async () => {
    if (!selectedDetail || !aliasMerchantId) {
      alert("Please specify the target merchant ID.");
      return;
    }
    try {
      await addAlias(selectedDetail.id, Number(aliasMerchantId), reviewNotes);
      setActionSuccessMsg(`Added as alias of merchant #${aliasMerchantId}.`);
      setTimeout(() => {
        setIsDetailModalOpen(false);
      }, 1500);
    } catch {
      // Handled by store
    }
  };

  const handleRetryIntent = async (intentId: string) => {
    try {
      await retryIntent(intentId);
      alert("Pending pocket creation retried successfully!");
    } catch (e) {
      alert(`Retry failed: ${e instanceof Error ? e.message : "Unknown error"}`);
    }
  };

  // Metrics calculation
  const pendingCount = items.filter((i) => i.status === "PENDING" || i.status === "PROCESSING").length;
  const insCount = items.filter((i) => i.category === "INS").length;
  const mrcCount = items.filter((i) => i.category === "MRC").length;
  const doneCount = items.filter((i) => i.status === "DONE" || i.status === "APPROVED").length;
  const rejectedCount = items.filter((i) => i.status === "REJECTED").length;

  const columns: Column<MasterDataRequest>[] = [
    {
      key: "ticketCode",
      label: "Ticket Code",
      render: (_val, r) => (
        <div className="flex items-center space-x-2">
          <span className="font-mono text-xs font-semibold px-2.5 py-1 rounded-md bg-secondary text-secondary-foreground border border-border">
            {r.ticketCode}
          </span>
          <CopyButton value={r.ticketCode} label="ticket code" />
        </div>
      ),
    },
    {
      key: "category",
      label: "Category",
      render: (_val, r) => (
        <span
          className={`inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-medium ${
            r.category === "INS"
              ? "bg-blue-100 text-blue-800 dark:bg-blue-900/40 dark:text-blue-300"
              : "bg-purple-100 text-purple-800 dark:bg-purple-900/40 dark:text-purple-300"
          }`}
        >
          {r.category === "INS" ? (
            <Building2 className="w-3.5 h-3.5" />
          ) : (
            <Store className="w-3.5 h-3.5" />
          )}
          {r.category === "INS" ? "Institution" : "Merchant"}
        </span>
      ),
    },
    {
      key: "requestedName",
      label: "Requested Name",
      render: (_val, r) => (
        <div>
          <div className="font-medium text-foreground">{r.requestedName}</div>
          <div className="text-xs text-muted-foreground font-mono">
            norm: {r.normalizedName}
          </div>
        </div>
      ),
    },
    {
      key: "countryCode",
      label: "Scope / Country",
      render: (_val, r) => (
        <span className="inline-flex items-center gap-1 text-xs text-muted-foreground">
          <Globe className="w-3 h-3" />
          {r.scope === "GLB" ? "Global" : r.countryCode || "ID"}
        </span>
      ),
    },
    {
      key: "requesterId",
      label: "Requester",
      render: (_val, r) => (
        <CopyableId value={r.requesterId} label="requester ID" className="max-w-[140px]" />
      ),
    },
    {
      key: "status",
      label: "Status",
      render: (_val, r) => (
        <StatusBadge
          status={r.status}
          label={r.status === "DONE" ? "Approved" : undefined}
        />
      ),
    },
    {
      key: "createTime",
      label: "Submitted",
      render: (_val, r) => (
        <span className="text-xs text-muted-foreground">
          {r.createTime ? new Date(r.createTime).toLocaleString() : "—"}
        </span>
      ),
    },
    {
      key: "id",
      label: "Action",
      render: (_val, r) => (
        <Button
          size="sm"
          variant="outline"
          className="gap-1.5 h-8 px-3"
          onClick={() => handleOpenDetail(r)}
        >
          <Eye className="w-3.5 h-3.5" />
          {r.status === "PENDING" ? "Review" : "View"}
        </Button>
      ),
    },
  ];

  const handleExport = () => {
    exportToExcel({
      filename: `peggy-master-data-requests-${getExportDateSuffix()}`,
      sheets: [
        {
          sheetName: "Requests",
          data: formatMasterDataRequestsForExport(items),
        },
      ],
    });
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row justify-between items-start sm:items-center gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-foreground flex items-center gap-2">
            <FileText className="w-7 h-7 text-primary" />
            Master Data Requests
          </h1>
          <p className="text-sm text-muted-foreground">
            Review user-submitted requests for new institutions and merchants with duplicate detection.
          </p>
        </div>
        <div className="flex items-center gap-2">
          <ExportExcelButton onExport={handleExport} count={items.length} size="sm" />
          <Button
            variant="outline"
            size="sm"
            className="gap-1.5"
            onClick={() =>
              fetchRequests({
                category: selectedCategory,
                status: selectedStatus,
                search: searchQuery,
              })
            }
            disabled={loading}
          >
            <RefreshCw className={`w-4 h-4 ${loading ? "animate-spin" : ""}`} />
            Refresh
          </Button>
        </div>
      </div>

      {/* Metric Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <Card>
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-xs font-medium text-muted-foreground">Pending Review</p>
                <p className="text-2xl font-bold text-amber-600 dark:text-amber-400">
                  {pendingCount}
                </p>
              </div>
              <div className="p-3 bg-amber-100 dark:bg-amber-900/30 rounded-xl text-amber-600 dark:text-amber-400">
                <Clock className="w-5 h-5" />
              </div>
            </div>
          </CardContent>
        </Card>

        <Card>
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-xs font-medium text-muted-foreground">Institutions</p>
                <p className="text-2xl font-bold text-blue-600 dark:text-blue-400">{insCount}</p>
              </div>
              <div className="p-3 bg-blue-100 dark:bg-blue-900/30 rounded-xl text-blue-600 dark:text-blue-400">
                <Building2 className="w-5 h-5" />
              </div>
            </div>
          </CardContent>
        </Card>

        <Card>
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-xs font-medium text-muted-foreground">Merchants</p>
                <p className="text-2xl font-bold text-purple-600 dark:text-purple-400">
                  {mrcCount}
                </p>
              </div>
              <div className="p-3 bg-purple-100 dark:bg-purple-900/30 rounded-xl text-purple-600 dark:text-purple-400">
                <Store className="w-5 h-5" />
              </div>
            </div>
          </CardContent>
        </Card>

        <Card>
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-xs font-medium text-muted-foreground">Fulfilled / Approved</p>
                <p className="text-2xl font-bold text-emerald-600 dark:text-emerald-400">
                  {doneCount}
                </p>
              </div>
              <div className="p-3 bg-emerald-100 dark:bg-emerald-900/30 rounded-xl text-emerald-600 dark:text-emerald-400">
                <CheckCircle2 className="w-5 h-5" />
              </div>
            </div>
          </CardContent>
        </Card>
      </div>

      {/* Filters and Controls */}
      <Card>
        <CardContent className="p-4 space-y-4">
          <div className="flex flex-col lg:flex-row gap-4 items-stretch lg:items-center justify-between">
            {/* Category tabs */}
            <div className="flex bg-muted p-1 rounded-lg self-start">
              {[
                { id: "ALL", label: "All Categories" },
                { id: "INS", label: "Institutions" },
                { id: "MRC", label: "Merchants" },
              ].map((tab) => (
                <button
                  key={tab.id}
                  onClick={() => setFilter("category", tab.id)}
                  className={`px-3 py-1.5 text-xs font-medium rounded-md transition-all ${
                    selectedCategory === tab.id
                      ? "bg-background text-foreground shadow-sm"
                      : "text-muted-foreground hover:text-foreground"
                  }`}
                >
                  {tab.label}
                </button>
              ))}
            </div>

            {/* Standardized Status Filter Pills */}
            <StatusFilterGroup
              options={[
                { id: "ALL", label: "All Statuses", count: items.length },
                {
                  id: "PENDING",
                  label: "Pending",
                  token: "PENDING",
                  count: pendingCount,
                },
                {
                  id: "APPROVED",
                  label: "Approved",
                  token: "APPROVED",
                  count: doneCount,
                },
                {
                  id: "REJECTED",
                  label: "Rejected",
                  token: "REJECTED",
                  count: rejectedCount,
                },
              ]}
              value={selectedStatus}
              onChange={(st) => setFilter("status", st)}
            />

            {/* Search */}
            <div className="w-full lg:w-72">
              <SearchBar
                value={searchQuery}
                onChange={handleSearch}
                placeholder="Search ticket code or name…"
              />
            </div>
          </div>
        </CardContent>
      </Card>

      {/* Requests Table */}
      <Card>
        <CardHeader className="pb-3">
          <div className="flex justify-between items-center">
            <div>
              <CardTitle>Requests ({total})</CardTitle>
              <CardDescription>
                List of submitted master data requests awaiting or completed review.
              </CardDescription>
            </div>
          </div>
        </CardHeader>
        <CardContent>
          {error && (
            <div className="mb-4 p-3 bg-destructive/15 text-destructive rounded-lg flex items-center gap-2 text-sm">
              <AlertTriangle className="w-4 h-4 shrink-0" />
              <span>{error}</span>
            </div>
          )}
          <TableStateIndicator
            isPreserved={isPreserved}
            search={searchQuery}
            filters={filters}
            defaultFilters={{ category: "ALL", status: "ALL" }}
            page={tableStateProps.page}
            pageSize={tableStateProps.pageSize}
            onReset={resetTableState}
            onClearSearch={() => setSearchQuery("")}
            onClearFilter={(k) => setFilter(k as "category" | "status", "ALL")}
            className="mb-4"
          />
          <DataTable
            columns={columns}
            data={items}
            isLoading={loading}
            tableId="masterdata_requests"
            {...tableStateProps}
          />
        </CardContent>
      </Card>

      {/* Detail & Review Modal */}
      {selectedDetail && (
        <Modal
          isOpen={isDetailModalOpen}
          onClose={() => {
            setIsDetailModalOpen(false);
            clearSelected();
          }}
          title={`Ticket: ${selectedDetail.ticketCode}`}
          size="lg"
        >
          <div className="space-y-6 max-h-[75vh] overflow-y-auto pr-1">
            {actionSuccessMsg && (
              <div className="p-3 bg-emerald-100 dark:bg-emerald-950/40 text-emerald-800 dark:text-emerald-300 rounded-lg flex items-center gap-2 text-sm font-medium">
                <CheckCircle2 className="w-4 h-4 shrink-0" />
                {actionSuccessMsg}
              </div>
            )}

            {/* Request Summary Card */}
            <div className="p-4 rounded-xl bg-muted/60 border border-border grid grid-cols-2 sm:grid-cols-3 gap-4 text-xs">
              <div>
                <span className="text-muted-foreground block mb-0.5">Ticket Code</span>
                <CopyableId
                  value={selectedDetail.ticketCode}
                  label="ticket code"
                  className="text-foreground font-semibold"
                />
              </div>
              <div>
                <span className="text-muted-foreground block mb-0.5">Category</span>
                <span className="font-semibold text-foreground flex items-center gap-1">
                  {selectedDetail.category === "INS" ? (
                    <Building2 className="w-3.5 h-3.5 text-blue-500" />
                  ) : (
                    <Store className="w-3.5 h-3.5 text-purple-500" />
                  )}
                  {selectedDetail.category === "INS" ? "Institution" : "Merchant"}
                </span>
              </div>
              <div>
                <span className="text-muted-foreground block mb-0.5">Status</span>
                <StatusBadge
                  status={selectedDetail.status}
                  label={selectedDetail.status === "DONE" ? "Approved" : undefined}
                />
              </div>
              <div>
                <span className="text-muted-foreground block mb-0.5">Scope</span>
                <span className="font-semibold text-foreground">
                  {selectedDetail.scope} ({selectedDetail.countryCode || "Global"})
                </span>
              </div>
              <div>
                <span className="text-muted-foreground block mb-0.5">Requester ID</span>
                <CopyableId
                  value={selectedDetail.requesterId}
                  label="requester ID"
                  className="text-foreground"
                />
              </div>
              <div>
                <span className="text-muted-foreground block mb-0.5">Submitted At</span>
                <span className="text-foreground">
                  {selectedDetail.createTime
                    ? new Date(selectedDetail.createTime).toLocaleString()
                    : "—"}
                </span>
              </div>
              {selectedDetail.resultEntityId && (
                <div>
                  <span className="text-muted-foreground block mb-0.5">Created Entity ID</span>
                  <span className="font-mono font-medium text-emerald-600 dark:text-emerald-400">
                    {selectedDetail.resultEntityId}
                  </span>
                </div>
              )}
            </div>

            {/* Requested Entity Details */}
            <div className="space-y-2">
              <h3 className="text-sm font-semibold text-foreground flex items-center gap-2">
                <FileText className="w-4 h-4 text-primary" />
                Requested Data Information
              </h3>
              <div className="p-3.5 rounded-lg border border-border space-y-2 bg-background">
                <div className="flex justify-between items-center">
                  <span className="text-xs text-muted-foreground">Display Name:</span>
                  <span className="text-sm font-bold text-foreground">
                    {selectedDetail.requestedName}
                  </span>
                </div>
                <div className="flex justify-between items-center">
                  <span className="text-xs text-muted-foreground">Normalized Form:</span>
                  <span className="text-xs font-mono bg-muted px-2 py-0.5 rounded text-foreground">
                    {selectedDetail.normalizedName}
                  </span>
                </div>
                {selectedDetail.payload && (
                  <div className="pt-2 border-t border-border">
                    <span className="text-xs text-muted-foreground block mb-1">Payload Fields:</span>
                    <pre className="text-xs font-mono bg-muted p-2 rounded overflow-x-auto text-foreground">
                      {JSON.stringify(JSON.parse(selectedDetail.payload), null, 2)}
                    </pre>
                  </div>
                )}
              </div>
            </div>

            {/* Merchant Duplicate Detection Candidates */}
            {selectedDetail.category === "MRC" && (
              <div className="space-y-2">
                <h3 className="text-sm font-semibold text-foreground flex items-center justify-between">
                  <span className="flex items-center gap-2">
                    <AlertTriangle className="w-4 h-4 text-amber-500" />
                    Duplicate Detection & Plausible Matches
                  </span>
                  <span className="text-xs text-muted-foreground">
                    {selectedDetail.possibleDuplicates?.length || 0} candidate(s)
                  </span>
                </h3>

                {selectedDetail.possibleDuplicates &&
                selectedDetail.possibleDuplicates.length > 0 ? (
                  <div className="space-y-2">
                    {selectedDetail.possibleDuplicates.map((dup) => (
                      <div
                        key={dup.id}
                        className="p-3 rounded-lg border border-amber-200 dark:border-amber-900/50 bg-amber-50/50 dark:bg-amber-950/20 flex flex-col sm:flex-row justify-between items-start sm:items-center gap-2"
                      >
                        <div>
                          <div className="flex items-center gap-2">
                            <span className="text-sm font-semibold text-foreground">
                              {dup.name}
                            </span>
                            <span
                              className={`text-[10px] font-bold px-2 py-0.5 rounded uppercase ${
                                dup.matchType === "EXACT"
                                  ? "bg-rose-100 text-rose-800 dark:bg-rose-900/40 dark:text-rose-300"
                                  : dup.matchType === "ALIAS"
                                  ? "bg-purple-100 text-purple-800 dark:bg-purple-900/40 dark:text-purple-300"
                                  : "bg-amber-100 text-amber-800 dark:bg-amber-900/40 dark:text-amber-300"
                              }`}
                            >
                              {dup.matchType} Match ({(dup.similarityScore * 100).toFixed(0)}%)
                            </span>
                          </div>
                          <span className="text-xs text-muted-foreground font-mono">
                            ID: #{dup.id} • norm: {dup.normalizedName}
                          </span>
                        </div>

                        {selectedDetail.status === "PENDING" && (
                          <Button
                            size="sm"
                            variant="outline"
                            className="text-xs h-7 gap-1 border-amber-300 dark:border-amber-800 hover:bg-amber-100 dark:hover:bg-amber-900/40"
                            onClick={() => {
                              setAliasMerchantId(dup.id);
                              setAliasPromptOpen(true);
                            }}
                          >
                            <LinkIcon className="w-3 h-3" />
                            Map as Alias
                          </Button>
                        )}
                      </div>
                    ))}
                  </div>
                ) : (
                  <div className="p-3 rounded-lg border border-border bg-muted/40 text-xs text-muted-foreground text-center">
                    No likely duplicates detected. Looks like a unique merchant name!
                  </div>
                )}
              </div>
            )}

            {/* Institution Pending Pocket Intent */}
            {selectedDetail.category === "INS" && selectedDetail.pendingIntent && (
              <div className="space-y-2">
                <h3 className="text-sm font-semibold text-foreground flex items-center gap-2">
                  <Building2 className="w-4 h-4 text-blue-500" />
                  Linked Pending Pocket Intent
                </h3>
                <div className="p-3.5 rounded-lg border border-border bg-muted/30 space-y-2 text-xs">
                  <div className="flex justify-between items-center">
                    <span className="text-muted-foreground">Intent Status:</span>
                    <span
                      className={`font-semibold px-2 py-0.5 rounded text-xs ${
                        selectedDetail.pendingIntent.status === "COMPLETED"
                          ? "bg-emerald-100 text-emerald-800 dark:bg-emerald-950 dark:text-emerald-300"
                          : selectedDetail.pendingIntent.status === "FAILED"
                          ? "bg-rose-100 text-rose-800 dark:bg-rose-950 dark:text-rose-300"
                          : "bg-amber-100 text-amber-800 dark:bg-amber-950 dark:text-amber-300"
                      }`}
                    >
                      {selectedDetail.pendingIntent.status}
                    </span>
                  </div>
                  {selectedDetail.pendingIntent.createdPocketId && (
                    <div className="flex justify-between items-center">
                      <span className="text-muted-foreground">Created Pocket ID:</span>
                      <span className="font-mono font-medium text-emerald-600 dark:text-emerald-400">
                        {selectedDetail.pendingIntent.createdPocketId}
                      </span>
                    </div>
                  )}
                  {selectedDetail.pendingIntent.errorMessage && (
                    <div className="p-2 rounded bg-destructive/10 text-destructive text-xs">
                      Error: {selectedDetail.pendingIntent.errorMessage}
                    </div>
                  )}
                  {selectedDetail.pendingIntent.status === "FAILED" && (
                    <Button
                      size="sm"
                      variant="outline"
                      className="gap-1.5 mt-2 text-xs"
                      onClick={() => handleRetryIntent(selectedDetail.pendingIntent!.id)}
                      disabled={actionLoading}
                    >
                      <RotateCcw className="w-3.5 h-3.5" />
                      Retry Pocket Creation
                    </Button>
                  )}
                </div>
              </div>
            )}

            {/* Rejection / Review Feedback */}
            {selectedDetail.rejectionReason && (
              <div className="p-3 rounded-lg bg-rose-50 dark:bg-rose-950/30 border border-rose-200 dark:border-rose-900 text-xs space-y-1">
                <span className="font-semibold text-rose-800 dark:text-rose-300 block">
                  Rejection Reason:
                </span>
                <p className="text-rose-700 dark:text-rose-400">{selectedDetail.rejectionReason}</p>
              </div>
            )}

            {selectedDetail.reviewNotes && (
              <div className="p-3 rounded-lg bg-muted border border-border text-xs space-y-1">
                <span className="font-semibold text-muted-foreground block">Review Notes:</span>
                <p className="text-foreground">{selectedDetail.reviewNotes}</p>
              </div>
            )}

            {/* Admin Review Action Controls (Only if PENDING) */}
            {selectedDetail.status === "PENDING" && (
              <div className="pt-4 border-t border-border space-y-4">
                <h4 className="text-xs font-semibold uppercase tracking-wider text-muted-foreground">
                  Review Decision
                </h4>

                {/* Notes input */}
                <div>
                  <label className="text-xs text-muted-foreground block mb-1">
                    Reviewer Notes (Optional)
                  </label>
                  <input
                    type="text"
                    value={reviewNotes}
                    onChange={(e) => setReviewNotes(e.target.value)}
                    placeholder="e.g. Verified official website and license…"
                    className="w-full text-xs px-3 py-2 rounded-lg border border-border bg-background text-foreground"
                  />
                </div>

                {/* Rejection Prompt */}
                {rejectPromptOpen && (
                  <div className="p-3 rounded-lg border border-rose-300 dark:border-rose-900 bg-rose-50 dark:bg-rose-950/40 space-y-2">
                    <label className="text-xs font-semibold text-rose-800 dark:text-rose-300 block">
                      Rejection Reason (Required)
                    </label>
                    <textarea
                      rows={2}
                      value={rejectionReason}
                      onChange={(e) => setRejectionReason(e.target.value)}
                      placeholder="e.g. Duplicate of existing merchant, or invalid financial institution…"
                      className="w-full text-xs p-2 rounded border border-rose-300 dark:border-rose-800 bg-background text-foreground"
                    />
                    <div className="flex gap-2 justify-end">
                      <Button
                        size="sm"
                        variant="ghost"
                        onClick={() => setRejectPromptOpen(false)}
                      >
                        Cancel
                      </Button>
                      <Button
                        size="sm"
                        variant="destructive"
                        onClick={handleReject}
                        disabled={actionLoading || !rejectionReason.trim()}
                      >
                        Confirm Rejection
                      </Button>
                    </div>
                  </div>
                )}

                {/* Alias Prompt */}
                {aliasPromptOpen && (
                  <div className="p-3 rounded-lg border border-purple-300 dark:border-purple-900 bg-purple-50 dark:bg-purple-950/40 space-y-2">
                    <label className="text-xs font-semibold text-purple-800 dark:text-purple-300 block">
                      Target Merchant ID to Map Alias
                    </label>
                    <input
                      type="number"
                      value={aliasMerchantId}
                      onChange={(e) =>
                        setAliasMerchantId(e.target.value ? Number(e.target.value) : "")
                      }
                      placeholder="Enter target merchant ID…"
                      className="w-full text-xs p-2 rounded border border-purple-300 dark:border-purple-800 bg-background text-foreground"
                    />
                    <div className="flex gap-2 justify-end">
                      <Button
                        size="sm"
                        variant="ghost"
                        onClick={() => setAliasPromptOpen(false)}
                      >
                        Cancel
                      </Button>
                      <Button
                        size="sm"
                        className="bg-purple-600 hover:bg-purple-700 text-white"
                        onClick={handleAddAlias}
                        disabled={actionLoading || !aliasMerchantId}
                      >
                        Confirm Alias Mapping
                      </Button>
                    </div>
                  </div>
                )}

                {/* Main Action Buttons */}
                {!rejectPromptOpen && !aliasPromptOpen && (
                  <div className="flex flex-wrap gap-2 justify-end">
                    <Button
                      variant="outline"
                      size="sm"
                      className="text-rose-600 dark:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/40"
                      onClick={() => setRejectPromptOpen(true)}
                      disabled={actionLoading}
                    >
                      <X className="w-4 h-4 mr-1" />
                      Reject Request
                    </Button>

                    {selectedDetail.category === "MRC" && (
                      <Button
                        variant="outline"
                        size="sm"
                        className="text-purple-600 dark:text-purple-400 hover:bg-purple-50 dark:hover:bg-purple-950/40"
                        onClick={() => setAliasPromptOpen(true)}
                        disabled={actionLoading}
                      >
                        <LinkIcon className="w-4 h-4 mr-1" />
                        Map as Alias
                      </Button>
                    )}

                    <Button
                      size="sm"
                      className="bg-emerald-600 hover:bg-emerald-700 text-white"
                      onClick={handleApprove}
                      disabled={actionLoading}
                    >
                      <Check className="w-4 h-4 mr-1" />
                      Approve & Create Master Data
                    </Button>
                  </div>
                )}
              </div>
            )}
          </div>
        </Modal>
      )}
    </div>
  );
}
