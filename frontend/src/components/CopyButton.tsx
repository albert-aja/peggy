import { useCallback, useEffect, useRef, useState, type MouseEvent } from 'react'
import { Check, Copy, X } from 'lucide-react'
import { copyText } from '../lib/clipboard'
import { cn } from '../lib/utils'

type CopyState = 'idle' | 'copied' | 'error'

interface CopyButtonProps {
  /** Full value placed on the clipboard (never the truncated display text). */
  value: string
  /** What is being copied, used for the tooltip and screen readers, e.g. "transaction ID". */
  label?: string
  className?: string
}

/**
 * One-click copy button with a transient "Copied!" tooltip.
 * Stops click propagation so it is safe inside clickable table rows.
 */
export function CopyButton({ value, label = 'ID', className }: CopyButtonProps) {
  const [state, setState] = useState<CopyState>('idle')
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null)

  useEffect(() => () => {
    if (timer.current) clearTimeout(timer.current)
  }, [])

  const handleClick = useCallback(
    async (e: MouseEvent<HTMLButtonElement>) => {
      e.stopPropagation()
      e.preventDefault()
      const ok = await copyText(value)
      setState(ok ? 'copied' : 'error')
      if (timer.current) clearTimeout(timer.current)
      timer.current = setTimeout(() => setState('idle'), 1500)
    },
    [value],
  )

  if (!value) return null

  const tooltip = state === 'copied' ? 'Copied!' : state === 'error' ? 'Copy failed' : `Copy ${label}`

  return (
    <span className="relative inline-flex">
      <button
        type="button"
        onClick={handleClick}
        aria-label={`Copy ${label}`}
        title={state === 'idle' ? tooltip : undefined}
        className={cn(
          'inline-flex items-center justify-center rounded p-0.5 text-muted-foreground transition-colors',
          'hover:bg-accent hover:text-foreground focus:outline-none focus-visible:ring-1 focus-visible:ring-primary',
          state === 'copied' && 'text-green-500',
          state === 'error' && 'text-red-500',
          className,
        )}
      >
        {state === 'copied' ? <Check size={12} /> : state === 'error' ? <X size={12} /> : <Copy size={12} />}
      </button>
      {state !== 'idle' && (
        <span
          role="status"
          aria-live="polite"
          className={cn(
            'pointer-events-none absolute -top-7 left-1/2 z-50 -translate-x-1/2 whitespace-nowrap rounded px-2 py-0.5 text-[10px] font-medium text-white shadow',
            state === 'copied' ? 'bg-green-600' : 'bg-red-600',
          )}
        >
          {tooltip}
        </span>
      )}
    </span>
  )
}

interface CopyableIdProps {
  value: string | number | null | undefined
  /** Show only the first N characters followed by an ellipsis; the full value is still copied. */
  truncate?: number
  /** Text before the value (e.g. "#"). */
  prefix?: string
  label?: string
  className?: string
}

/** Monospace identifier with a copy button beside it. */
export function CopyableId({ value, truncate, prefix, label, className }: CopyableIdProps) {
  if (value === null || value === undefined || value === '') {
    return <span className="text-muted-foreground">—</span>
  }
  const full = String(value)
  const shown = truncate && full.length > truncate ? `${full.slice(0, truncate)}…` : full

  return (
    <span className={cn('inline-flex items-center gap-1 text-xs font-mono text-muted-foreground', className)}>
      <span title={full} className="truncate">
        {prefix}
        {shown}
      </span>
      <CopyButton value={full} label={label} />
    </span>
  )
}
