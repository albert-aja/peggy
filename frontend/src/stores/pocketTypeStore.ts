import { create } from 'zustand'
import { apiFetch } from '../lib/apiClient'
import type { ApiError } from '../lib/apiClient'

const getToken = (): string => localStorage.getItem('admin_token') || ''

export interface PocketType {
  id: string
  name: string
  description?: string
  icon?: string
  color?: string
}

interface SortConfig {
  key: keyof PocketType
  direction: 'asc' | 'desc'
}

interface PocketTypeState {
  items: PocketType[]
  loading: boolean
  error: string | null
  sortConfig: SortConfig
  fetchItems: () => Promise<void>
  createItem: (item: Partial<PocketType>) => Promise<PocketType>
  updateItem: (id: string, item: Partial<PocketType>) => Promise<PocketType>
  deleteItem: (id: string) => Promise<void>
  searchItems: (query: string) => PocketType[]
  setSortConfig: (key: keyof PocketType) => void
  getSortedItems: () => PocketType[]
}

export const usePocketTypeStore = create<PocketTypeState>((set, get) => ({
  items: [],
  loading: false,
  error: null,
  sortConfig: { key: 'name', direction: 'asc' },

  fetchItems: async () => {
    set({ loading: true, error: null })
    try {
      const data = await apiFetch('/api/pocket-types', { token: getToken() })
      set({ items: Array.isArray(data) ? (data as PocketType[]) : [], loading: false })
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  createItem: async (item: Partial<PocketType>) => {
    set({ loading: true, error: null })
    try {
      const created = await apiFetch('/api/pocket-types', { method: 'POST', token: getToken(), body: item }) as PocketType
      set((state) => ({ items: [created, ...state.items], loading: false }))
      return created
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  updateItem: async (id: string, item: Partial<PocketType>) => {
    set({ loading: true, error: null })
    try {
      const updated = await apiFetch(`/api/pocket-types/${id}`, { method: 'PUT', token: getToken(), body: item }) as PocketType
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
      await apiFetch(`/api/pocket-types/${id}`, { method: 'DELETE', token: getToken() })
      set((state) => ({
        items: state.items.filter((i) => i.id !== id),
        loading: false,
      }))
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  searchItems: (query: string) => {
    const { items } = get()
    if (!query) return items
    return items.filter((item) =>
      Object.values(item).some((value) =>
        String(value).toLowerCase().includes(query.toLowerCase())
      )
    )
  },

  setSortConfig: (key: keyof PocketType) => {
    set((state) => ({
      sortConfig: {
        key,
        direction: state.sortConfig.key === key && state.sortConfig.direction === 'asc' ? 'desc' : 'asc',
      },
    }))
  },

  getSortedItems: () => {
    const { items, sortConfig } = get()
    const sorted = [...items].sort((a, b) => {
      const aVal = a[sortConfig.key]
      const bVal = b[sortConfig.key]
      if (aVal === undefined || bVal === undefined) return 0
      if (typeof aVal === 'string') {
        return sortConfig.direction === 'asc' ? aVal.localeCompare(String(bVal)) : String(bVal).localeCompare(aVal)
      }
      return 0
    })
    return sorted
  },
}))
