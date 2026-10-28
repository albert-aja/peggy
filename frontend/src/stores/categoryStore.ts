import { create } from "zustand";
import { apiFetch } from "../lib/apiClient";
import type { ApiError } from "../lib/apiClient";

const getToken = (): string => localStorage.getItem("admin_token") || "";

export interface Category {
  id: string;
  name: string;
  type: "income" | "expense";
  sort_order: number;
  svg_path?: string;
}

type CategoryResponse = Category & { svgPath?: string; sortOrder?: number };
const fromApi = (value: CategoryResponse): Category => ({
  ...value, id: String(value.id),
  svg_path: value.svgPath ?? value.svg_path,
  sort_order: value.sortOrder ?? value.sort_order ?? 0,
});
const toApi = (value: Partial<Category>) => ({
  name: value.name, type: value.type, svgPath: value.svg_path, sortOrder: value.sort_order,
});

interface SortConfig {
  key: keyof Category;
  direction: "asc" | "desc";
}

interface CategoryState {
  categories: Category[];
  loading: boolean;
  error: string | null;
  sortConfig: SortConfig;
  fetchCategories: () => Promise<void>;
  createCategory: (category: Partial<Category>) => Promise<Category>;
  updateCategory: (
    id: string,
    category: Partial<Category>,
  ) => Promise<Category>;
  deleteCategory: (id: string) => Promise<void>;
  searchCategories: (query: string) => Category[];
  setSortConfig: (key: keyof Category) => void;
  getSortedCategories: () => Category[];
}

export const useCategoryStore = create<CategoryState>((set, get) => ({
  categories: [],
  loading: false,
  error: null,
  sortConfig: { key: "name", direction: "asc" },

  fetchCategories: async () => {
    set({ loading: true, error: null });
    try {
      const data = await apiFetch("/api/categories", { token: getToken() });
      set({
        categories: Array.isArray(data) ? (data as CategoryResponse[]).map(fromApi) : [],
        loading: false,
      });
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false });
      throw error;
    }
  },

  createCategory: async (category: Partial<Category>) => {
    set({ loading: true, error: null });
    try {
      const created = fromApi((await apiFetch("/api/categories", {
        method: "POST",
        token: getToken(),
        body: toApi(category),
      })) as CategoryResponse);
      set((state) => ({
        categories: [created, ...state.categories],
        loading: false,
      }));
      return created;
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false });
      throw error;
    }
  },

  updateCategory: async (id: string, category: Partial<Category>) => {
    set({ loading: true, error: null });
    try {
      const updated = fromApi((await apiFetch(`/api/categories/${id}`, {
        method: "PUT",
        token: getToken(),
        body: toApi(category),
      })) as CategoryResponse);
      set((state) => ({
        categories: state.categories.map((cat) =>
          cat.id === id ? updated : cat,
        ),
        loading: false,
      }));
      return updated;
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false });
      throw error;
    }
  },

  deleteCategory: async (id: string) => {
    set({ loading: true, error: null });
    try {
      await apiFetch(`/api/categories/${id}`, {
        method: "DELETE",
        token: getToken(),
      });
      set((state) => ({
        categories: state.categories.filter((cat) => cat.id !== id),
        loading: false,
      }));
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false });
      throw error;
    }
  },

  searchCategories: (query: string) => {
    const { categories } = get();
    if (!query) return categories;
    return categories.filter((cat) =>
      Object.values(cat).some((value) =>
        String(value).toLowerCase().includes(query.toLowerCase()),
      ),
    );
  },

  setSortConfig: (key: keyof Category) => {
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

  getSortedCategories: () => {
    const { categories, sortConfig } = get();
    return [...categories].sort((a, b) => {
      const aVal = a[sortConfig.key];
      const bVal = b[sortConfig.key];
      if (typeof aVal === "string") {
        return sortConfig.direction === "asc"
          ? aVal.localeCompare(bVal as string)
          : (bVal as string).localeCompare(aVal);
      }
      return sortConfig.direction === "asc"
        ? (aVal as number) - (bVal as number)
        : (bVal as number) - (aVal as number);
    });
  },
}));
