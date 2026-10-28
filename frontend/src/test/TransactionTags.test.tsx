import { fireEvent, render, screen, waitFor } from '@testing-library/react'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import TransactionSchema from '../pages/TransactionSchema'
import { apiFetch } from '../lib/apiClient'

vi.mock('../lib/apiClient', () => ({ apiFetch: vi.fn() }))
vi.mock('react-i18next', () => ({ useTranslation: () => ({ t: (key: string) => key }) }))

describe('transaction tag search and report', () => {
  beforeEach(() => {
    vi.mocked(apiFetch).mockResolvedValue([
      { id: 1, merchantName: 'Trip lunch', amount: 100, type: 'expense', description: '#trip #work' },
      { id: 2, merchantName: 'Office lunch', amount: 50, type: 'expense', description: '#work' },
    ])
  })

  it('renders tags and switches any/all matching', async () => {
    render(<TransactionSchema />)
    await screen.findByText('Trip lunch')
    fireEvent.click(screen.getByRole('button', { name: '#trip' }))
    expect(screen.queryByText('Office lunch')).not.toBeInTheDocument()
    fireEvent.click(screen.getByRole('button', { name: '#work' }))
    expect(screen.getByText('Office lunch')).toBeInTheDocument()
    fireEvent.change(screen.getByRole('combobox'), { target: { value: 'all' } })
    expect(screen.queryByText('Office lunch')).not.toBeInTheDocument()
    expect(screen.getByText('Trip lunch')).toBeInTheDocument()
  })

  it('reports load errors explicitly', async () => {
    vi.mocked(apiFetch).mockRejectedValue(new Error('Network failed'))
    render(<TransactionSchema />)
    await waitFor(() => expect(screen.getByRole('alert')).toHaveTextContent('Network failed'))
  })
})
