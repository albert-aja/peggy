import { create } from 'zustand'
import { apiFetch } from '../lib/apiClient'
import type { ApiError } from '../lib/apiClient'

const getToken = (): string => localStorage.getItem('admin_token') || ''

export interface NotificationStatus {
  id: string
  name: string
}

interface SortConfig {
  key: keyof NotificationStatus
  direction: 'asc' | 'desc'
}

interface NotificationStatusState {
  items: NotificationStatus[]
  loading: boolean
  error: string | null
  sortConfig: SortConfig
  fetchItems: () => Promise<void>
  createItem: (item: Partial<NotificationStatus>) => Promise<NotificationStatus>
  updateItem: (id: string, item: Partial<NotificationStatus>) => Promise<NotificationStatus>
  deleteItem: (id: string) => Promise<void>
  searchItems: (query: string) => NotificationStatus[]
  setSortConfig: (key: keyof NotificationStatus) => void
  getSortedItems: () => NotificationStatus[]
}

export const useNotificationStatusStore = create<NotificationStatusState>((set, get) => ({
  items: [],
  loading: false,
  error: null,
  sortConfig: { key: 'name', direction: 'asc' },

  fetchItems: async () => {
    set({ loading: true, error: null })
    try {
      const data = await apiFetch('/api/enums/notification-statuses', { token: getToken() })
      set({ items: Array.isArray(data) ? (data as NotificationStatus[]) : [], loading: false })
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  createItem: async (item: Partial<NotificationStatus>) => {
    set({ loading: true, error: null })
    try {
      const created = await apiFetch('/api/enums/notification-statuses', { method: 'POST', token: getToken(), body: item }) as NotificationStatus
      set((state) => ({ items: [created, ...state.items], loading: false }))
      return created
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  updateItem: async (id: string, item: Partial<NotificationStatus>) => {
    set({ loading: true, error: null })
    try {
      const updated = await apiFetch(`/api/enums/notification-statuses/${id}`, { method: 'PUT', token: getToken(), body: item }) as NotificationStatus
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
      await apiFetch(`/api/enums/notification-statuses/${id}`, { method: 'DELETE', token: getToken() })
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

  setSortConfig: (key: keyof NotificationStatus) => {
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
