/**
 * Utility for persisting table filter, sort, search, and pagination state in
 * browser session storage and URL query parameters.
 */

export interface PersistedTableState<TFilters = Record<string, unknown>> {
  search?: string;
  filters?: TFilters;
  sortKey?: string;
  sortDir?: "asc" | "desc";
  page?: number;
  pageSize?: number;
  scrollOffset?: number;
  scrollIndex?: number;
  timestamp?: number;
}

const STORAGE_PREFIX = "peggy_table_state_";

/**
 * Safely parse query parameters from both hash and search.
 * In a hash-routed SPA (e.g. `#/users?page=2&q=admin`), hash query params
 * take precedence over standard search parameters.
 */
export function getUrlQueryParams(): URLSearchParams {
  if (typeof window === "undefined") {
    return new URLSearchParams();
  }

  // 1. Check if hash contains query string e.g. `#/categories?q=food&page=2`
  const hash = window.location.hash || "";
  const hashQuestionIndex = hash.indexOf("?");
  if (hashQuestionIndex !== -1) {
    const hashQueryString = hash.slice(hashQuestionIndex + 1);
    return new URLSearchParams(hashQueryString);
  }

  // 2. Fall back to standard window.location.search
  return new URLSearchParams(window.location.search);
}

/**
 * Safely read stored table state from sessionStorage.
 */
export function getSessionTableState<TFilters = Record<string, unknown>>(
  tableId: string
): PersistedTableState<TFilters> | null {
  if (typeof window === "undefined" || !window.sessionStorage) {
    return null;
  }
  try {
    const raw = window.sessionStorage.getItem(`${STORAGE_PREFIX}${tableId}`);
    if (!raw) return null;
    return JSON.parse(raw) as PersistedTableState<TFilters>;
  } catch (_e) {
    return null;
  }
}

/**
 * Safely save table state into sessionStorage.
 */
export function setSessionTableState<TFilters = Record<string, unknown>>(
  tableId: string,
  state: PersistedTableState<TFilters>
): void {
  if (typeof window === "undefined" || !window.sessionStorage) {
    return;
  }
  try {
    const payload: PersistedTableState<TFilters> = {
      ...state,
      timestamp: Date.now(),
    };
    window.sessionStorage.setItem(
      `${STORAGE_PREFIX}${tableId}`,
      JSON.stringify(payload)
    );
  } catch (_e) {
    // Quota exceeded or private browsing restriction
  }
}

/**
 * Remove saved table state from sessionStorage.
 */
export function removeSessionTableState(tableId: string): void {
  if (typeof window === "undefined" || !window.sessionStorage) {
    return;
  }
  try {
    window.sessionStorage.removeItem(`${STORAGE_PREFIX}${tableId}`);
  } catch (_e) {
    // Ignore error
  }
}

/**
 * Updates the URL hash query parameters seamlessly using `history.replaceState`
 * without triggering full page reload.
 */
export function updateUrlQueryParams(
  paramsToUpdate: Record<string, string | number | undefined | null>,
  keysToRemove: string[] = []
): void {
  if (typeof window === "undefined" || !window.history?.replaceState) {
    return;
  }

  try {
    const currentParams = getUrlQueryParams();

    // Remove obsolete keys
    for (const key of keysToRemove) {
      currentParams.delete(key);
    }

    // Set or delete updated values
    for (const [key, value] of Object.entries(paramsToUpdate)) {
      if (value === undefined || value === null || value === "") {
        currentParams.delete(key);
      } else {
        currentParams.set(key, String(value));
      }
    }

    const currentHash = window.location.hash || "#/";
    const basePath = currentHash.split("?")[0] || "#/";
    const newQueryString = currentParams.toString();
    const newHash = newQueryString ? `${basePath}?${newQueryString}` : basePath;

    // Use replaceState to update URL query params cleanly without adding endless history steps
    window.history.replaceState(
      window.history.state,
      document.title,
      `${window.location.pathname}${window.location.search}${newHash}`
    );
  } catch (_e) {
    // Ignore history API errors in restrictive environments
  }
}

/**
 * Load merged initial state for a table:
 * 1. URL Query Parameters have highest priority (enables shareable links, bookmarking, and back button)
 * 2. Session Storage provides fallback when navigating back from detail records
 * 3. Default values as base
 */
