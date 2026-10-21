import { create } from 'zustand'
import { apiFetch } from '../lib/apiClient'
import type { ApiError } from '../lib/apiClient'

const getToken = (): string => localStorage.getItem('admin_token') || ''

export interface EnumGroup {
  id: string
  name: string
  entity_type: string
  description: string
}

interface SortConfig {
  key: keyof EnumGroup
  direction: 'asc' | 'desc'
}

interface EnumGroupState {
  items: EnumGroup[]
  loading: boolean
  error: string | null
  sortConfig: SortConfig
  fetchItems: () => Promise<void>
  createItem: (item: Partial<EnumGroup>) => Promise<EnumGroup>
  updateItem: (id: string, item: Partial<EnumGroup>) => Promise<EnumGroup>
  deleteItem: (id: string) => Promise<void>
  searchItems: (query: string) => EnumGroup[]
  setSortConfig: (key: keyof EnumGroup) => void
  getSortedItems: () => EnumGroup[]
}

export const useEnumGroupStore = create<EnumGroupState>((set, get) => ({
  items: [],
  loading: false,
  error: null,
  sortConfig: { key: 'name', direction: 'asc' },

  fetchItems: async () => {
    set({ loading: true, error: null })
    try {
      const data = await apiFetch('/api/enums/enum-groups', { token: getToken() })
      set({ items: Array.isArray(data) ? (data as EnumGroup[]) : [], loading: false })
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  createItem: async (item: Partial<EnumGroup>) => {
    set({ loading: true, error: null })
    try {
      const created = await apiFetch('/api/enums/enum-groups', {
        method: 'POST',
        token: getToken(),
        body: item,
      }) as EnumGroup
      set((state) => ({ items: [created, ...state.items], loading: false }))
      return created
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  updateItem: async (id: string, item: Partial<EnumGroup>) => {
    set({ loading: true, error: null })
    try {
      const updated = await apiFetch(`/api/enums/enum-groups/${id}`, {
        method: 'PUT',
        token: getToken(),
        body: item,
      }) as EnumGroup
      set((state) => ({
        items: state.items.map((i) => (i.id === id ? updated : i)),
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
      await apiFetch(`/api/enums/enum-groups/${id}`, { method: 'DELETE', token: getToken() })
      set((state) => ({ items: state.items.filter((i) => i.id !== id), loading: false }))
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  searchItems: (query: string) => {
    const q = query.toLowerCase()
    return get().items.filter(
      (i) =>
        i.name.toLowerCase().includes(q) ||
        i.entity_type.toLowerCase().includes(q) ||
        (i.description ?? '').toLowerCase().includes(q),
    )
  },

  setSortConfig: (key: keyof EnumGroup) => {
    set((state) => ({
      sortConfig: {
        key,
        direction:
          state.sortConfig.key === key && state.sortConfig.direction === 'asc' ? 'desc' : 'asc',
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
