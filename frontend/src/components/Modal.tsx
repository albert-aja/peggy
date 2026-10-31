import { forwardRef, useState, useEffect, useCallback, type ReactNode } from 'react'
import { AlertTriangle, X } from 'lucide-react'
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
      <div className="fixed inset-0 z-50 flex items-center justify-center p-4 sm:p-6 overflow-y-auto">
        {/* Backdrop */}
        <div
          className="fixed inset-0 bg-black/50 backdrop-blur-xs transition-opacity animate-in fade-in duration-200"
          onClick={handleRequestClose}
        />

        {/* Modal Window */}
        <div
          ref={ref}
          className={cn(
            'relative bg-card rounded-2xl shadow-2xl border border-border/70 max-h-[90vh] overflow-hidden flex flex-col z-10 animate-in zoom-in-95 duration-150',
            sizeClasses[size]
          )}
        >
          {/* Header */}
          <div className="sticky top-0 bg-card/95 backdrop-blur-md border-b border-border/60 px-6 py-4 flex items-center justify-between z-10 shrink-0">
            <h2 className="text-base font-semibold tracking-tight text-foreground">{title}</h2>
            <button
              type="button"
              onClick={handleRequestClose}
              className="text-muted-foreground hover:text-foreground transition-colors p-1.5 rounded-lg hover:bg-muted/80 cursor-pointer"
              aria-label="Close"
            >
              <X size={16} />
            </button>
          </div>

          {/* Content */}
          <div className="p-6 overflow-y-auto sidebar-scrollbar flex-1">
            {children}
          </div>
        </div>
      </div>

      {/* Discard Draft Protection Dialog */}
      {showConfirmDiscard && (
        <div className="fixed inset-0 z-[60] flex items-center justify-center p-4 bg-black/60 backdrop-blur-xs animate-in fade-in">
          <div className="bg-card text-card-foreground border border-border/70 shadow-2xl rounded-2xl max-w-md w-full p-6 space-y-4 animate-in zoom-in-95 duration-150">
            <div className="flex items-start gap-3.5">
              <div className="w-10 h-10 rounded-xl bg-amber-500/15 text-amber-500 flex items-center justify-center shrink-0 mt-0.5">
                <AlertTriangle className="w-5 h-5" />
              </div>
              <div className="space-y-1">
                <h3 className="text-sm font-semibold text-foreground">
                  {confirmDiscardTitle || 'Discard Unsaved Changes?'}
                </h3>
                <p className="text-xs text-muted-foreground leading-relaxed">
                  {confirmDiscardDescription ||
                    'You have uncommitted modifications in this form. If you close now, any changes you made will be lost.'}
                </p>
              </div>
            </div>
            <div className="flex justify-end gap-2 pt-3 border-t border-border/60">
              <button
                type="button"
                onClick={() => setShowConfirmDiscard(false)}
                className="px-3.5 py-1.5 text-xs font-medium rounded-lg border border-border/80 bg-background/80 hover:bg-accent hover:text-accent-foreground transition-colors cursor-pointer"
              >
                Keep Editing
              </button>
              <button
                type="button"
                onClick={() => {
                  setShowConfirmDiscard(false)
                  onClose()
                }}
                className="px-3.5 py-1.5 text-xs font-medium rounded-lg bg-destructive text-destructive-foreground hover:bg-destructive/90 transition-colors shadow-xs cursor-pointer"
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
