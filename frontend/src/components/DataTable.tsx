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
}: DataTableProps<T>) {
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState(defaultPageSize);
  const linkedId = new URLSearchParams(window.location.search).get("id");
  const linkedIndex = data.findIndex((row) => row.id !== undefined && String(row.id) === linkedId);

  // Reset to page 1 whenever data or pageSize changes
  useEffect(() => {
    setPage(linkedIndex >= 0 ? Math.floor(linkedIndex / pageSize) + 1 : 1);
  }, [data.length, pageSize, linkedIndex]);

  const totalPages = Math.max(1, Math.ceil(data.length / pageSize));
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
    <div className="border border-border rounded-lg overflow-hidden">
      <div className="overflow-x-auto">
        <table className="w-full">
          {/* Header */}
          <thead className="bg-muted border-b border-border">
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
                  <th key={column.key} className={`px-6 py-3 ${headerAlign}`} style={column.align === 'center' ? {textAlign: 'center'} : {}}>
                    <button
                      onClick={() => onSort && onSort(column.key)}
                      className={`w-full flex ${column.align === 'center' ? 'justify-center' : column.align === 'right' ? 'justify-end' : 'justify-start'} items-center gap-2 font-semibold text-sm text-foreground hover:text-primary transition-colors`}
                      style={column.align === 'center' ? {justifyContent: 'center'} : {}}
                      disabled={!column.sortable}
                    >
                      {column.label}
                      {column.sortable && getSortIcon(column.key)}
                    </button>
                  </th>
                );
              })}
              <th className="px-6 py-3 text-center font-semibold text-sm">
                Actions
              </th>
            </tr>
          </thead>

          {/* Body */}
          <tbody>
            {pagedData.map((row, idx) => (
              <tr
                key={row.id ?? idx}
                tabIndex={row.id !== undefined ? 0 : undefined}
                aria-keyshortcuts="Alt+Shift+C"
                onKeyDown={(event) => handleRowCopyShortcut(event, row.id)}
                title={t("copy.rowShortcut", { defaultValue: "Focus row, then Alt+Shift+C to copy its ID" })}
                className={cn(
                  "border-b border-border hover:bg-accent/5 transition-colors focus-visible:outline focus-visible:outline-primary",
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
                      className={`px-6 py-3 ${alignmentClass}`}
                    >
                      <div
                        className={cn(
                          "text-sm",
                          alignmentClass,
                          column.type === "badge" &&
                            "inline-block px-2 py-1 rounded-full bg-primary/10 text-primary",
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
                <td className="px-6 py-3">
                  <div className="flex items-center justify-center gap-2">
                    {onEdit && (
                      <button
                        onClick={() => onEdit(row)}
                        className="p-2 hover:bg-accent rounded-md transition-colors text-muted-foreground hover:text-foreground"
                        title="Edit"
                      >
                        <Edit2 size={16} />
                      </button>
                    )}
                    {onDelete && row.id !== undefined && (
                      <button
                        onClick={() => onDelete(row.id!)}
                        className="p-2 hover:bg-destructive/10 rounded-md transition-colors text-muted-foreground hover:text-destructive"
                        title={t('common.delete')}
                      >
                        <Trash2 size={16} />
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
      <div className="flex items-center justify-between px-6 py-3 border-t border-border bg-muted/30 text-sm text-muted-foreground">
        <div className="flex items-center gap-3">
          <div className="flex items-center gap-2">
            <span>{t('common.rowsPerPage')}</span>
            <select
              value={pageSize}
              onChange={(e) => setPageSize(Number(e.target.value))}
              className="border border-border rounded px-2 py-1 bg-background text-foreground text-sm focus:outline-none focus:ring-1 focus:ring-primary"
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
        <div className="flex items-center gap-3">
          <span>
            {(page - 1) * pageSize + 1}–{Math.min(page * pageSize, data.length)}{" "}
            of {data.length}
          </span>
          <div className="flex items-center gap-1">
            <button
              onClick={() => setPage((p) => Math.max(1, p - 1))}
              disabled={page === 1}
              className="p-1 rounded hover:bg-accent disabled:opacity-40 disabled:cursor-not-allowed transition-colors"
              title={t('common.previousPage')}
            >
              <ChevronLeft size={16} />
            </button>
            <button
              onClick={() => setPage((p) => Math.min(totalPages, p + 1))}
              disabled={page === totalPages}
              className="p-1 rounded hover:bg-accent disabled:opacity-40 disabled:cursor-not-allowed transition-colors"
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
