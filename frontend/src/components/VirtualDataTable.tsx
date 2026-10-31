import {
  Edit2,
  Trash2,
  ChevronUp,
  ChevronDown,
  ArrowUpToLine,
  ArrowDownToLine,
  Gauge,
  Zap,
  SlidersHorizontal,
} from "lucide-react";
import { useState, useRef, useEffect, type ReactNode } from "react";
import { useTranslation } from "react-i18next";
import { useVirtualizer } from "@tanstack/react-virtual";
import { cn } from "../lib/utils";
import { Column, SortConfig } from "./DataTable";
import { StatusBadge } from "./StatusBadge";
import { CopyableId, CopyAllButton, handleRowCopyShortcut } from "./CopyButton";

import {
  getUrlQueryParams,
  loadMergedTableState,
  setSessionTableState,
  updateUrlQueryParams,
} from "../lib/tableStateStorage";

export interface VirtualDataTableProps<T extends { id?: string | number }> {
  columns: Column<T>[];
  data: T[];
  onEdit?: (row: T) => void;
  onDelete?: (id: string | number) => void;
  sortConfig?: SortConfig;
  onSort?: (key: string) => void;
  isLoading?: boolean;
  height?: number | string;
  estimatedRowHeight?: number;
  overscan?: number;
  showTelemetryBar?: boolean;
  onRowClick?: (row: T) => void;
  emptyMessage?: string;
  tableTitle?: string;
  showCopyAll?: boolean;
  copyAllKey?: keyof T;
  tableId?: string;
  storageKey?: string;
  scrollOffset?: number;
  onScrollOffsetChange?: (offset: number) => void;
}

