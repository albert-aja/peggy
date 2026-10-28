import { create } from "zustand";
import { apiFetch } from "../lib/apiClient";
import type { ApiError } from "../lib/apiClient";

const getToken = (): string => localStorage.getItem("admin_token") || "";

export interface Institution {
  id: string;
  name: string;
  code?: string;
  description?: string;
  icon_logo?: string;
  institution_type_id?: string;
  type?: string;
  itemOrder?: number;
}

export interface InstitutionPayload {
  name: string;
  code: string;
  type: string;
  itemOrder: number;
  iconLogo: string;
}
type InstitutionResponse = Institution & { iconLogo?: string };
const fromApi = (value: InstitutionResponse): Institution => ({
  ...value, id: String(value.id), icon_logo: value.iconLogo ?? value.icon_logo,
  institution_type_id: value.institution_type_id ?? value.type,
});

interface SortConfig {
  key: keyof Institution;
  direction: "asc" | "desc";
}

interface InstitutionState {
  items: Institution[];
  loading: boolean;
  error: string | null;
  sortConfig: SortConfig;
  fetchItems: () => Promise<void>;
  createItem: (data: InstitutionPayload) => Promise<Institution>;
  updateItem: (id: string, data: InstitutionPayload) => Promise<Institution>;
  deleteItem: (id: string) => Promise<void>;
  searchItems: (query: string) => Institution[];
  setSortConfig: (key: string) => void;
  getSortedItems: () => Institution[];
}

export const useInstitutionStore = create<InstitutionState>((set, get) => ({
  items: [],
  loading: false,
  error: null,
  sortConfig: { key: "name", direction: "asc" },

  fetchItems: async () => {
    set({ loading: true, error: null });
    try {
      const data = await apiFetch("/api/institutions", { token: getToken() });
      set({
        items: Array.isArray(data) ? (data as InstitutionResponse[]).map(fromApi) : [],
        loading: false,
      });
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false });
      throw error;
    }
  },

  createItem: async (data: InstitutionPayload) => {
    set({ loading: true, error: null });
    try {
      const created = fromApi((await apiFetch("/api/institutions", {
        method: "POST",
        token: getToken(),
        body: data,
      })) as InstitutionResponse);
      set((state) => ({ items: [created, ...state.items], loading: false }));
      return created;
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false });
      throw error;
    }
  },

  updateItem: async (id: string, data: InstitutionPayload) => {
    set({ loading: true, error: null });
    try {
      const updated = fromApi((await apiFetch(`/api/institutions/${id}`, {
        method: "PUT",
        token: getToken(),
        body: data,
      })) as InstitutionResponse);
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
      await apiFetch(`/api/institutions/${id}`, {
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

  setSortConfig: (key: string) => {
    set((state) => ({
      sortConfig: {
        key: key as keyof Institution,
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
        ? String(aVal) < String(bVal)
          ? -1
          : 1
        : String(aVal) > String(bVal)
          ? -1
          : 1;
    });
    return sorted;
  },
}));
