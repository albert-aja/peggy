import React from "react";
import { RotateCcw, Filter, Search, ArrowUpDown, BookmarkCheck, X } from "lucide-react";
import { cn } from "../lib/utils";

export interface TableStateIndicatorProps {
  isPreserved: boolean;
  search?: string;
  filters?: Record<string, unknown>;
  defaultFilters?: Record<string, unknown>;
  sortKey?: string;
  defaultSortKey?: string;
  sortDir?: "asc" | "desc";
  page?: number;
  pageSize?: number;
  onReset: () => void;
  onClearSearch?: () => void;
  onClearFilter?: (key: string) => void;
  className?: string;
}

export function TableStateIndicator({
  isPreserved,
  search = "",
  filters = {},
  defaultFilters = {},
  sortKey,
  defaultSortKey = "id",
  sortDir = "asc",
  page = 1,
  pageSize,
  onReset,
  onClearSearch,
  onClearFilter,
  className,
}: TableStateIndicatorProps) {
  if (!isPreserved) {
    return null;
  }

  // Filter out filters that match defaults or are "ALL"/empty
  const activeFilters = Object.entries(filters).filter(([key, value]) => {
    const defaultVal = defaultFilters[key];
    if (value === defaultVal) return false;
    if (value === "ALL" || value === "" || value === null || value === undefined) return false;
    return true;
  });

  const hasSearch = Boolean(search && search.trim().length > 0);
  const hasCustomSort = Boolean(sortKey && sortKey !== defaultSortKey);
  const hasCustomPage = Boolean(page && page > 1);

  return (
    <div
      role="status"
      aria-live="polite"
      className={cn(
        "flex flex-wrap items-center justify-between gap-2.5 px-3 py-2 bg-primary/5 border border-primary/20 rounded-lg text-xs animate-in fade-in duration-200",
        className
      )}
    >
      <div className="flex flex-wrap items-center gap-1.5">
        <span className="inline-flex items-center gap-1 font-semibold text-primary">
          <BookmarkCheck size={14} className="text-primary" />
          <span>Preserved State:</span>
        </span>

        {/* Search chip */}
        {hasSearch && (
          <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full bg-background border border-border text-foreground">
            <Search size={11} className="text-muted-foreground" />
            <span className="font-mono">"{search}"</span>
            {onClearSearch && (
              <button
                type="button"
                onClick={onClearSearch}
                className="hover:text-destructive transition-colors ml-0.5"
                title="Clear search filter"
                aria-label="Clear search"
              >
                <X size={11} />
              </button>
            )}
          </span>
        )}

        {/* Filter chips */}
        {activeFilters.map(([k, v]) => (
          <span
            key={k}
            className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full bg-background border border-border text-foreground"
          >
            <Filter size={11} className="text-muted-foreground" />
            <span className="capitalize">{k}:</span>
            <span className="font-medium">{String(v)}</span>
            {onClearFilter && (
              <button
                type="button"
                onClick={() => onClearFilter(k)}
                className="hover:text-destructive transition-colors ml-0.5"
                title={`Reset ${k} filter`}
                aria-label={`Reset ${k}`}
              >
                <X size={11} />
              </button>
            )}
          </span>
        ))}

        {/* Sort chip */}
        {hasCustomSort && (
          <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full bg-background border border-border text-foreground">
            <ArrowUpDown size={11} className="text-muted-foreground" />
            <span>Sort:</span>
            <span className="font-medium capitalize">{sortKey} ({sortDir.toUpperCase()})</span>
          </span>
        )}

        {/* Pagination offset chip */}
        {hasCustomPage && (
          <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full bg-background border border-border text-foreground font-mono">
            Page {page}{pageSize ? ` (size: ${pageSize})` : ""}
          </span>
        )}
      </div>

      <button
        type="button"
        onClick={onReset}
        className="inline-flex items-center gap-1 px-2.5 py-1 rounded-md bg-background hover:bg-destructive/10 text-muted-foreground hover:text-destructive border border-border hover:border-destructive/30 font-medium transition-colors"
        title="Reset all filters, search query, and pagination to default"
      >
        <RotateCcw size={12} />
        <span>Reset Table State</span>
      </button>
    </div>
  );
}