export function loadMergedTableState<TFilters extends Record<string, unknown>>(
  tableId: string,
  defaults: {
    search?: string;
    filters?: TFilters;
    sortKey?: string;
    sortDir?: "asc" | "desc";
    page?: number;
    pageSize?: number;
    scrollOffset?: number;
    scrollIndex?: number;
  }
): {
  search: string;
  filters: TFilters;
  sortKey: string;
  sortDir: "asc" | "desc";
  page: number;
  pageSize: number;
  scrollOffset: number;
  scrollIndex: number;
  isRestored: boolean;
} {
  const session = getSessionTableState<TFilters>(tableId);
  const urlParams = getUrlQueryParams();

  let isRestored = false;

  // 1. Search Query
  const urlSearch = urlParams.get("q") ?? urlParams.get("search");
  let search = defaults.search ?? "";
  if (urlSearch !== null && urlSearch !== undefined) {
    search = urlSearch;
    isRestored = isRestored || search !== (defaults.search ?? "");
  } else if (session?.search !== undefined) {
    search = session.search;
    isRestored = isRestored || search !== (defaults.search ?? "");
  }

  // 2. Sort config
  const urlSortKey = urlParams.get("sort") ?? urlParams.get("sortKey");
  const urlSortDir = (urlParams.get("dir") ?? urlParams.get("sortDir")) as
    | "asc"
    | "desc"
    | null;
  let sortKey = defaults.sortKey ?? "";
  let sortDir: "asc" | "desc" = defaults.sortDir ?? "asc";

  if (urlSortKey) {
    sortKey = urlSortKey;
    if (urlSortDir === "asc" || urlSortDir === "desc") {
      sortDir = urlSortDir;
    }
    isRestored = isRestored || sortKey !== (defaults.sortKey ?? "");
  } else if (session?.sortKey) {
    sortKey = session.sortKey;
    if (session.sortDir) sortDir = session.sortDir;
    isRestored = isRestored || sortKey !== (defaults.sortKey ?? "");
  }

  // 3. Page & Page Size
  const urlPage = urlParams.get("page");
  const urlPageSize = urlParams.get("pageSize") ?? urlParams.get("size");
  let page = defaults.page ?? 1;
  let pageSize = defaults.pageSize ?? 10;

  if (urlPage && !isNaN(Number(urlPage))) {
    page = Math.max(1, parseInt(urlPage, 10));
    isRestored = isRestored || page !== (defaults.page ?? 1);
  } else if (session?.page && !isNaN(Number(session.page))) {
    page = Math.max(1, Number(session.page));
    isRestored = isRestored || page !== (defaults.page ?? 1);
  }

  if (urlPageSize && !isNaN(Number(urlPageSize))) {
    pageSize = Math.max(1, parseInt(urlPageSize, 10));
    isRestored = isRestored || pageSize !== (defaults.pageSize ?? 10);
  } else if (session?.pageSize && !isNaN(Number(session.pageSize))) {
    pageSize = Math.max(1, Number(session.pageSize));
    isRestored = isRestored || pageSize !== (defaults.pageSize ?? 10);
  }

  // 4. Filters
  const defaultFilters = (defaults.filters ?? {}) as TFilters;
  const mergedFilters: Record<string, unknown> = { ...defaultFilters };

  // Overlay session filters first
  if (session?.filters) {
    for (const [k, v] of Object.entries(session.filters)) {
      if (v !== undefined) {
        mergedFilters[k] = v;
        if (v !== defaultFilters[k]) {
          isRestored = true;
        }
      }
    }
  }

  // Overlay URL params for filter keys
  for (const key of Object.keys(defaultFilters)) {
    const valFromUrl = urlParams.get(key);
    if (valFromUrl !== null && valFromUrl !== undefined) {
      // Boolean parsing if default is boolean
      if (typeof defaultFilters[key] === "boolean") {
        mergedFilters[key] = valFromUrl === "true";
      } else if (typeof defaultFilters[key] === "number") {
        mergedFilters[key] = isNaN(Number(valFromUrl))
          ? defaultFilters[key]
          : Number(valFromUrl);
      } else {
        mergedFilters[key] = valFromUrl;
      }
      if (mergedFilters[key] !== defaultFilters[key]) {
        isRestored = true;
      }
    }
  }

  // 5. Scroll offsets (for virtual tables)
  const urlScroll = urlParams.get("scroll") ?? urlParams.get("offset");
  const urlScrollIndex = urlParams.get("scrollIndex") ?? urlParams.get("row");
  let scrollOffset = defaults.scrollOffset ?? 0;
  let scrollIndex = defaults.scrollIndex ?? 0;

  if (urlScroll && !isNaN(Number(urlScroll))) {
    scrollOffset = Math.max(0, parseInt(urlScroll, 10));
    isRestored = isRestored || scrollOffset > 0;
  } else if (session?.scrollOffset && !isNaN(Number(session.scrollOffset))) {
    scrollOffset = Math.max(0, Number(session.scrollOffset));
    isRestored = isRestored || scrollOffset > 0;
  }

  if (urlScrollIndex && !isNaN(Number(urlScrollIndex))) {
    scrollIndex = Math.max(0, parseInt(urlScrollIndex, 10));
  } else if (session?.scrollIndex && !isNaN(Number(session.scrollIndex))) {
    scrollIndex = Math.max(0, Number(session.scrollIndex));
  }

  return {
    search,
    filters: mergedFilters as TFilters,
    sortKey,
    sortDir,
    page,
    pageSize,
    scrollOffset,
    scrollIndex,
    isRestored,
  };
}
