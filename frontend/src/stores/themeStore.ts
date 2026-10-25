import { create } from 'zustand'

const THEME_MODE_KEY = 'peggy_admin_theme_mode'
const LOW_LIGHT_KEY = 'peggy_admin_low_light_filter'

export type ThemeMode = 'light' | 'dark' | 'midnight' | 'system'
export type ResolvedTheme = 'light' | 'dark' | 'midnight'

interface ThemeState {
  theme: ResolvedTheme
  mode: ThemeMode
  resolvedTheme: ResolvedTheme
  isDark: boolean
  lowLightFilter: boolean
  init: () => void
  setMode: (mode: ThemeMode) => void
  toggle: () => void
  toggleLowLightFilter: () => void
}

function getSystemTheme(): ResolvedTheme {
  if (typeof window === 'undefined') return 'dark'
  return window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light'
}

function resolveEffectiveTheme(mode: ThemeMode): ResolvedTheme {
  if (mode === 'system') {
    return getSystemTheme()
  }
  return mode
}

function applyThemeClasses(resolved: ResolvedTheme, lowLight: boolean) {
  if (typeof document === 'undefined') return
  const root = document.documentElement

  // Enable smooth transition
  root.classList.add('theme-transition')
  const existingTimeout = (window as unknown as { __themeTransitionTimeout?: number }).__themeTransitionTimeout
  if (existingTimeout) {
    window.clearTimeout(existingTimeout)
  }
  ;(window as unknown as { __themeTransitionTimeout?: number }).__themeTransitionTimeout = window.setTimeout(() => {
    root.classList.remove('theme-transition')
  }, 300)

  // Clear previous theme root classes
  root.classList.remove('dark', 'midnight')

  if (resolved === 'dark') {
    root.classList.add('dark')
  } else if (resolved === 'midnight') {
    root.classList.add('dark', 'midnight')
  }

  // Low light eye-care filter
  if (lowLight) {
    root.classList.add('low-light-filter')
  } else {
    root.classList.remove('low-light-filter')
  }
}

let isMediaListenerBound = false

export const useThemeStore = create<ThemeState>((set, get) => ({
  theme: 'dark',
  mode: 'dark',
  resolvedTheme: 'dark',
  isDark: true,
  lowLightFilter: false,

  init: () => {
    if (typeof window === 'undefined') return

    // Load saved preferences with graceful fallback
    const savedLegacyTheme = localStorage.getItem('theme') as ThemeMode | null
    const savedMode = (localStorage.getItem(THEME_MODE_KEY) as ThemeMode | null) ?? savedLegacyTheme ?? 'dark'
    const savedLowLight = localStorage.getItem(LOW_LIGHT_KEY) === 'true'

    const resolved = resolveEffectiveTheme(savedMode)
    const isDark = resolved === 'dark' || resolved === 'midnight'

    applyThemeClasses(resolved, savedLowLight)

    set({
      mode: savedMode,
      theme: resolved,
      resolvedTheme: resolved,
      isDark,
      lowLightFilter: savedLowLight,
    })

    // Listen for OS system theme changes
    if (!isMediaListenerBound && window.matchMedia) {
      isMediaListenerBound = true
      const mediaQuery = window.matchMedia('(prefers-color-scheme: dark)')
      const listener = (e: MediaQueryListEvent) => {
        if (get().mode === 'system') {
          const systemResolved: ResolvedTheme = e.matches ? 'dark' : 'light'
          applyThemeClasses(systemResolved, get().lowLightFilter)
          set({
            theme: systemResolved,
            resolvedTheme: systemResolved,
            isDark: systemResolved !== 'light',
          })
        }
      }

      if (mediaQuery.addEventListener) {
        mediaQuery.addEventListener('change', listener)
      } else {
        // Fallback for older browsers
        mediaQuery.addListener(listener)
      }
    }
  },

  setMode: (mode: ThemeMode) => {
    const resolved = resolveEffectiveTheme(mode)
    const isDark = resolved === 'dark' || resolved === 'midnight'
    const lowLight = get().lowLightFilter

    applyThemeClasses(resolved, lowLight)

    try {
      localStorage.setItem(THEME_MODE_KEY, mode)
      localStorage.setItem('theme', resolved) // Keep backward compatibility
    } catch {
      // Ignore localStorage write error if sandboxed
    }

    set({
      mode,
      theme: resolved,
      resolvedTheme: resolved,
      isDark,
    })
  },

  toggle: () => {
    const current = get().mode
    let next: ThemeMode = 'dark'

    if (current === 'light') {
      next = 'dark'
    } else if (current === 'dark') {
      next = 'midnight'
    } else {
      next = 'light'
    }

    get().setMode(next)
  },

  toggleLowLightFilter: () => {
    const nextVal = !get().lowLightFilter
    applyThemeClasses(get().resolvedTheme, nextVal)

    try {
      localStorage.setItem(LOW_LIGHT_KEY, String(nextVal))
    } catch {
      // Ignore localStorage write error
    }

    set({ lowLightFilter: nextVal })
  },
}))
