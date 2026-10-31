import { type ReactNode } from 'react'
import { Modal } from './Modal'
import { Button } from './Button'
import { useTranslation } from 'react-i18next'

interface ConfirmDialogProps {
  isOpen: boolean
  title?: string
  description?: ReactNode
  confirmLabel?: string
  cancelLabel?: string
  onConfirm: () => void
  onClose: () => void
}

export function ConfirmDialog({
  isOpen,
  title,
  description,
  confirmLabel,
  cancelLabel,
  onConfirm,
  onClose,
}: ConfirmDialogProps) {
  const { t } = useTranslation()
  return (
    <Modal isOpen={isOpen} onClose={onClose} title={title || t('common.confirm', 'Confirm')} size="sm">
      <div className="space-y-4">
        {description && <div className="text-xs text-muted-foreground leading-relaxed">{description}</div>}
        <div className="flex justify-end gap-2 pt-3 border-t border-border/50">
          <Button variant="outline" size="sm" onClick={onClose}>
            {cancelLabel || t('common.cancel', 'Cancel')}
          </Button>
          <Button variant="destructive" size="sm" onClick={onConfirm}>
            {confirmLabel || t('common.delete', 'Delete')}
          </Button>
        </div>
      </div>
    </Modal>
  )
}
