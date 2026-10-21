import { create } from 'zustand'
import { apiFetch } from '../lib/apiClient'

const TOKEN_KEY = 'admin_token'

function isTokenExpired(token: string): boolean {
  try {
    const payload = JSON.parse(atob(token.split('.')[1]))
    return typeof payload.exp === 'number' && payload.exp * 1000 < Date.now()
  } catch {
    return true
  }
}

export interface Admin {
  id: string
  username: string
  role: string
}

interface LoginResponse {
  token: string
  admin: Admin
}

interface AuthState {
  token: string | null
  admin: Admin | null
  loading: boolean
  init: () => void
  signIn: (username: string, password: string) => Promise<void>
  signOut: () => void
  handleUnauthorized: () => void
}

export const useAuthStore = create<AuthState>((set) => ({
  token: null,
  admin: null,
  loading: true,

  init: () => {
    const token = localStorage.getItem(TOKEN_KEY)
    if (token && isTokenExpired(token)) {
      localStorage.removeItem(TOKEN_KEY)
      set({ token: null, admin: null, loading: false })
      return
    }
    set({ token, loading: false })
  },

  handleUnauthorized: () => {
    localStorage.removeItem(TOKEN_KEY)
    set({ token: null, admin: null })
  },

  signIn: async (username: string, password: string) => {
    let res: any
    try {
      res = await apiFetch('/api/auth/admin/login', {
        method: 'POST',
        body: { username, password },
      })
    } catch {
      res = await apiFetch('/api/auth/login', {
        method: 'POST',
        body: { username, password },
      })
    }
    const token = typeof res === 'string' ? res : res.token
    const admin = res.admin || {
      id: String(res.userId || 'admin'),
      username,
      role: res.role || 'admin',
    }
    localStorage.setItem(TOKEN_KEY, token)
    set({ token, admin })
  },

  signOut: () => {
    const token = localStorage.getItem(TOKEN_KEY)
    localStorage.removeItem(TOKEN_KEY)
    set({ token: null, admin: null })
    // Best-effort server-side logout (stateless, but keeps the API symmetric)
    if (token) {
      apiFetch('/api/auth/logout', { method: 'POST', token }).catch(() => {})
    }
  },
}))
