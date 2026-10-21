import { create } from 'zustand'
import axios from 'axios'

interface ApiState {
  data: unknown
  loading: boolean
  error: string | null
  fetchData: (endpoint: string) => Promise<unknown>
  postData: (endpoint: string, payload: unknown) => Promise<unknown>
  clearData: () => void
}

export const useApiStore = create<ApiState>((set) => ({
  data: null,
  loading: false,
  error: null,

  fetchData: async (endpoint: string) => {
    set({ loading: true, error: null })
    try {
      const response = await axios.get<unknown>(endpoint)
      set({ data: response.data, loading: false })
      return response.data
    } catch (error) {
      set({ error: (error as Error).message, loading: false })
      throw error
    }
  },

  postData: async (endpoint: string, payload: unknown) => {
    set({ loading: true, error: null })
    try {
      const response = await axios.post<unknown>(endpoint, payload)
      set({ data: response.data, loading: false })
      return response.data
    } catch (error) {
      set({ error: (error as Error).message, loading: false })
      throw error
    }
  },

  clearData: () => set({ data: null, error: null }),
}))
