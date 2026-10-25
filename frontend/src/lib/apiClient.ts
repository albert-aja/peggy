// Small API client helper that attaches a Bearer token to requests.
// Usage example:
// import { apiFetch } from './lib/apiClient'
// const session = await supabase.auth.getSession() // or however you get token
// const token = session?.data?.session?.access_token
// const data = await apiFetch('/api/protected/me', { token })

import { getClientTimezone } from './dateUtils'

export interface ApiError extends Error {
  status?: number
}

export interface ApiFetchOptions {
  method?: string
  body?: unknown | FormData
  token?: string
}

export async function apiFetch(path: string, { method = 'GET', body, token }: ApiFetchOptions = {}): Promise<unknown> {
  const base = import.meta.env.VITE_PROXY_TARGET || ''
  const headers = new Headers()

  // Attach client browser timezone for timezone-aware server operations
  headers.set('X-Timezone', getClientTimezone())

  // Use the provided token, or fall back to the stored admin token
  const authToken = token ?? localStorage.getItem('admin_token')
  if (authToken) headers.set('Authorization', `Bearer ${authToken}`)
  // Do NOT set Content-Type for FormData — the browser sets it with the multipart boundary
  if (body && !(body instanceof FormData)) headers.set('Content-Type', 'application/json')

  const res = await fetch(base + path, {
    method,
    headers,
    body: body instanceof FormData ? body : body ? JSON.stringify(body) : undefined,
  })

  if (!res.ok) {
    const text = await res.text()
    let errMsg = text
    try {
      const json = JSON.parse(text) as { error?: string; message?: string }
      errMsg = json.error || json.message || JSON.stringify(json)
    } catch (_) {}
    if (res.status === 401) {
      // Lazy import to avoid circular dependency
      const { useAuthStore } = await import('../stores/authStore')
      useAuthStore.getState().handleUnauthorized()
    }
    const e: ApiError = new Error(`API request failed: ${res.status} ${res.statusText} - ${errMsg}`)
    e.status = res.status
    throw e
  }

  // Try to parse JSON, fall back to text
  const ct = res.headers.get('content-type') || ''
  if (ct.includes('application/json')) {
    const json = (await res.json()) as any
    // Automatically unwrap Spring Boot BaseResponse { code, message, data }
    if (json && typeof json === 'object' && 'code' in json && 'data' in json) {
      return json.data
    }
    return json
  }
  return res.text()
}
