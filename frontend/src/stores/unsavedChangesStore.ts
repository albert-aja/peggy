import { create } from 'zustand';

interface UnsavedChangesState {
  dirtyForms: Record<string, boolean>;
  isAnyDirty: boolean;
  setFormDirty: (formId: string, isDirty: boolean) => void;
  clearDirty: (formId: string) => void;
  resetAll: () => void;
}

export const useUnsavedChangesStore = create<UnsavedChangesState>((set, get) => ({
  dirtyForms: {},
  isAnyDirty: false,
  setFormDirty: (formId: string, isDirty: boolean) => {
    const updated = { ...get().dirtyForms };
    if (isDirty) {
      updated[formId] = true;
    } else {
      delete updated[formId];
    }
    const hasAny = Object.values(updated).some(Boolean);
    set({ dirtyForms: updated, isAnyDirty: hasAny });
  },
  clearDirty: (formId: string) => {
    const updated = { ...get().dirtyForms };
    delete updated[formId];
    const hasAny = Object.values(updated).some(Boolean);
    set({ dirtyForms: updated, isAnyDirty: hasAny });
  },
  resetAll: () => {
    set({ dirtyForms: {}, isAnyDirty: false });
  },
}));
