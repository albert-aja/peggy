import { useState, useEffect, useRef, useCallback, useMemo } from "react";
import {
  loadMergedTableState,
  setSessionTableState,
  removeSessionTableState,
  updateUrlQueryParams,
  type PersistedTableState,
} from "../lib/tableStateStorage";
import type { SortConfig } from "../components/DataTable";

export interface UseTableStateOptions<TFilters extends Record<string, unknown>> {
  tableId: string;
  defaultSearch?: string;
  defaultFilters?: TFilters;
  defaultSort?: SortConfig;
  defaultPage?: number;
  defaultPageSize?: number;
  defaultScrollOffset?: number;
  syncToUrl?: boolean;
  syncToSession?: boolean;
  debounceMs?: number;
}

export function useTableState<TFilters extends Record<string, unknown>>({
  tableId,
  defaultSearch = "",
  defaultFilters = {} as TFilters,
  defaultSort = { key: "id", direction: "asc" },
  defaultPage = 1,
  defaultPageSize = 10,
  defaultScrollOffset = 0,
  syncToUrl = true,
  syncToSession = true,
  debounceMs = 150,
}: UseTableStateOptions<TFilters>) {
  // Load initial state merged from URL query params, sessionStorage, and defaults
  const initial = useMemo(() => {
    return loadMergedTableState<TFilters>(tableId, {
      search: defaultSearch,
      filters: defaultFilters,
      sortKey: defaultSort.key,
      sortDir: defaultSort.direction,
      page: defaultPage,
      pageSize: defaultPageSize,
      scrollOffset: defaultScrollOffset,
    });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [tableId]);

  const [search, setSearchState] = useState<string>(initial.search);
  const [filters, setFiltersState] = useState<TFilters>(initial.filters);
  const [sortConfig, setSortConfigState] = useState<SortConfig>({
    key: initial.sortKey || defaultSort.key,
    direction: initial.sortDir || defaultSort.direction,
  });
  const [page, setPageState] = useState<number>(initial.page);
  const [pageSize, setPageSizeState] = useState<number>(initial.pageSize);
  const [scrollOffset, setScrollOffsetState] = useState<number>(initial.scrollOffset);

  // Sync ref to avoid stale closures in effects
  const debounceTimerRef = useRef<ReturnType<typeof setTimeout> | null>(null);
  const isFirstMountRef = useRef(true);

  // Determine if state is preserved/modified from defaults
  const isPreserved = useMemo(() => {
    if (search.trim() !== defaultSearch.trim()) return true;
    if (page !== defaultPage && page > 1) return true;
    if (pageSize !== defaultPageSize) return true;
    if (
      sortConfig.key !== defaultSort.key ||
      sortConfig.direction !== defaultSort.direction
    ) {
      return true;
    }
    for (const key of Object.keys(defaultFilters)) {
      if (filters[key] !== defaultFilters[key]) {
        return true;
      }
    }
    return false;
  }, [search, defaultSearch, page, defaultPage, pageSize, defaultPageSize, sortConfig, defaultSort, filters, defaultFilters]);

  // Compute active filter count
  const activeFilterCount = useMemo(() => {
    let count = 0;
    if (search.trim()) count++;
    if (page > 1) count++;
    if (sortConfig.key !== defaultSort.key || sortConfig.direction !== defaultSort.direction) count++;
    for (const key of Object.keys(defaultFilters)) {
      if (filters[key] !== defaultFilters[key] && filters[key] !== "ALL" && filters[key] !== "") {
        count++;
      }
    }
    return count;
  }, [search, page, sortConfig, defaultSort, filters, defaultFilters]);

  // Sync state to Session Storage and URL
  const persistState = useCallback(
    (
      currentSearch: string,
      currentFilters: TFilters,
      currentSort: SortConfig,
      currentPage: number,
      currentPageSize: number,
      currentScroll: number
    ) => {
      // 1. Session storage
      if (syncToSession) {
        setSessionTableState<TFilters>(tableId, {
          search: currentSearch,
          filters: currentFilters,
          sortKey: currentSort.key,
          sortDir: currentSort.direction,
          page: currentPage,
          pageSize: currentPageSize,
          scrollOffset: currentScroll,
        });
      }

      // 2. URL query parameters
      if (syncToUrl) {
        const urlParams: Record<string, string | number | undefined | null> = {
          q: currentSearch.trim() ? currentSearch.trim() : undefined,
          sort: currentSort.key !== defaultSort.key ? currentSort.key : undefined,
          dir: currentSort.direction !== defaultSort.direction ? currentSort.direction : undefined,
          page: currentPage > 1 ? currentPage : undefined,
          pageSize: currentPageSize !== defaultPageSize ? currentPageSize : undefined,
          scroll: currentScroll > 0 ? currentScroll : undefined,
        };

        // Add filter keys
        for (const [key, value] of Object.entries(currentFilters)) {
          if (value !== defaultFilters[key] && value !== undefined && value !== null) {
            urlParams[key] = String(value);
          } else {
            urlParams[key] = undefined;
          }
        }

        updateUrlQueryParams(urlParams);
      }
    },
    [tableId, syncToSession, syncToUrl, defaultSort, defaultPageSize, defaultFilters]
  );

  // Trigger debounced persistence on state change
  useEffect(() => {
    if (isFirstMountRef.current) {
      isFirstMountRef.current = false;
      // Persist initial state if it was loaded from session/URL
      persistState(search, filters, sortConfig, page, pageSize, scrollOffset);
      return;
    }

    if (debounceTimerRef.current) {
      clearTimeout(debounceTimerRef.current);
    }

    debounceTimerRef.current = setTimeout(() => {
      persistState(search, filters, sortConfig, page, pageSize, scrollOffset);
    }, debounceMs);

    return () => {
      if (debounceTimerRef.current) {
        clearTimeout(debounceTimerRef.current);
      }
    };
  }, [search, filters, sortConfig, page, pageSize, scrollOffset, debounceMs, persistState]);

  // Setters with auto-page reset for search and filters
  const setSearch = useCallback((newSearch: string, resetPage = true) => {
    setSearchState(newSearch);
    if (resetPage) {
      setPageState(1);
    }
  }, []);

  const setFilter = useCallback(
    <K extends keyof TFilters>(key: K, value: TFilters[K], resetPage = true) => {
      setFiltersState((prev) => ({
        ...prev,
        [key]: value,
      }));
      if (resetPage) {
        setPageState(1);
      }
    },
    []
  );

  const setFilters = useCallback(
    (
      updater: Partial<TFilters> | ((prev: TFilters) => TFilters),
      resetPage = true
    ) => {
      setFiltersState((prev) => {
        const next = typeof updater === "function" ? updater(prev) : { ...prev, ...updater };
        return next;
      });
      if (resetPage) {
        setPageState(1);
      }
    },
    []
  );

  const onSort = useCallback((columnKey: string) => {
    setSortConfigState((prev) => {
      if (prev.key === columnKey) {
        return {
          key: columnKey,
          direction: prev.direction === "asc" ? "desc" : "asc",
        };
      }
      return {
        key: columnKey,
        direction: "asc",
      };
    });
  }, []);

  const setPage = useCallback((newPageOrUpdater: number | ((prev: number) => number)) => {
    setPageState(newPageOrUpdater);
  }, []);

  const setPageSize = useCallback((newPageSize: number) => {
    setPageSizeState(newPageSize);
    setPageState(1);
  }, []);

  const setScrollOffset = useCallback((offset: number) => {
    setScrollOffsetState(offset);
  }, []);

  const resetTableState = useCallback(() => {
    setSearchState(defaultSearch);
    setFiltersState(defaultFilters);
    setSortConfigState(defaultSort);
    setPageState(defaultPage);
    setPageSizeState(defaultPageSize);
    setScrollOffsetState(defaultScrollOffset);

    // Clear session storage and clean up URL query params
    removeSessionTableState(tableId);

    const keysToRemove = [
      "q",
      "search",
      "sort",
      "dir",
      "sortKey",
      "sortDir",
      "page",
      "pageSize",
      "size",
      "scroll",
      "offset",
      ...Object.keys(defaultFilters),
    ];
    updateUrlQueryParams({}, keysToRemove);
  }, [tableId, defaultSearch, defaultFilters, defaultSort, defaultPage, defaultPageSize, defaultScrollOffset]);

  // Bundle props directly consumable by <DataTable />
  const tableStateProps = useMemo(
    () => ({
      sortConfig,
      onSort,
      page,
      pageSize,
      onPageChange: setPage,
      onPageSizeChange: setPageSize,
    }),
    [sortConfig, onSort, page, pageSize, setPage, setPageSize]
  );

  return {
    search,
    setSearch,
    filters,
    setFilter,
    setFilters,
    sortConfig,
    setSortConfig: setSortConfigState,
    onSort,
    page,
    setPage,
    pageSize,
    setPageSize,
    scrollOffset,
    setScrollOffset,
    isPreserved,
    activeFilterCount,
    resetTableState,
    tableStateProps,
  };
}
