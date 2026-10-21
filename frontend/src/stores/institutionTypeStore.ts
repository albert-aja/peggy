import { create } from 'zustand'
import { apiFetch } from '../lib/apiClient'
import type { ApiError } from '../lib/apiClient'

const getToken = (): string => localStorage.getItem('admin_token') || ''

export interface InstitutionType {
  id: string
  name: string
  item_order: number
}

interface SortConfig {
  key: keyof InstitutionType
  direction: 'asc' | 'desc'
}

interface InstitutionTypeState {
  items: InstitutionType[]
  loading: boolean
  error: string | null
  sortConfig: SortConfig
  fetchItems: () => Promise<void>
  createItem: (item: Partial<InstitutionType>) => Promise<InstitutionType>
  updateItem: (id: string, item: Partial<InstitutionType>) => Promise<InstitutionType>
  deleteItem: (id: string) => Promise<void>
  reorderItems: (orderedIds: string[]) => Promise<void>
  searchItems: (query: string) => InstitutionType[]
  setSortConfig: (key: keyof InstitutionType) => void
  getSortedItems: () => InstitutionType[]
}

export const useInstitutionTypeStore = create<InstitutionTypeState>((set, get) => ({
  items: [],
  loading: false,
  error: null,
  sortConfig: { key: 'name', direction: 'asc' },

  fetchItems: async () => {
    set({ loading: true, error: null })
    try {
      const data = await apiFetch('/api/enums/institution-types', { token: getToken() })
      set({ items: Array.isArray(data) ? (data as InstitutionType[]) : [], loading: false })
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  createItem: async (item: Partial<InstitutionType>) => {
    set({ loading: true, error: null })
    try {
      const created = await apiFetch('/api/enums/institution-types', { method: 'POST', token: getToken(), body: item }) as InstitutionType
      set((state) => ({ items: [created, ...state.items], loading: false }))
      return created
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  updateItem: async (id: string, item: Partial<InstitutionType>) => {
    set({ loading: true, error: null })
    try {
      const updated = await apiFetch(`/api/enums/institution-types/${id}`, { method: 'PUT', token: getToken(), body: item }) as InstitutionType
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
      await apiFetch(`/api/enums/institution-types/${id}`, { method: 'DELETE', token: getToken() })
      set((state) => ({ items: state.items.filter((i) => i.id !== id), loading: false }))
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
          return apiFetch(`/api/enums/institution-types/${id}`, {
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
    const q = query.toLowerCase()
    return get().items.filter((i) => i.name.toLowerCase().includes(q))
  },

  setSortConfig: (key: keyof InstitutionType) => {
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
