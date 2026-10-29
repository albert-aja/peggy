import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen, fireEvent } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { Modal } from '../components/Modal';
import { useUnsavedChangesStore } from '../stores/unsavedChangesStore';

describe('Modal Discard Protection & Unsaved Changes Guard', () => {
  beforeEach(() => {
    useUnsavedChangesStore.getState().resetAll();
    vi.clearAllMocks();
  });

  it('closes immediately without discard prompt when isDirty is false', async () => {
    const handleClose = vi.fn();
    render(
      <Modal isOpen={true} onClose={handleClose} title="Edit Record" isDirty={false}>
        <div>Clean Form Content</div>
      </Modal>
    );

    expect(screen.getByText('Clean Form Content')).toBeInTheDocument();

    const closeBtn = screen.getByRole('button', { name: /close/i });
    await userEvent.click(closeBtn);

    expect(handleClose).toHaveBeenCalledTimes(1);
    expect(screen.queryByText(/Discard Unsaved Changes\?/i)).not.toBeInTheDocument();
  });

  it('intercepts close and shows discard confirmation when isDirty is true', async () => {
    const handleClose = vi.fn();
    render(
      <Modal isOpen={true} onClose={handleClose} title="Edit Category" isDirty={true}>
        <div>Dirty Form Content</div>
      </Modal>
    );

    // Click header close button
    const closeBtn = screen.getByRole('button', { name: /close/i });
    await userEvent.click(closeBtn);

    // Close should NOT be called directly
    expect(handleClose).not.toHaveBeenCalled();

    // Confirmation dialog should be visible
    expect(screen.getByText('Discard Unsaved Changes?')).toBeInTheDocument();
    expect(
      screen.getByText(/You have uncommitted modifications in this form/i)
    ).toBeInTheDocument();
    expect(screen.getByText('Keep Editing')).toBeInTheDocument();
    expect(screen.getByText('Discard Changes')).toBeInTheDocument();

    // Click "Keep Editing" -> dialog closes, modal remains open
    await userEvent.click(screen.getByText('Keep Editing'));
    expect(screen.queryByText('Discard Unsaved Changes?')).not.toBeInTheDocument();
    expect(handleClose).not.toHaveBeenCalled();

    // Click close button again -> choose "Discard Changes"
    await userEvent.click(closeBtn);
    expect(screen.getByText('Discard Unsaved Changes?')).toBeInTheDocument();

    await userEvent.click(screen.getByText('Discard Changes'));
    expect(handleClose).toHaveBeenCalledTimes(1);
  });

  it('intercepts Escape key press when isDirty is true', async () => {
    const handleClose = vi.fn();
    render(
      <Modal isOpen={true} onClose={handleClose} title="Create Pocket Type" isDirty={true}>
        <div>Dirty Pocket Form</div>
      </Modal>
    );

    fireEvent.keyDown(window, { key: 'Escape' });

    expect(handleClose).not.toHaveBeenCalled();
    expect(screen.getByText('Discard Unsaved Changes?')).toBeInTheDocument();
  });

  it('updates useUnsavedChangesStore when dirty state changes', () => {
    const store = useUnsavedChangesStore.getState();
    expect(store.isAnyDirty).toBe(false);

    store.setFormDirty('category-form', true);
    expect(useUnsavedChangesStore.getState().isAnyDirty).toBe(true);
    expect(useUnsavedChangesStore.getState().dirtyForms['category-form']).toBe(true);

    store.setFormDirty('category-form', false);
    expect(useUnsavedChangesStore.getState().isAnyDirty).toBe(false);
  });
});
