import { create } from 'zustand'
import { apiFetch } from '../lib/apiClient'
import type { ApiError } from '../lib/apiClient'

const getToken = (): string => localStorage.getItem('admin_token') || ''

export interface RecurrenceType {
  id: string
  name: string
  item_order: number
  description?: string
  interval_days?: number
}

interface SortConfig {
  key: keyof RecurrenceType
  direction: 'asc' | 'desc'
}

interface RecurrenceTypeState {
  items: RecurrenceType[]
  loading: boolean
  error: string | null
  sortConfig: SortConfig
  fetchItems: () => Promise<void>
  createItem: (item: Partial<RecurrenceType>) => Promise<RecurrenceType>
  updateItem: (id: string, item: Partial<RecurrenceType>) => Promise<RecurrenceType>
  deleteItem: (id: string) => Promise<void>
  reorderItems: (orderedIds: string[]) => Promise<void>
  searchItems: (query: string) => RecurrenceType[]
  setSortConfig: (key: keyof RecurrenceType) => void
  getSortedItems: () => RecurrenceType[]
}

export const useRecurrenceTypeStore = create<RecurrenceTypeState>((set, get) => ({
  items: [],
  loading: false,
  error: null,
  sortConfig: { key: 'name', direction: 'asc' },

  fetchItems: async () => {
    set({ loading: true, error: null })
    try {
      const data = await apiFetch('/api/enums/recurrence-types', { token: getToken() })
      set({ items: Array.isArray(data) ? (data as RecurrenceType[]) : [], loading: false })
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  createItem: async (item: Partial<RecurrenceType>) => {
    set({ loading: true, error: null })
    try {
      const created = await apiFetch('/api/enums/recurrence-types', { method: 'POST', token: getToken(), body: item }) as RecurrenceType
      set((state) => ({ items: [created, ...state.items], loading: false }))
      return created
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  updateItem: async (id: string, item: Partial<RecurrenceType>) => {
    set({ loading: true, error: null })
    try {
      const updated = await apiFetch(`/api/enums/recurrence-types/${id}`, { method: 'PUT', token: getToken(), body: item }) as RecurrenceType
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
      await apiFetch(`/api/enums/recurrence-types/${id}`, { method: 'DELETE', token: getToken() })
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
          return apiFetch(`/api/enums/recurrence-types/${id}`, {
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

  setSortConfig: (key: keyof RecurrenceType) => {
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
      const numA = Number(aVal)
      const numB = Number(bVal)
      return sortConfig.direction === 'asc' ? (numA < numB ? -1 : 1) : (numA > numB ? -1 : 1)
    })
    return sorted
  },
}))