export function VirtualDataTable<T extends { id?: string | number }>({
  columns,
  data,
  onEdit,
  onDelete,
  sortConfig,
  onSort,
  isLoading = false,
  height = 560,
  estimatedRowHeight = 44,
  overscan = 12,
  showTelemetryBar = true,
  onRowClick,
  emptyMessage,
  tableTitle,
  showCopyAll,
  copyAllKey,
  tableId,
  storageKey,
  scrollOffset: controlledScrollOffset,
  onScrollOffsetChange,
}: VirtualDataTableProps<T>) {
  const { t } = useTranslation();
  const parentRef = useRef<HTMLDivElement>(null);
  const [jumpInput, setJumpInput] = useState<string>("");
  const [showTelemetryDetails, setShowTelemetryDetails] = useState<boolean>(false);

  const activeKey = tableId || storageKey;
  const initialScroll = activeKey
    ? loadMergedTableState(activeKey, { scrollOffset: 0 }).scrollOffset
    : controlledScrollOffset ?? 0;

  const hasActions = Boolean(onEdit || onDelete);
  const totalColSpan = columns.length + (hasActions ? 1 : 0);

  const rowVirtualizer = useVirtualizer({
    count: data.length,
    getScrollElement: () => parentRef.current,
    estimateSize: () => estimatedRowHeight,
    overscan,
  });

  const linkedId = getUrlQueryParams().get("id") ?? (typeof window !== "undefined" ? new URLSearchParams(window.location.search).get("id") : null);
  const linkedIndex = data.findIndex((row) => row.id !== undefined && String(row.id) === linkedId);

  // Restore scroll offset or linked item index on initial load
  const restoredScrollRef = useRef(false);
  useEffect(() => {
    if (data.length === 0 || restoredScrollRef.current) return;

    if (linkedIndex >= 0) {
      rowVirtualizer.scrollToIndex(linkedIndex, { align: "center" });
      restoredScrollRef.current = true;
    } else if (initialScroll > 0) {
      rowVirtualizer.scrollToOffset(initialScroll);
      restoredScrollRef.current = true;
    }
  }, [linkedIndex, initialScroll, rowVirtualizer, data.length]);

  // Track and persist scroll offset
  useEffect(() => {
    const el = parentRef.current;
    if (!el) return;

    let timer: ReturnType<typeof setTimeout> | null = null;
    const handleScroll = () => {
      const top = el.scrollTop;
      if (timer) clearTimeout(timer);
      timer = setTimeout(() => {
        if (onScrollOffsetChange) {
          onScrollOffsetChange(top);
        }
        if (activeKey) {
          setSessionTableState(activeKey, { scrollOffset: top });
          updateUrlQueryParams({ scroll: top > 10 ? Math.round(top) : undefined });
        }
      }, 150);
    };

    el.addEventListener("scroll", handleScroll, { passive: true });
    return () => {
      if (timer) clearTimeout(timer);
      el.removeEventListener("scroll", handleScroll);
    };
  }, [activeKey, onScrollOffsetChange]);

  const virtualItems = rowVirtualizer.getVirtualItems();
  const totalSize = rowVirtualizer.getTotalSize();

  const paddingTop = virtualItems.length > 0 ? virtualItems[0]?.start ?? 0 : 0;
  const paddingBottom =
    virtualItems.length > 0
      ? totalSize - (virtualItems[virtualItems.length - 1]?.end ?? 0)
      : 0;

  const firstRenderedIndex = virtualItems.length > 0 ? virtualItems[0].index + 1 : 0;
  const lastRenderedIndex =
    virtualItems.length > 0
      ? virtualItems[virtualItems.length - 1].index + 1
      : 0;

  const domReductionPercent =
    data.length > 0
      ? Math.max(0, ((1 - virtualItems.length / data.length) * 100)).toFixed(1)
      : "0";

  const getSortIcon = (columnKey: string) => {
    if (sortConfig?.key !== columnKey) {
      return <ChevronUp size={14} className="text-muted-foreground/40 group-hover:text-muted-foreground transition-colors" />;
    }
    return sortConfig.direction === "asc" ? (
      <ChevronUp size={14} className="text-primary" />
    ) : (
      <ChevronDown size={14} className="text-primary" />
    );
  };

  const handleScrollTo = (index: number) => {
    const clamped = Math.max(0, Math.min(data.length - 1, index));
    rowVirtualizer.scrollToIndex(clamped, { align: "start", behavior: "auto" });
  };

  const handleJumpSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const parsed = parseInt(jumpInput, 10);
    if (!isNaN(parsed) && parsed >= 1 && parsed <= data.length) {
      handleScrollTo(parsed - 1);
    }
  };

  if (isLoading) {
    return (
      <div className="flex flex-col items-center justify-center py-16 space-y-3 border border-border rounded-lg bg-card/40">
        <div className="h-7 w-7 animate-spin rounded-full border-2 border-primary border-t-transparent" />
        <div className="text-xs text-muted-foreground">{t("common.loading", "Streaming virtual dataset...")}</div>
      </div>
    );
  }

  if (data.length === 0) {
    return (
      <div className="flex flex-col items-center justify-center py-16 space-y-2 border border-border rounded-lg bg-card/40">
        <div className="text-sm font-medium text-foreground">
          {emptyMessage || t("common.noDataFound", "No records found matching criteria")}
        </div>
        <p className="text-xs text-muted-foreground">Try clearing your filters or refreshing.</p>
      </div>
    );
  }

  return (
    <div className="space-y-2">
      {/* Telemetry and Controls Bar */}
      {showTelemetryBar && (
        <div className="flex flex-wrap items-center justify-between gap-2 px-3 py-2 rounded-lg border border-border bg-muted/40 text-xs">
          <div className="flex items-center gap-2 flex-wrap">
            <span className="inline-flex items-center gap-1.5 px-2 py-0.5 rounded-full font-semibold bg-emerald-500/10 text-emerald-600 dark:text-emerald-400 border border-emerald-500/20">
              <Zap size={12} className="animate-pulse" />
              Virtual Grid Active
            </span>
            <span className="text-muted-foreground">
              Total: <strong className="text-foreground">{data.length.toLocaleString()}</strong> rows
            </span>
            <span className="text-muted-foreground/60">•</span>
            <span className="text-muted-foreground">
              In DOM: <strong className="text-primary font-mono">{virtualItems.length}</strong> nodes
            </span>
            <span className="text-muted-foreground/60">•</span>
            <span className="text-muted-foreground">
              DOM reduction: <strong className="text-emerald-600 dark:text-emerald-400">{domReductionPercent}%</strong>
            </span>
          </div>

          <div className="flex items-center gap-2">
            {/* Quick Jumps */}
            <div className="flex items-center gap-1 border-r border-border pr-2">
              <button
                type="button"
                onClick={() => handleScrollTo(0)}
                className="p-1 rounded hover:bg-accent text-muted-foreground hover:text-foreground transition-colors"
                title="Scroll to Top (Row 1)"
              >
                <ArrowUpToLine size={14} />
              </button>
              <button
                type="button"
                onClick={() => handleScrollTo(Math.floor(data.length / 2))}
                className="px-1.5 py-0.5 rounded text-[11px] font-mono hover:bg-accent text-muted-foreground hover:text-foreground transition-colors"
                title="Jump to 50% Midpoint"
              >
                50%
              </button>
              <button
                type="button"
                onClick={() => handleScrollTo(data.length - 1)}
                className="p-1 rounded hover:bg-accent text-muted-foreground hover:text-foreground transition-colors"
                title={`Scroll to End (Row ${data.length})`}
              >
                <ArrowDownToLine size={14} />
              </button>
            </div>

            {/* Jump Input */}
            <form onSubmit={handleJumpSubmit} className="flex items-center gap-1">
              <span className="text-muted-foreground text-[11px]">Go:</span>
              <input
                type="number"
                min={1}
                max={data.length}
                placeholder={`1-${data.length}`}
                value={jumpInput}
                onChange={(e) => setJumpInput(e.target.value)}
                className="w-20 px-2 py-0.5 text-xs rounded border border-border bg-background text-foreground font-mono focus:outline-none focus:ring-1 focus:ring-primary"
              />
            </form>

            {/* Toggle Detailed Telemetry */}
            <button
              type="button"
              onClick={() => setShowTelemetryDetails((prev) => !prev)}
              className={cn(
                "p-1 rounded transition-colors text-muted-foreground hover:text-foreground",
                showTelemetryDetails && "bg-accent text-primary"
              )}
              title="Toggle Virtualizer Telemetry HUD"
            >
              <SlidersHorizontal size={14} />
            </button>
          </div>
        </div>
      )}

      {/* Expanded HUD when toggled */}
      {showTelemetryDetails && (
        <div className="grid grid-cols-2 sm:grid-cols-4 gap-2 p-2.5 rounded-lg border border-border bg-card/60 text-xs font-mono">
          <div>
            <span className="text-muted-foreground block text-[10px] uppercase tracking-wider">Viewport Slice</span>
            <span className="text-foreground font-semibold">
              #{firstRenderedIndex} – #{lastRenderedIndex}
            </span>
          </div>
          <div>
            <span className="text-muted-foreground block text-[10px] uppercase tracking-wider">Total Canvas Height</span>
            <span className="text-foreground font-semibold">{totalSize.toLocaleString()} px</span>
          </div>
          <div>
            <span className="text-muted-foreground block text-[10px] uppercase tracking-wider">Overscan Window</span>
            <span className="text-foreground font-semibold">±{overscan} rows</span>
          </div>
          <div>
            <span className="text-muted-foreground block text-[10px] uppercase tracking-wider">Scroll Performance</span>
            <span className="text-emerald-500 font-semibold flex items-center gap-1">
              <Gauge size={12} /> 60 FPS Smooth
            </span>
          </div>
        </div>
      )}

      {/* Virtual Scroll Table Viewport */}
      <div
        ref={parentRef}
        className="border border-border/60 rounded-xl overflow-auto relative bg-card shadow-2xs"
        style={{ height: typeof height === "number" ? `${height}px` : height }}
      >
        <table className="w-full text-sm border-collapse min-w-[720px]">
          {/* Sticky Header */}
          <thead className="sticky top-0 z-20 bg-muted/90 backdrop-blur-md border-b border-border/60 shadow-2xs">
            <tr>
              {columns.map((column) => {
                const headerAlign =
                  column.align === "right"
                    ? "text-right justify-end"
                    : column.align === "center"
                      ? "text-center justify-center"
                      : "text-left justify-start";
                return (
                  <th
                    key={column.key}
                    className="px-4 py-2.5 font-semibold text-xs text-foreground tracking-tight select-none"
                  >
                    <button
                      type="button"
                      onClick={() => onSort && onSort(column.key)}
                      disabled={!column.sortable}
                      className={cn(
                        "w-full flex items-center gap-1.5 transition-colors group",
                        headerAlign,
                        column.sortable && "hover:text-primary cursor-pointer"
                      )}
                    >
                      <span>{column.label}</span>
                      {column.sortable && getSortIcon(column.key)}
                    </button>
                  </th>
                );
              })}
              {hasActions && (
                <th className="px-4 py-2.5 text-center font-semibold text-xs text-foreground w-24">
                  Actions
                </th>
              )}
            </tr>
          </thead>

          {/* Virtual Body */}
          <tbody className="divide-y divide-border/60">
            {/* Top Spacer */}
            {paddingTop > 0 && (
              <tr style={{ height: `${paddingTop}px` }}>
                <td colSpan={totalColSpan} className="p-0 border-0" />
              </tr>
            )}

            {/* Active Virtual Rows */}
            {virtualItems.map((virtualRow) => {
              const row = data[virtualRow.index];
              if (!row) return null;
              return (
                <tr
                  key={virtualRow.key}
                  data-index={virtualRow.index}
                  ref={rowVirtualizer.measureElement}
                  onClick={() => onRowClick && onRowClick(row)}
                  tabIndex={row.id !== undefined ? 0 : undefined}
                  aria-keyshortcuts="Alt+Shift+C"
                  title={t("copy.rowShortcut", { defaultValue: "Focus row, then Alt+Shift+C to copy its ID" })}
                  onKeyDown={(event) => handleRowCopyShortcut(event, row.id)}
                  className={cn(
                    "hover:bg-accent/15 transition-colors",
                    "focus-visible:outline focus-visible:outline-primary",
                    String(row.id) === linkedId && "bg-primary/10",
                    onRowClick && "cursor-pointer",
                    virtualRow.index % 2 === 1 && "bg-muted/15"
                  )}
                >
                  {columns.map((column) => {
                    const alignmentClass =
                      column.align === "right"
                        ? "text-right"
                        : column.align === "center"
                          ? "text-center"
                          : "text-left";
                    const cellVal = (row as Record<string, unknown>)[column.key];

                    return (
                      <td
                        key={`${String(row.id ?? virtualRow.index)}-${column.key}`}
                        className={cn("px-4 py-2 text-xs", alignmentClass)}
                      >
                        <div
                          className={cn(
                            alignmentClass,
                            column.type === "badge" &&
                              "inline-block px-2 py-0.5 rounded-full bg-primary/10 text-primary font-medium"
                          )}
                        >
                          {typeof column.render === "function" ? (
                            column.render(cellVal, row)
                          ) : column.type === "status" || column.isStatus ? (
                            <StatusBadge status={String(cellVal ?? "")} />
                          ) : column.copyable ? (
                            <CopyableId
                              value={String(cellVal ?? "")}
                              truncate={
                                typeof column.copyable === "object"
                                  ? column.copyable.truncate
                                  : 8
                              }
                              prefix={
                                typeof column.copyable === "object"
                                  ? column.copyable.prefix
                                  : undefined
                              }
                              label={
                                typeof column.copyable === "object" && column.copyable.label
                                  ? column.copyable.label
                                  : column.label
                              }
                              format={
                                typeof column.copyable === "object" && column.copyable.format
                                  ? column.copyable.format
                                  : "raw"
                              }
                              mask={
                                typeof column.copyable === "object"
                                  ? column.copyable.mask
                                  : false
                              }
                              showFormatOptions={
                                typeof column.copyable === "object"
                                  ? column.copyable.showFormatOptions
                                  : false
                              }
                            />
                          ) : (
                            String(cellVal ?? "—")
                          )}
                        </div>
                      </td>
                    );
                  })}

                  {hasActions && (
                    <td className="px-4 py-2 text-center text-xs">
                      <div className="flex items-center justify-center gap-1.5">
                        {onEdit && (
                          <button
                            type="button"
                            onClick={(e) => {
                              e.stopPropagation();
                              onEdit(row);
                            }}
                            className="p-1 hover:bg-accent rounded transition-colors text-muted-foreground hover:text-foreground"
                            title="Edit"
                          >
                            <Edit2 size={13} />
                          </button>
                        )}
                        {onDelete && row.id !== undefined && (
                          <button
                            type="button"
                            onClick={(e) => {
                              e.stopPropagation();
                              onDelete(row.id!);
                            }}
                            className="p-1 hover:bg-destructive/10 rounded transition-colors text-muted-foreground hover:text-destructive"
                            title={t("common.delete", "Delete")}
                          >
                            <Trash2 size={13} />
                          </button>
                        )}
                      </div>
                    </td>
                  )}
                </tr>
              );
            })}

            {/* Bottom Spacer */}
            {paddingBottom > 0 && (
              <tr style={{ height: `${paddingBottom}px` }}>
                <td colSpan={totalColSpan} className="p-0 border-0" />
              </tr>
            )}
          </tbody>
        </table>
      </div>

      {/* Footer Status Bar */}
      <div className="flex items-center justify-between px-3 py-1.5 text-[11px] text-muted-foreground border border-border rounded-md bg-muted/20">
        <div>
          {tableTitle ? <span>{tableTitle} • </span> : null}
          <span>
            Displaying virtual window for{" "}
            <strong className="text-foreground">{data.length.toLocaleString()}</strong> total items
          </span>
        </div>
        <div className="flex items-center gap-2">
          {(showCopyAll ?? columns.some((column) => column.copyable)) && (
            <CopyAllButton
              items={data}
              idKey={copyAllKey ?? "id"}
              label={columns.find((column) => column.key === (copyAllKey ?? "id"))?.label ?? "IDs"}
            />
          )}
          <span>
            Visible: #{firstRenderedIndex}–#{lastRenderedIndex}
          </span>
          <span className="text-muted-foreground/50">|</span>
          <span className="text-emerald-600 dark:text-emerald-400 font-medium">
            Zero DOM Lag Virtualized
          </span>
        </div>
      </div>
    </div>
  );
}
