import { create } from 'zustand'
import { apiFetch } from '../lib/apiClient'
import type { ApiError } from '../lib/apiClient'

const getToken = (): string => localStorage.getItem('admin_token') || ''

export interface Subcategory {
  id: string
  user_id?: string
  name: string
  category_id: string
  is_essential: boolean
}

interface SortConfig {
  key: keyof Subcategory
  direction: 'asc' | 'desc'
}

interface SubcategoryState {
  items: Subcategory[]
  loading: boolean
  error: string | null
  sortConfig: SortConfig
  fetchItems: () => Promise<void>
  createItem: (item: Partial<Subcategory>) => Promise<Subcategory>
  updateItem: (id: string, item: Partial<Subcategory>) => Promise<Subcategory>
  deleteItem: (id: string) => Promise<void>
  searchItems: (query: string) => Subcategory[]
  setSortConfig: (key: keyof Subcategory) => void
  getSortedItems: () => Subcategory[]
}

export const useSubcategoryStore = create<SubcategoryState>((set, get) => ({
  items: [],
  loading: false,
  error: null,
  sortConfig: { key: 'name', direction: 'asc' },

  fetchItems: async () => {
    set({ loading: true, error: null })
    try {
      const data = await apiFetch('/api/subcategories', { token: getToken() })
      set({ items: Array.isArray(data) ? (data as Subcategory[]) : [], loading: false })
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  createItem: async (item: Partial<Subcategory>) => {
    set({ loading: true, error: null })
    try {
      const created = await apiFetch('/api/subcategories', { method: 'POST', token: getToken(), body: item }) as Subcategory
      set((state) => ({ items: [created, ...state.items], loading: false }))
      return created
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  updateItem: async (id: string, item: Partial<Subcategory>) => {
    set({ loading: true, error: null })
    try {
      const updated = await apiFetch(`/api/subcategories/${id}`, { method: 'PUT', token: getToken(), body: item }) as Subcategory
      set((state) => ({
        items: state.items.map((i) => i.id === id ? updated : i),
        loading: false,
      }))
      return updated
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  deleteItem: async (id: string) => {
    set({ loading: true, error: null })
    try {
      await apiFetch(`/api/subcategories/${id}`, { method: 'DELETE', token: getToken() })
      set((state) => ({ items: state.items.filter((i) => i.id !== id), loading: false }))
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  searchItems: (query: string) => {
    const q = query.toLowerCase()
    return get().items.filter((i) => i.name.toLowerCase().includes(q))
  },

  setSortConfig: (key: keyof Subcategory) => {
    const { sortConfig } = get()
    set({
      sortConfig: {
        key,
        direction: sortConfig.key === key && sortConfig.direction === 'asc' ? 'desc' : 'asc',
      },
    })
  },

  getSortedItems: () => {
    const { items, sortConfig } = get()
    return [...items].sort((a, b) => {
      const aVal = String(a[sortConfig.key] ?? '')
      const bVal = String(b[sortConfig.key] ?? '')
      return sortConfig.direction === 'asc' ? aVal.localeCompare(bVal) : bVal.localeCompare(aVal)
    })
  },
}))
