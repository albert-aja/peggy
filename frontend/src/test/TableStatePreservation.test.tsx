import { describe, it, expect, beforeEach, afterEach, vi } from "vitest";
import { render, screen, fireEvent, act, renderHook } from "@testing-library/react";
import React from "react";
import {
  getSessionTableState,
  setSessionTableState,
  removeSessionTableState,
  getUrlQueryParams,
  updateUrlQueryParams,
  loadMergedTableState,
} from "../lib/tableStateStorage";
import { useTableState } from "../hooks/useTableState";
import { TableStateIndicator } from "../components/TableStateIndicator";
import { DataTable, type Column } from "../components/DataTable";

describe("Table Filter, Sort & Pagination State Preservation", () => {
  beforeEach(() => {
    window.sessionStorage.clear();
    window.location.hash = "#/test-table";
    window.history.replaceState(null, "", "/#/test-table");
    vi.useFakeTimers();
  });

  afterEach(() => {
    vi.useRealTimers();
    window.sessionStorage.clear();
  });

  describe("tableStateStorage engine", () => {
    it("persists and reads table state in sessionStorage", () => {
      const state = {
        search: "test query",
        filters: { status: "PENDING", category: "INS" },
        sortKey: "name",
        sortDir: "asc" as const,
        page: 3,
        pageSize: 25,
        scrollOffset: 350,
      };

      setSessionTableState("test_table", state);
      const retrieved = getSessionTableState("test_table");

      expect(retrieved).not.toBeNull();
      expect(retrieved?.search).toBe("test query");
      expect(retrieved?.filters).toEqual({ status: "PENDING", category: "INS" });
      expect(retrieved?.sortKey).toBe("name");
      expect(retrieved?.sortDir).toBe("asc");
      expect(retrieved?.page).toBe(3);
      expect(retrieved?.pageSize).toBe(25);
      expect(retrieved?.scrollOffset).toBe(350);
      expect(retrieved?.timestamp).toBeTypeOf("number");
    });

    it("clears persisted state from sessionStorage", () => {
      setSessionTableState("test_table", { search: "hello" });
      expect(getSessionTableState("test_table")).not.toBeNull();

      removeSessionTableState("test_table");
      expect(getSessionTableState("test_table")).toBeNull();
    });

    it("updates URL query parameters seamlessly in hash routing", () => {
      window.location.hash = "#/categories";
      updateUrlQueryParams({ q: "groceries", page: 2, sort: "name", dir: "asc" });

      const params = getUrlQueryParams();
      expect(params.get("q")).toBe("groceries");
      expect(params.get("page")).toBe("2");
      expect(params.get("sort")).toBe("name");
      expect(params.get("dir")).toBe("asc");

      // Clean up key
      updateUrlQueryParams({}, ["page", "dir"]);
      const updatedParams = getUrlQueryParams();
      expect(updatedParams.get("page")).toBeNull();
      expect(updatedParams.get("dir")).toBeNull();
      expect(updatedParams.get("q")).toBe("groceries");
    });

    it("prioritizes URL query parameters over session storage and defaults", () => {
      // 1. Session storage has page 4 and search 'from-session'
      setSessionTableState("my_table", {
        search: "from-session",
        page: 4,
        sortKey: "amount",
      });

      // 2. URL has search 'from-url' and page 2
      window.location.hash = "#/my_table?q=from-url&page=2";

      const merged = loadMergedTableState("my_table", {
        search: "default-search",
        page: 1,
        sortKey: "id",
      });

      // URL wins for search & page; session wins for sortKey
      expect(merged.search).toBe("from-url");
      expect(merged.page).toBe(2);
      expect(merged.sortKey).toBe("amount");
      expect(merged.isRestored).toBe(true);
    });

    it("falls back to session storage when URL parameters are not set", () => {
      setSessionTableState("fallback_table", {
        search: "saved-search",
        filters: { status: "FROZEN" },
        page: 3,
        pageSize: 50,
      });

      window.location.hash = "#/fallback_table";

      const merged = loadMergedTableState("fallback_table", {
        search: "",
        filters: { status: "ALL" },
        page: 1,
        pageSize: 10,
      });

      expect(merged.search).toBe("saved-search");
      expect(merged.filters.status).toBe("FROZEN");
      expect(merged.page).toBe(3);
      expect(merged.pageSize).toBe(50);
      expect(merged.isRestored).toBe(true);
    });
  });

  describe("useTableState hook", () => {
    it("initializes with default values and updates reactive state", () => {
      const { result } = renderHook(() =>
        useTableState({
          tableId: "hook_table_1",
          defaultSearch: "",
          defaultFilters: { status: "ALL" },
          defaultSort: { key: "id", direction: "asc" },
          defaultPage: 1,
          defaultPageSize: 10,
        })
      );

      expect(result.current.search).toBe("");
      expect(result.current.filters).toEqual({ status: "ALL" });
      expect(result.current.page).toBe(1);
      expect(result.current.pageSize).toBe(10);
      expect(result.current.isPreserved).toBe(false);

      act(() => {
        result.current.setSearch("salary");
        result.current.setFilter("status", "APPROVED");
        result.current.onSort("amount");
        result.current.setPage(2);
      });

      expect(result.current.search).toBe("salary");
      expect(result.current.filters.status).toBe("APPROVED");
      expect(result.current.sortConfig).toEqual({ key: "amount", direction: "asc" });
      expect(result.current.page).toBe(2);
      expect(result.current.isPreserved).toBe(true);

      // Advance timers for debounce
      act(() => {
        vi.advanceTimersByTime(200);
      });

      // Verify saved in session storage
      const savedSession = getSessionTableState("hook_table_1");
      expect(savedSession?.search).toBe("salary");
      expect(savedSession?.filters).toEqual({ status: "APPROVED" });
      expect(savedSession?.sortKey).toBe("amount");
      expect(savedSession?.page).toBe(2);

      // Verify reset clears everything back to defaults
      act(() => {
        result.current.resetTableState();
      });

      expect(result.current.search).toBe("");
      expect(result.current.filters.status).toBe("ALL");
      expect(result.current.sortConfig).toEqual({ key: "id", direction: "asc" });
      expect(result.current.page).toBe(1);
      expect(result.current.isPreserved).toBe(false);
      expect(getSessionTableState("hook_table_1")).toBeNull();
    });
  });

  describe("TableStateIndicator component", () => {
    it("renders chips for active preserved search, filter, sort, and pagination offset", () => {
      const onReset = vi.fn();
      const onClearSearch = vi.fn();
      const onClearFilter = vi.fn();

      const { rerender } = render(
        <TableStateIndicator
          isPreserved={false}
          onReset={onReset}
        />
      );

      // Hidden when not preserved
      expect(screen.queryByRole("status")).toBeNull();

      // Renders with preserved chips
      rerender(
        <TableStateIndicator
          isPreserved={true}
          search="rent"
          filters={{ status: "FROZEN", category: "EXPENSE" }}
          defaultFilters={{ status: "ALL", category: "ALL" }}
          sortKey="created_at"
          defaultSortKey="id"
          sortDir="desc"
          page={3}
          pageSize={25}
          onReset={onReset}
          onClearSearch={onClearSearch}
          onClearFilter={onClearFilter}
        />
      );

      expect(screen.getByRole("status")).toBeInTheDocument();
      expect(screen.getByText(/Preserved State:/i)).toBeInTheDocument();
      expect(screen.getByText(/"rent"/i)).toBeInTheDocument();
      expect(screen.getByText(/FROZEN/i)).toBeInTheDocument();
      expect(screen.getByText(/EXPENSE/i)).toBeInTheDocument();
      expect(screen.getByText(/Sort:/i)).toBeInTheDocument();
      expect(screen.getByText(/created_at \(DESC\)/i)).toBeInTheDocument();
      expect(screen.getByText(/Page 3 \(size: 25\)/i)).toBeInTheDocument();

      // Reset button triggers callback
      const resetBtn = screen.getByRole("button", { name: /Reset Table State/i });
      fireEvent.click(resetBtn);
      expect(onReset).toHaveBeenCalledTimes(1);

      // Clear search button triggers callback
      const clearSearchBtn = screen.getByRole("button", { name: /Clear search/i });
      fireEvent.click(clearSearchBtn);
      expect(onClearSearch).toHaveBeenCalledTimes(1);
    });
  });

  describe("DataTable state preservation integration", () => {
    interface TestItem {
      id: number;
      name: string;
      category: string;
    }

    const testColumns: Column<TestItem>[] = [
      { key: "id", label: "ID", sortable: true },
      { key: "name", label: "Name", sortable: true },
      { key: "category", label: "Category" },
    ];

    const generateItems = (count: number): TestItem[] =>
      Array.from({ length: count }, (_, i) => ({
        id: i + 1,
        name: `Item #${i + 1}`,
        category: i % 2 === 0 ? "Income" : "Expense",
      }));

    it("preserves pagination page across data re-renders instead of resetting to page 1", () => {
      const items = generateItems(30);

      const Wrapper = () => {
        const [data, setData] = React.useState(items);
        const { tableStateProps } = useTableState({
          tableId: "datatable_preservation_test",
          defaultPageSize: 10,
        });

        return (
          <div>
            <button
              onClick={() => setData([...generateItems(30)])}
              data-testid="refetch-btn"
            >
              Refetch
            </button>
            <DataTable
              columns={testColumns}
              data={data}
              {...tableStateProps}
            />
          </div>
        );
      };

      render(<Wrapper />);

      // Initially on page 1
      expect(screen.getByText("Item #1")).toBeInTheDocument();

      // Click Next Page button
      const nextBtn = screen.getByTitle(/(nextPage|Next page)/i);
      fireEvent.click(nextBtn);

      // Now on page 2: Items 11-20
      expect(screen.getByText("Item #11")).toBeInTheDocument();
      expect(screen.queryByText("Item #1")).toBeNull();

      // Simulate record update / data refetch
      const refetchBtn = screen.getByTestId("refetch-btn");
      fireEvent.click(refetchBtn);

      // Crucial: page 2 is STILL preserved! Not reset to page 1!
      expect(screen.getByText("Item #11")).toBeInTheDocument();
      expect(screen.queryByText("Item #1")).toBeNull();
    });

    it("restores user position from URL query parameters on initial mount", () => {
      // Simulate user opening table URL with ?page=2
      window.location.hash = "#/test-table?page=2";

      const TestHarness = () => {
        const { tableStateProps } = useTableState({
          tableId: "url_restore_test",
          defaultPageSize: 10,
        });

        return (
          <DataTable
            columns={testColumns}
            data={generateItems(25)}
            {...tableStateProps}
          />
        );
      };

      render(<TestHarness />);

      // Directly renders page 2 without re-filtering
      expect(screen.getByText("Item #11")).toBeInTheDocument();
      expect(screen.queryByText("Item #1")).toBeNull();
    });
  });
});
