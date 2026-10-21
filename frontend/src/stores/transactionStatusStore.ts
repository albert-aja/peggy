import { create } from 'zustand'
import { apiFetch } from '../lib/apiClient'
import type { ApiError } from '../lib/apiClient'

const getToken = (): string => localStorage.getItem('admin_token') || ''

export interface TransactionStatus {
  id: string
  name: string
}

interface SortConfig {
  key: keyof TransactionStatus
  direction: 'asc' | 'desc'
}

interface TransactionStatusState {
  items: TransactionStatus[]
  loading: boolean
  error: string | null
  sortConfig: SortConfig
  fetchItems: () => Promise<void>
  createItem: (item: Partial<TransactionStatus>) => Promise<TransactionStatus>
  updateItem: (id: string, item: Partial<TransactionStatus>) => Promise<TransactionStatus>
  deleteItem: (id: string) => Promise<void>
  searchItems: (query: string) => TransactionStatus[]
  setSortConfig: (key: keyof TransactionStatus) => void
  getSortedItems: () => TransactionStatus[]
}

export const useTransactionStatusStore = create<TransactionStatusState>((set, get) => ({
  items: [],
  loading: false,
  error: null,
  sortConfig: { key: 'name', direction: 'asc' },

  fetchItems: async () => {
    set({ loading: true, error: null })
    try {
      const data = await apiFetch('/api/enums/transaction-statuses', { token: getToken() })
      set({ items: Array.isArray(data) ? (data as TransactionStatus[]) : [], loading: false })
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  createItem: async (item: Partial<TransactionStatus>) => {
    set({ loading: true, error: null })
    try {
      const created = await apiFetch('/api/enums/transaction-statuses', { method: 'POST', token: getToken(), body: item }) as TransactionStatus
      set((state) => ({ items: [created, ...state.items], loading: false }))
      return created
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  updateItem: async (id: string, item: Partial<TransactionStatus>) => {
    set({ loading: true, error: null })
    try {
      const updated = await apiFetch(`/api/enums/transaction-statuses/${id}`, { method: 'PUT', token: getToken(), body: item }) as TransactionStatus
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
      await apiFetch(`/api/enums/transaction-statuses/${id}`, { method: 'DELETE', token: getToken() })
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

  setSortConfig: (key: keyof TransactionStatus) => {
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
