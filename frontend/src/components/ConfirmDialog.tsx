import { type ReactNode } from 'react'
import { Modal } from './Modal'
import { Button } from './Button'

interface ConfirmDialogProps {
  isOpen: boolean
  title?: string
  description?: ReactNode
  confirmLabel?: string
  cancelLabel?: string
  onConfirm: () => void
  onClose: () => void
}

import { useTranslation } from 'react-i18next';

export function ConfirmDialog({ isOpen, title, description, confirmLabel, cancelLabel, onConfirm, onClose }: ConfirmDialogProps) {
  const { t } = useTranslation();
  return (
    <Modal isOpen={isOpen} onClose={onClose} title={title || t('common.confirm')} size="sm">
      <div className="space-y-4">
        {description && <div className="text-sm text-muted-foreground">{description}</div>}
        <div className="flex justify-end gap-2 pt-2">
          <Button variant="outline" onClick={onClose}>{cancelLabel || t('common.cancel')}</Button>
          <Button className="bg-destructive border-destructive hover:bg-destructive/90" onClick={onConfirm}>{confirmLabel || t('common.delete')}</Button>
        </div>
      </div>
    </Modal>
  )
}
