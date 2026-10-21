import { create } from 'zustand'
import { apiFetch } from '../lib/apiClient'
import type { ApiError } from '../lib/apiClient'

const getToken = (): string => localStorage.getItem('admin_token') || ''

export interface Translation {
  id: string
  entity_type: string
  entity_id: string
  field: string
  language_code: string
  value: string
}

export interface BulkUpsertItem {
  entity_type: string
  entity_id: string
  field: string
  language_code: string
  value: string
}

interface TranslationState {
  items: Translation[]
  loading: boolean
  error: string | null
  fetchItems: (entityType?: string) => Promise<void>
  bulkUpsert: (items: BulkUpsertItem[]) => Promise<void>
  deleteById: (id: string) => Promise<void>
}

export const useTranslationStore = create<TranslationState>((set) => ({
  items: [],
  loading: false,
  error: null,

  fetchItems: async (entityType?: string) => {
    set({ loading: true, error: null })
    try {
      const qs = entityType ? `?entity_type=${encodeURIComponent(entityType)}` : ''
      const data = await apiFetch(`/api/translations${qs}`, { token: getToken() })
      set({ items: Array.isArray(data) ? (data as Translation[]) : [], loading: false })
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  bulkUpsert: async (items: BulkUpsertItem[]) => {
    set({ loading: true, error: null })
    try {
      await apiFetch('/api/translations/bulk-upsert', {
        method: 'POST',
        token: getToken(),
        body: { items },
      })
      set({ loading: false })
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },

  deleteById: async (id: string) => {
    set({ loading: true, error: null })
    try {
      await apiFetch(`/api/translations/${id}`, { method: 'DELETE', token: getToken() })
      set((state) => ({ items: state.items.filter((i) => i.id !== id), loading: false }))
    } catch (error) {
      set({ error: (error as ApiError).message, loading: false })
      throw error
    }
  },
}))
