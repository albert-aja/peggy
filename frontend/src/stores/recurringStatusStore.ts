import { create } from 'zustand'
import { apiFetch } from '../lib/apiClient'
import type { ApiError } from '../lib/apiClient'

const getToken = (): string => localStorage.getItem('admin_token') || ''

export interface RecurringStatus {
  id: string
  name: string
}

interface SortConfig {
  key: keyof RecurringStatus
  direction: 'asc' | 'desc'
}

interface RecurringStatusState {
  items: RecurringStatus[]
  loading: boolean
  error: string | null
  sortConfig: SortConfig
  fetchItems: () => Promise<void>
  createItem: (item: Partial<RecurringStatus>) => Promise<RecurringStatus>
  updateItem: (id: string, item: Partial<RecurringStatus>) => Promise<RecurringStatus>
  deleteItem: (id: string) => Promise<void>
  searchItems: (query: string) => RecurringStatus[]
  setSortConfig: (key: keyof RecurringStatus) => void
  getSortedItems: () => RecurringStatus[]
}

export const useRecurringStatusStore = create<RecurringStatusState>((set, get) => ({
  items: [],
  loading: false,
  error: null,
  sortConfig: { key: 'name', direction: 'asc' },

  fetchItems: async () => {
    set({ loading: true, error: null })
    try {
      const data = await apiFetch('/api/enums/recurring-statuses', { token: getToken() })
      set({ items: Array.isArray(data) ? (data as RecurringStatus[]) : [], loading: false })
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  createItem: async (item: Partial<RecurringStatus>) => {
    set({ loading: true, error: null })
    try {
      const created = await apiFetch('/api/enums/recurring-statuses', { method: 'POST', token: getToken(), body: item }) as RecurringStatus
      set((state) => ({ items: [created, ...state.items], loading: false }))
      return created
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  updateItem: async (id: string, item: Partial<RecurringStatus>) => {
    set({ loading: true, error: null })
    try {
      const updated = await apiFetch(`/api/enums/recurring-statuses/${id}`, { method: 'PUT', token: getToken(), body: item }) as RecurringStatus
      set((state) => ({ items: state.items.map((i) => i.id === id ? updated : i), loading: false }))
      return updated
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  deleteItem: async (id: string) => {
    set({ loading: true, error: null })
    try {
      await apiFetch(`/api/enums/recurring-statuses/${id}`, { method: 'DELETE', token: getToken() })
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

  setSortConfig: (key: keyof RecurringStatus) => {
    const { sortConfig } = get()
    set({ sortConfig: { key, direction: sortConfig.key === key && sortConfig.direction === 'asc' ? 'desc' : 'asc' } })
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
