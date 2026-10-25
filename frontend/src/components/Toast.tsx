import { createContext, useContext, useState, useCallback, useRef, type ReactNode } from 'react'
import { X, AlertCircle, CheckCircle, Info, AlertTriangle } from 'lucide-react'

export type ToastType = 'error' | 'success' | 'info' | 'warning'

interface ToastItem {
  id: number
  message: string
  type: ToastType
}

export interface ToastContextValue {
  toast: {
    error: (message: string) => void
    success: (message: string) => void
    info: (message: string) => void
    warning: (message: string) => void
    showToast: (message: string, type?: ToastType) => void
  }
}

const ToastContext = createContext<ToastContextValue | null>(null)

export function ToastProvider({ children }: { children: ReactNode }) {
  const [toasts, setToasts] = useState<ToastItem[]>([])
  const counter = useRef(0)

  const dismiss = useCallback((id: number) => {
    setToasts((prev) => prev.filter((t) => t.id !== id))
  }, [])

  const add = useCallback((message: string, type: ToastType = 'info') => {
    const id = ++counter.current
    setToasts((prev) => [...prev, { id, message, type }])
    setTimeout(() => dismiss(id), 5000)
  }, [dismiss])

  const toast = {
    error: (message: string) => add(message, 'error'),
    success: (message: string) => add(message, 'success'),
    info: (message: string) => add(message, 'info'),
    warning: (message: string) => add(message, 'warning'),
    showToast: (message: string, type: ToastType = 'info') => add(message, type),
  }

  return (
    <ToastContext.Provider value={{ toast }}>
      {children}
      {/* Portal-like fixed container */}
      <div className="fixed bottom-4 right-4 z-[9999] flex flex-col gap-2 w-80 max-w-[calc(100vw-2rem)]">
        {toasts.map((t) => (
          <ToastBanner key={t.id} item={t} onDismiss={dismiss} />
        ))}
      </div>
    </ToastContext.Provider>
  )
}

function ToastBanner({ item, onDismiss }: { item: ToastItem; onDismiss: (id: number) => void }) {
  const icons: Record<ToastType, ReactNode> = {
    error: <AlertCircle size={16} className="shrink-0 text-red-400" />,
    success: <CheckCircle size={16} className="shrink-0 text-green-400" />,
    info: <Info size={16} className="shrink-0 text-blue-400" />,
    warning: <AlertTriangle size={16} className="shrink-0 text-amber-400" />,
  }

  const styles: Record<ToastType, string> = {
    error: 'border-red-500/30 bg-red-950/90',
    success: 'border-green-500/30 bg-green-950/90',
    info: 'border-blue-500/30 bg-blue-950/90',
    warning: 'border-amber-500/30 bg-amber-950/90',
  }

  return (
    <div
      className={`flex items-start gap-3 rounded-lg border px-4 py-3 shadow-lg backdrop-blur text-sm text-white animate-in slide-in-from-right-4 ${styles[item.type]}`}
    >
      {icons[item.type]}
      <span className="flex-1 leading-snug">{item.message}</span>
      <button
        onClick={() => onDismiss(item.id)}
        className="shrink-0 opacity-60 hover:opacity-100 transition-opacity"
      >
        <X size={14} />
      </button>
    </div>
  )
}

export function useToast(): ToastContextValue['toast'] {
  const ctx = useContext(ToastContext)
  if (!ctx) throw new Error('useToast must be used inside <ToastProvider>')
  return ctx.toast
}
