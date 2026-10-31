import {
  Edit2,
  Trash2,
  ChevronUp,
  ChevronDown,
  ChevronLeft,
  ChevronRight,
} from "lucide-react";
import { useState, useEffect, type ReactNode } from "react";
import { useTranslation } from 'react-i18next';
import { cn } from "../lib/utils";
import { StatusBadge } from "./StatusBadge";
import { CopyableId, CopyAllButton, handleRowCopyShortcut, type CopyFormat } from "./CopyButton";

import {
  getUrlQueryParams,
  loadMergedTableState,
  setSessionTableState,
  updateUrlQueryParams,
} from "../lib/tableStateStorage";

export type CopyableColumnConfig =
  | boolean
  | {
      truncate?: number;
      prefix?: string;
      label?: string;
      format?: CopyFormat;
      mask?: boolean;
      showFormatOptions?: boolean;
    };

export interface Column<T = Record<string, unknown>> {
  key: string;
  label: string;
  sortable?: boolean;
  type?: "status" | "badge" | string;
  isStatus?: boolean;
  copyable?: CopyableColumnConfig;
  align?: "left" | "center" | "right";
  render?: (value: unknown, row: T) => ReactNode;
}

export interface SortConfig {
  key: string;
  direction: "asc" | "desc";
}

const PAGE_SIZE_OPTIONS = [10, 25, 50, 100];

interface DataTableProps<T extends { id?: string | number }> {
  columns: Column<T>[];
  data: T[];
  onEdit?: (row: T) => void;
  onDelete?: (id: string | number) => void;
  sortConfig?: SortConfig;
  onSort?: (key: string) => void;
  isLoading?: boolean;
  defaultPageSize?: number;
  showCopyAll?: boolean;
  copyAllKey?: keyof T;
  page?: number;
  pageSize?: number;
  onPageChange?: (page: number) => void;
  onPageSizeChange?: (pageSize: number) => void;
  tableId?: string;
  storageKey?: string;
}

