import { describe, it, expect, vi } from 'vitest';
import { render, screen, fireEvent } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { CommandPalette } from '../components/CommandPalette';

describe('CommandPalette Component', () => {
  it('does not render when isOpen is false', () => {
    const handleClose = vi.fn();
    const handleNavigate = vi.fn();
    render(
      <CommandPalette isOpen={false} onClose={handleClose} onNavigate={handleNavigate} />
    );

    expect(screen.queryByPlaceholderText(/Search commands/i)).not.toBeInTheDocument();
  });

  it('renders search input and commands when isOpen is true', () => {
    const handleClose = vi.fn();
    const handleNavigate = vi.fn();
    render(
      <CommandPalette isOpen={true} onClose={handleClose} onNavigate={handleNavigate} />
    );

    expect(screen.getByPlaceholderText(/Search commands/i)).toBeInTheDocument();
    expect(screen.getByText('Dashboard Overview')).toBeInTheDocument();
    expect(screen.getByText('Categories')).toBeInTheDocument();
  });

  it('filters command list as operator types query', async () => {
    const handleClose = vi.fn();
    const handleNavigate = vi.fn();
    render(
      <CommandPalette isOpen={true} onClose={handleClose} onNavigate={handleNavigate} />
    );

    const input = screen.getByPlaceholderText(/Search commands/i);
    await userEvent.type(input, 'Redis');

    expect(screen.getByText('Redis Cache Inspector')).toBeInTheDocument();
    expect(screen.queryByText('Categories')).not.toBeInTheDocument();
  });

  it('navigates to selected route on item click and closes palette', async () => {
    const handleClose = vi.fn();
    const handleNavigate = vi.fn();
    render(
      <CommandPalette isOpen={true} onClose={handleClose} onNavigate={handleNavigate} />
    );

    const categoriesItem = screen.getByText('Categories');
    await userEvent.click(categoriesItem);

    expect(handleNavigate).toHaveBeenCalledWith('#/masterdata/categories');
    expect(handleClose).toHaveBeenCalled();
  });

  it('closes on Escape key press', () => {
    const handleClose = vi.fn();
    const handleNavigate = vi.fn();
    render(
      <CommandPalette isOpen={true} onClose={handleClose} onNavigate={handleNavigate} />
    );

    const input = screen.getByPlaceholderText(/Search commands/i);
    fireEvent.keyDown(input, { key: 'Escape', code: 'Escape' });

    expect(handleClose).toHaveBeenCalled();
  });
});

