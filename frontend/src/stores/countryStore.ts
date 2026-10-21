import { create } from "zustand";
import { apiFetch } from "../lib/apiClient";
import type { ApiError } from "../lib/apiClient";
import type { Currency } from "./currencyStore";

const getToken = (): string => localStorage.getItem("admin_token") || "";

export interface Country {
  id: string;
  iso2_code: string;
  iso3_code?: string;
  name: string;
  currency_id?: string;
  currency?: Currency;
}

interface SortConfig {
  key: keyof Country;
  direction: "asc" | "desc";
}

interface CountryState {
  items: Country[];
  loading: boolean;
  error: string | null;
  sortConfig: SortConfig;
  fetchItems: () => Promise<void>;
  createItem: (item: Partial<Country>) => Promise<Country>;
  updateItem: (id: string, item: Partial<Country>) => Promise<Country>;
  deleteItem: (id: string) => Promise<void>;
  searchItems: (query: string) => Country[];
  setSortConfig: (key: keyof Country) => void;
  getSortedItems: () => Country[];
}

export const useCountryStore = create<CountryState>((set, get) => ({
  items: [],
  loading: false,
  error: null,
  sortConfig: { key: "name", direction: "asc" },

  fetchItems: async () => {
    set({ loading: true, error: null });
    try {
      const data = await apiFetch("/api/countries", { token: getToken() });
      set({
        items: Array.isArray(data) ? (data as Country[]) : [],
        loading: false,
      });
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false });
      throw error;
    }
  },

  createItem: async (item: Partial<Country>) => {
    set({ loading: true, error: null });
    try {
      const created = (await apiFetch("/api/countries", {
        method: "POST",
        token: getToken(),
        body: item,
      })) as Country;
      set((state) => ({ items: [created, ...state.items], loading: false }));
      return created;
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false });
      throw error;
    }
  },

  updateItem: async (id: string, item: Partial<Country>) => {
    set({ loading: true, error: null });
    try {
      const updated = (await apiFetch(`/api/countries/${id}`, {
        method: "PUT",
        token: getToken(),
        body: item,
      })) as Country;
      set((state) => ({
        items: state.items.map((i) => (i.id === id ? updated : i)),
        loading: false,
      }));
      return updated;
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false });
      throw error;
    }
  },

  deleteItem: async (id: string) => {
    set({ loading: true, error: null });
    try {
      await apiFetch(`/api/countries/${id}`, {
        method: "DELETE",
        token: getToken(),
      });
      set((state) => ({
        items: state.items.filter((i) => i.id !== id),
        loading: false,
      }));
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false });
      throw error;
    }
  },

  searchItems: (query: string) => {
    const { items } = get();
    if (!query) return items;
    return items.filter((item) =>
      Object.values(item).some((value) =>
        String(value).toLowerCase().includes(query.toLowerCase()),
      ),
    );
  },

  setSortConfig: (key: keyof Country) => {
    set((state) => ({
      sortConfig: {
        key,
        direction:
          state.sortConfig.key === key && state.sortConfig.direction === "asc"
            ? "desc"
            : "asc",
      },
    }));
  },

  getSortedItems: () => {
    const { items, sortConfig } = get();
    const sorted = [...items].sort((a, b) => {
      const aVal = a[sortConfig.key];
      const bVal = b[sortConfig.key];
      if (aVal === undefined || bVal === undefined) return 0;
      if (typeof aVal === "string") {
        return sortConfig.direction === "asc"
          ? aVal.localeCompare(String(bVal))
          : String(bVal).localeCompare(aVal);
      }
      return sortConfig.direction === "asc"
        ? aVal < bVal
          ? -1
          : 1
        : aVal > bVal
          ? -1
          : 1;
    });
    return sorted;
  },
}));
