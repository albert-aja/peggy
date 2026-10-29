import { useEffect, useCallback } from 'react';
import { useUnsavedChangesStore } from '../stores/unsavedChangesStore';

interface UseUnsavedChangesGuardOptions {
  isDirty: boolean;
  formId?: string;
  customMessage?: string;
}

export function useUnsavedChangesGuard({
  isDirty,
  formId = 'active-modal-form',
  customMessage = 'You have unsaved changes that will be lost. Are you sure you want to discard them?',
}: UseUnsavedChangesGuardOptions) {
  const { setFormDirty, clearDirty } = useUnsavedChangesStore();

  useEffect(() => {
    setFormDirty(formId, isDirty);
    return () => {
      clearDirty(formId);
    };
  }, [isDirty, formId, setFormDirty, clearDirty]);

  useEffect(() => {
    if (!isDirty) return;

    const handleBeforeUnload = (e: BeforeUnloadEvent) => {
      e.preventDefault();
      e.returnValue = customMessage;
      return customMessage;
    };

    window.addEventListener('beforeunload', handleBeforeUnload);
    return () => window.removeEventListener('beforeunload', handleBeforeUnload);
  }, [isDirty, customMessage]);

  const confirmDiscard = useCallback((): boolean => {
    if (!isDirty) return true;
    return window.confirm(customMessage);
  }, [isDirty, customMessage]);

  return {
    isDirty,
    confirmDiscard,
  };
}
