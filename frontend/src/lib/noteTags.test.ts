import { describe, expect, it } from 'vitest'
import { extractTags, matchesTags, parseTagTransactions, summarizeTags, transactionTags } from './noteTags'

describe('transaction note hashtags', () => {
  it('uses mobile token boundaries, normalization and length limits', () => {
    expect(extractTags('Trip #Vacation2026 #café #TRIP #trip #1 page#anchor ##no a&#b'))
      .toEqual(['vacation2026', 'café', 'trip'])
    expect(extractTags(`#${'a'.repeat(41)}`)).toEqual([])
  })

  it('reads metadata and split notes, and supports any/all', () => {
    const [tx] = parseTagTransactions([{
      id: 1, amount: 100, type: 'expense', status: 'completed',
      metadata: JSON.stringify({ description: '#Trip', splits: [{ amount: 30, note: '#Work' }] }),
    }])
    expect(transactionTags(tx)).toEqual(['trip', 'work'])
    expect(matchesTags(tx, ['#TRIP', 'missing'], 'any')).toBe(true)
    expect(matchesTags(tx, ['trip', 'missing'], 'all')).toBe(false)
    expect(matchesTags(tx, ['trip', 'work'], 'all')).toBe(true)
    expect(summarizeTags([tx])).toEqual([
      { tag: 'trip', count: 1, expense: 100, income: 0 },
      { tag: 'work', count: 1, expense: 30, income: 0 },
    ])
    expect(summarizeTags([{ ...tx, status: 'voided' }])).toEqual([])
  })

  it('surfaces malformed metadata rather than reporting empty results', () => {
    expect(() => parseTagTransactions([{ amount: 10, metadata: 'invalid' }])).toThrow()
  })
})
