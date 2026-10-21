import { create } from 'zustand'
import { apiFetch } from '../lib/apiClient'
import type { ApiError } from '../lib/apiClient'

const getToken = (): string => localStorage.getItem('admin_token') || ''

export interface Merchant {
  id: string
  name: string
  description?: string
  icon_logo?: string
}

interface SortConfig {
  key: keyof Merchant
  direction: 'asc' | 'desc'
}

interface MerchantState {
  items: Merchant[]
  loading: boolean
  error: string | null
  sortConfig: SortConfig
  fetchItems: () => Promise<void>
  createItem: (item: Partial<Merchant>) => Promise<Merchant>
  updateItem: (id: string, item: Partial<Merchant>) => Promise<Merchant>
  deleteItem: (id: string) => Promise<void>
  searchItems: (query: string) => Merchant[]
  setSortConfig: (key: keyof Merchant) => void
  getSortedItems: () => Merchant[]
}

export const useMerchantStore = create<MerchantState>((set, get) => ({
  items: [],
  loading: false,
  error: null,
  sortConfig: { key: 'name', direction: 'asc' },

  fetchItems: async () => {
    set({ loading: true, error: null })
    try {
      const data = await apiFetch('/api/merchants', { token: getToken() })
      set({ items: Array.isArray(data) ? (data as Merchant[]) : [], loading: false })
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  createItem: async (item: Partial<Merchant>) => {
    set({ loading: true, error: null })
    try {
      const created = await apiFetch('/api/merchants', { method: 'POST', token: getToken(), body: item }) as Merchant
      set((state) => ({ items: [created, ...state.items], loading: false }))
      return created
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  updateItem: async (id: string, item: Partial<Merchant>) => {
    set({ loading: true, error: null })
    try {
      const updated = await apiFetch(`/api/merchants/${id}`, { method: 'PUT', token: getToken(), body: item }) as Merchant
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
      await apiFetch(`/api/merchants/${id}`, { method: 'DELETE', token: getToken() })
      set((state) => ({ items: state.items.filter((i) => i.id !== id), loading: false }))
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  searchItems: (query: string) => {
    const q = query.toLowerCase()
    return get().items.filter((i) =>
      i.name.toLowerCase().includes(q) ||
      (i.description?.toLowerCase().includes(q) ?? false)
    )
  },

  setSortConfig: (key: keyof Merchant) => {
    set((state) => ({
      sortConfig: {
        key,
        direction: state.sortConfig.key === key && state.sortConfig.direction === 'asc' ? 'desc' : 'asc',
      },
    }))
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
