import { create } from 'zustand'

const THEME_KEY = 'theme'

type Theme = 'light' | 'dark'

interface ThemeState {
  theme: Theme
  init: () => void
  toggle: () => void
}

function applyTheme(theme: Theme) {
  if (theme === 'dark') {
    document.documentElement.classList.add('dark')
  } else {
    document.documentElement.classList.remove('dark')
  }
}

export const useThemeStore = create<ThemeState>((set, get) => ({
  theme: 'light',

  init: () => {
    const saved = localStorage.getItem(THEME_KEY) as Theme | null
    const prefersDark = window.matchMedia('(prefers-color-scheme: dark)').matches
    const theme: Theme = saved ?? (prefersDark ? 'dark' : 'light')
    applyTheme(theme)
    set({ theme })
  },

  toggle: () => {
    const next: Theme = get().theme === 'light' ? 'dark' : 'light'
    applyTheme(next)
    localStorage.setItem(THEME_KEY, next)
    set({ theme: next })
  },
}))