export function DataTable<T extends { id?: string | number }>({
  columns,
  data,
  onEdit,
  onDelete,
  sortConfig,
  onSort,
  isLoading = false,
  defaultPageSize = 10,
  showCopyAll,
  copyAllKey,
  page: controlledPage,
  pageSize: controlledPageSize,
  onPageChange,
  onPageSizeChange,
  tableId,
  storageKey,
}: DataTableProps<T>) {
  const activeKey = tableId || storageKey;

  // Initial state from storage/URL if activeKey provided
  const initialState = activeKey
    ? loadMergedTableState(activeKey, { page: 1, pageSize: defaultPageSize })
    : { page: 1, pageSize: defaultPageSize };

  const [internalPage, setInternalPage] = useState(initialState.page);
  const [internalPageSize, setInternalPageSize] = useState(initialState.pageSize);

  const isPageControlled = controlledPage !== undefined && typeof onPageChange === "function";
  const isPageSizeControlled = controlledPageSize !== undefined && typeof onPageSizeChange === "function";

  const page = isPageControlled ? controlledPage : internalPage;
  const pageSize = isPageSizeControlled ? controlledPageSize : internalPageSize;

  const setPage = (newPageOrUpdater: number | ((prev: number) => number)) => {
    const nextVal = typeof newPageOrUpdater === "function" ? newPageOrUpdater(page) : newPageOrUpdater;
    if (isPageControlled) {
      onPageChange(nextVal);
    } else {
      setInternalPage(nextVal);
      if (activeKey) {
        setSessionTableState(activeKey, { page: nextVal, pageSize });
        updateUrlQueryParams({ page: nextVal > 1 ? nextVal : undefined });
      }
    }
  };

  const setPageSize = (newPageSize: number) => {
    if (isPageSizeControlled) {
      onPageSizeChange(newPageSize);
    } else {
      setInternalPageSize(newPageSize);
      setInternalPage(1);
      if (activeKey) {
        setSessionTableState(activeKey, { page: 1, pageSize: newPageSize });
        updateUrlQueryParams({
          pageSize: newPageSize !== defaultPageSize ? newPageSize : undefined,
          page: undefined,
        });
      }
    }
  };

  const linkedId = getUrlQueryParams().get("id") ?? (typeof window !== "undefined" ? new URLSearchParams(window.location.search).get("id") : null);
  const linkedIndex = data.findIndex((row) => row.id !== undefined && String(row.id) === linkedId);

  const totalPages = Math.max(1, Math.ceil(data.length / pageSize));

  // Only adjust page if linkedIndex is present or page is out of bounds (> totalPages)
  useEffect(() => {
    if (linkedIndex >= 0) {
      const targetPage = Math.floor(linkedIndex / pageSize) + 1;
      setPage(targetPage);
    } else if (page > totalPages && data.length > 0) {
      setPage(totalPages);
    }
  }, [data.length, pageSize, linkedIndex, totalPages]);

  const pagedData = data.slice((page - 1) * pageSize, page * pageSize);

  const getSortIcon = (columnKey: string) => {
    if (sortConfig?.key !== columnKey) {
      return <ChevronUp size={16} className="text-muted-foreground" />;
    }
    return sortConfig.direction === "asc" ? (
      <ChevronUp size={16} />
    ) : (
      <ChevronDown size={16} />
    );
  };

  const { t } = useTranslation();
  if (isLoading) {
    return (
      <div className="flex items-center justify-center py-8">
        <div className="text-muted-foreground">{t('common.loading')}</div>
      </div>
    );
  }

  if (data.length === 0) {
    return (
      <div className="flex items-center justify-center py-8">
        <div className="text-muted-foreground">{t('common.noDataFound')}</div>
      </div>
    );
  }

  return (
    <div className="rounded-xl border border-border/60 overflow-hidden bg-card shadow-2xs">
      <div className="overflow-x-auto">
        <table className="w-full">
          {/* Header */}
          <thead className="bg-muted/40 border-b border-border/60">
            <tr>
              {columns.map((column) => {
                const headerAlign =
                  column.align === "right"
                    ? "text-right"
                    : column.align === "center"
                      ? "text-center"
                      : "text-left";
                const justifyClass =
                  column.align === "right"
                    ? "justify-end"
                    : column.align === "center"
                      ? "justify-center"
                      : "justify-start";
                return (
                  <th key={column.key} className={`px-5 py-3 ${headerAlign}`} style={column.align === 'center' ? {textAlign: 'center'} : {}}>
                    <button
                      onClick={() => onSort && onSort(column.key)}
                      className={`w-full flex ${column.align === 'center' ? 'justify-center' : column.align === 'right' ? 'justify-end' : 'justify-start'} items-center gap-1.5 font-semibold text-xs text-muted-foreground hover:text-foreground transition-colors uppercase tracking-wider`}
                      style={column.align === 'center' ? {justifyContent: 'center'} : {}}
                      disabled={!column.sortable}
                    >
                      <span>{column.label}</span>
                      {column.sortable && getSortIcon(column.key)}
                    </button>
                  </th>
                );
              })}
              <th className="px-5 py-3 text-center font-semibold text-xs text-muted-foreground uppercase tracking-wider">
                Actions
              </th>
            </tr>
          </thead>

          {/* Body */}
          <tbody className="divide-y divide-border/40">
            {pagedData.map((row, idx) => (
              <tr
                key={row.id ?? idx}
                tabIndex={row.id !== undefined ? 0 : undefined}
                aria-keyshortcuts="Alt+Shift+C"
                onKeyDown={(event) => handleRowCopyShortcut(event, row.id)}
                title={t("copy.rowShortcut", { defaultValue: "Focus row, then Alt+Shift+C to copy its ID" })}
                className={cn(
                  "hover:bg-muted/30 transition-colors focus-visible:outline focus-visible:outline-primary",
                  String(row.id) === linkedId && "bg-primary/10",
                )}
              >
                {columns.map((column) => {
                  const alignmentClass =
                    column.align === "right"
                      ? "text-right"
                      : column.align === "center"
                        ? "text-center"
                        : "text-left";
                  return (
                    <td
                      key={`${String(row.id)}-${column.key}`}
                      className={`px-5 py-3 ${alignmentClass}`}
                    >
                      <div
                        className={cn(
                          "text-sm",
                          alignmentClass,
                          column.type === "badge" &&
                            "inline-block px-2.5 py-0.5 rounded-full bg-primary/10 text-primary text-xs font-medium",
                        )}
                      >
                        {typeof column.render === "function" ? (
                          column.render(
                            (row as Record<string, unknown>)[column.key],
                            row,
                          )
                        ) : column.type === "status" || column.isStatus ? (
                          <StatusBadge
                            status={String(
                              (row as Record<string, unknown>)[column.key] ?? "",
                            )}
                          />
                        ) : column.copyable ? (
                          <CopyableId
                            value={String(
                              (row as Record<string, unknown>)[column.key] ?? "",
                            )}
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
                          String(
                            (row as Record<string, unknown>)[column.key] ??
                              "",
                          )
                        )}
                      </div>
                    </td>
                  );
                })}
                <td className="px-5 py-3">
                  <div className="flex items-center justify-center gap-1.5">
                    {onEdit && (
                      <button
                        onClick={() => onEdit(row)}
                        className="p-1.5 hover:bg-primary/10 hover:text-primary rounded-lg transition-colors text-muted-foreground cursor-pointer"
                        title="Edit"
                      >
                        <Edit2 size={15} />
                      </button>
                    )}
                    {onDelete && row.id !== undefined && (
                      <button
                        onClick={() => onDelete(row.id!)}
                        className="p-1.5 hover:bg-destructive/10 hover:text-destructive rounded-lg transition-colors text-muted-foreground cursor-pointer"
                        title={t('common.delete')}
                      >
                        <Trash2 size={15} />
                      </button>
                    )}
                  </div>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {/* Pagination footer */}
      <div className="flex items-center justify-between px-5 py-3 border-t border-border/60 bg-muted/20 text-xs text-muted-foreground">
        <div className="flex items-center gap-3">
          <div className="flex items-center gap-1.5">
            <span>{t('common.rowsPerPage')}</span>
            <select
              value={pageSize}
              onChange={(e) => setPageSize(Number(e.target.value))}
              className="border border-border/70 rounded-md px-2 py-1 bg-background/80 text-foreground text-xs focus:outline-none focus:ring-1 focus:ring-primary shadow-2xs"
            >
              {PAGE_SIZE_OPTIONS.map((size) => (
                <option key={size} value={size}>
                  {size}
                </option>
              ))}
            </select>
          </div>

          {/* Copy All Action if configured or any copyable column exists */}
          {(showCopyAll ?? columns.some((c) => c.copyable)) && (
            <CopyAllButton
              items={pagedData}
              idKey={
                copyAllKey ?? "id"
              }
              label={columns.find((c) => c.key === (copyAllKey ?? "id"))?.label ?? "IDs"}
            />
          )}
        </div>
        <div className="flex items-center gap-3 font-medium">
          <span>
            {(page - 1) * pageSize + 1}–{Math.min(page * pageSize, data.length)}{" "}
            of {data.length}
          </span>
          <div className="flex items-center gap-1">
            <button
              onClick={() => setPage((p) => Math.max(1, p - 1))}
              disabled={page === 1}
              className="p-1 rounded-md hover:bg-accent disabled:opacity-30 disabled:pointer-events-none transition-colors cursor-pointer"
              title={t('common.previousPage')}
            >
              <ChevronLeft size={16} />
            </button>
            <button
              onClick={() => setPage((p) => Math.min(totalPages, p + 1))}
              disabled={page === totalPages}
              className="p-1 rounded-md hover:bg-accent disabled:opacity-30 disabled:pointer-events-none transition-colors cursor-pointer"
              title={t('common.nextPage')}
            >
              <ChevronRight size={16} />
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}
