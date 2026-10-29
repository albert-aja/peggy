import { forwardRef, useState, useEffect, useCallback, type ReactNode } from 'react'
import { AlertTriangle } from 'lucide-react'
import { cn } from '../lib/utils'
import { useUnsavedChangesGuard } from '../hooks/useUnsavedChangesGuard'

export type ModalSize = 'sm' | 'md' | 'lg' | 'xl' | '2xl' | '3xl' | '4xl' | '5xl'

export interface ModalProps {
  isOpen: boolean
  onClose: () => void
  title: string
  children: ReactNode
  size?: ModalSize
  isDirty?: boolean
  confirmDiscardTitle?: string
  confirmDiscardDescription?: string
}

const Modal = forwardRef<HTMLDivElement, ModalProps>((
  {
    isOpen,
    onClose,
    title,
    children,
    size = 'md',
    isDirty = false,
    confirmDiscardTitle,
    confirmDiscardDescription,
  },
  ref
) => {
  const [showConfirmDiscard, setShowConfirmDiscard] = useState(false)

  // Register with unsaved changes guard while modal is open and dirty
  useUnsavedChangesGuard({
    isDirty: isOpen && isDirty,
    formId: `modal-${title}`,
  })

  // Reset confirm dialog if modal closes
  useEffect(() => {
    if (!isOpen) {
      setShowConfirmDiscard(false)
    }
  }, [isOpen])

  const handleRequestClose = useCallback(() => {
    if (isDirty) {
      setShowConfirmDiscard(true)
    } else {
      onClose()
    }
  }, [isDirty, onClose])

  // Intercept Escape key
  useEffect(() => {
    if (!isOpen) return

    const handleKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault()
        e.stopPropagation()
        handleRequestClose()
      }
    }

    window.addEventListener('keydown', handleKeyDown)
    return () => window.removeEventListener('keydown', handleKeyDown)
  }, [isOpen, handleRequestClose])

  if (!isOpen) return null

  const sizeClasses: Record<ModalSize, string> = {
    sm: 'w-full max-w-sm',
    md: 'w-full max-w-md',
    lg: 'w-full max-w-lg',
    xl: 'w-full max-w-xl',
    '2xl': 'w-full max-w-2xl',
    '3xl': 'w-full max-w-3xl',
    '4xl': 'w-full max-w-4xl',
    '5xl': 'w-full max-w-5xl',
  }

  return (
    <>
      <div className="fixed inset-0 z-50 flex items-center justify-center">
        {/* Backdrop */}
        <div
          className="absolute inset-0 bg-black/50"
          onClick={handleRequestClose}
        />

        {/* Modal Window */}
        <div
          ref={ref}
          className={cn(
            'relative bg-card rounded-lg shadow-lg border border-border max-h-[90vh] overflow-y-auto',
            sizeClasses[size]
          )}
        >
          {/* Header */}
          <div className="sticky top-0 bg-card border-b border-border p-6 flex items-center justify-between z-10">
            <h2 className="text-lg font-semibold">{title}</h2>
            <button
              type="button"
              onClick={handleRequestClose}
              className="text-muted-foreground hover:text-foreground transition-colors p-1 rounded-md"
              aria-label="Close"
            >
              ✕
            </button>
          </div>

          {/* Content */}
          <div className="p-6">
            {children}
          </div>
        </div>
      </div>

      {/* Discard Draft Protection Dialog */}
      {showConfirmDiscard && (
        <div className="fixed inset-0 z-[60] flex items-center justify-center p-4 bg-black/60 backdrop-blur-sm animate-in fade-in">
          <div className="bg-card text-card-foreground border border-border shadow-2xl rounded-xl max-w-md w-full p-6 space-y-4">
            <div className="flex items-start gap-3">
              <div className="w-10 h-10 rounded-full bg-amber-500/15 text-amber-500 flex items-center justify-center flex-shrink-0 mt-0.5">
                <AlertTriangle className="w-5 h-5" />
              </div>
              <div className="space-y-1">
                <h3 className="text-base font-semibold">
                  {confirmDiscardTitle || 'Discard Unsaved Changes?'}
                </h3>
                <p className="text-xs text-muted-foreground leading-relaxed">
                  {confirmDiscardDescription ||
                    'You have uncommitted modifications in this form. If you close now, any changes you made will be lost.'}
                </p>
              </div>
            </div>
            <div className="flex justify-end gap-2 pt-3 border-t border-border">
              <button
                type="button"
                onClick={() => setShowConfirmDiscard(false)}
                className="px-4 py-2 text-sm font-medium rounded-lg border border-input bg-background hover:bg-accent hover:text-accent-foreground transition-colors"
              >
                Keep Editing
              </button>
              <button
                type="button"
                onClick={() => {
                  setShowConfirmDiscard(false)
                  onClose()
                }}
                className="px-4 py-2 text-sm font-medium rounded-lg bg-destructive text-destructive-foreground hover:bg-destructive/90 transition-colors"
              >
                Discard Changes
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  )
})

Modal.displayName = 'Modal'

export { Modal }
