import { create } from 'zustand'
import { apiFetch } from '../lib/apiClient'
import type { ApiError } from '../lib/apiClient'

const getToken = (): string => localStorage.getItem('admin_token') || ''

export interface TransactionType {
  id: string
  name: string
  item_order: number
}

interface SortConfig {
  key: keyof TransactionType
  direction: 'asc' | 'desc'
}

interface TransactionTypeState {
  items: TransactionType[]
  loading: boolean
  error: string | null
  sortConfig: SortConfig
  fetchItems: () => Promise<void>
  createItem: (item: Partial<TransactionType>) => Promise<TransactionType>
  updateItem: (id: string, item: Partial<TransactionType>) => Promise<TransactionType>
  deleteItem: (id: string) => Promise<void>
  reorderItems: (orderedIds: string[]) => Promise<void>
  searchItems: (query: string) => TransactionType[]
  setSortConfig: (key: keyof TransactionType) => void
  getSortedItems: () => TransactionType[]
}

export const useTransactionTypeStore = create<TransactionTypeState>((set, get) => ({
  items: [],
  loading: false,
  error: null,
  sortConfig: { key: 'name', direction: 'asc' },

  fetchItems: async () => {
    set({ loading: true, error: null })
    try {
      const data = await apiFetch('/api/enums/transaction-types', { token: getToken() })
      set({ items: Array.isArray(data) ? (data as TransactionType[]) : [], loading: false })
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  createItem: async (item: Partial<TransactionType>) => {
    set({ loading: true, error: null })
    try {
      const created = await apiFetch('/api/enums/transaction-types', { method: 'POST', token: getToken(), body: item }) as TransactionType
      set((state) => ({ items: [created, ...state.items], loading: false }))
      return created
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  updateItem: async (id: string, item: Partial<TransactionType>) => {
    set({ loading: true, error: null })
    try {
      const updated = await apiFetch(`/api/enums/transaction-types/${id}`, { method: 'PUT', token: getToken(), body: item }) as TransactionType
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
      await apiFetch(`/api/enums/transaction-types/${id}`, { method: 'DELETE', token: getToken() })
      set((state) => ({
        items: state.items.filter((i) => i.id !== id),
        loading: false,
      }))
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  reorderItems: async (orderedIds: string[]) => {
    set({ loading: true, error: null })
    try {
      const { items } = get()
      await Promise.all(
        orderedIds.map((id, index) => {
          const item = items.find((i) => i.id === id)
          if (!item) return Promise.resolve()
          return apiFetch(`/api/enums/transaction-types/${id}`, {
            method: 'PUT',
            token: getToken(),
            body: { name: item.name, item_order: index + 1 },
          })
        })
      )
      set((state) => ({
        items: state.items.map((item) => {
          const newOrder = orderedIds.indexOf(item.id)
          return newOrder !== -1 ? { ...item, item_order: newOrder + 1 } : item
        }),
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

  setSortConfig: (key: keyof TransactionType) => {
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
      const aNum = aVal as number
      const bNum = bVal as number
      return sortConfig.direction === 'asc' ? (aNum < bNum ? -1 : 1) : (aNum > bNum ? -1 : 1)
    })
    return sorted
  },
}))
