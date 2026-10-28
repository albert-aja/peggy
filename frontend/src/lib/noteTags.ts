export function normalizeTag(tag: string): string {
  return tag.trim().replace(/^#+/, '').toLowerCase()
}

export function extractTags(text?: string | null): string[] {
  const pattern = /(?<![\p{L}\p{N}_#&/])#([\p{L}\p{N}_]{1,40})(?![\p{L}\p{N}_])/gu
  return [...new Set([...text?.matchAll(pattern) ?? []]
    .map(match => match[1].toLowerCase())
    .filter(tag => /\p{L}/u.test(tag)))]
}

export interface TaggedTransaction {
  id: string
  title: string
  amount: number
  type: string
  status: string
  date: string
  description: string
  splits: { amount: number; note: string }[]
}

function object(value: unknown): Record<string, unknown> {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) {
    throw new Error('Invalid transaction data')
  }
  return value as Record<string, unknown>
}

export function parseTagTransactions(value: unknown): TaggedTransaction[] {
  if (!Array.isArray(value)) throw new Error('Expected transaction list')
  return value.map(value => {
    const tx = object(value)
    const metadata = typeof tx.metadata === 'string' && tx.metadata
      ? object(JSON.parse(tx.metadata)) : {}
    const amount = Number(tx.amount)
    if (!Number.isFinite(amount)) throw new Error('Invalid transaction amount')
    const rawSplits = tx.splits ?? metadata.splits ?? []
    if (!Array.isArray(rawSplits)) throw new Error('Invalid split list')
    return {
      id: String(tx.id),
      title: String(tx.merchantName ?? tx.title ?? ''),
      amount,
      type: String(tx.type ?? '').toLowerCase(),
      status: String(tx.status ?? 'completed').toLowerCase(),
      date: String(tx.transactionTime ?? tx.date ?? ''),
      description: String(tx.description ?? metadata.description ?? ''),
      splits: rawSplits.map(value => {
        const split = object(value)
        const amount = Number(split.amount)
        if (!Number.isFinite(amount)) throw new Error('Invalid split amount')
        return { amount, note: String(split.note ?? '') }
      }),
    }
  })
}

export function transactionTags(tx: TaggedTransaction): string[] {
  return [...new Set([
    ...extractTags(tx.description),
    ...tx.splits.flatMap(split => extractTags(split.note)),
  ])]
}

export function matchesTags(tx: TaggedTransaction, tags: string[], mode: 'any' | 'all'): boolean {
  if (!tags.length) return true
  const actual = transactionTags(tx)
  const matches = (tag: string) => actual.includes(normalizeTag(tag))
  return mode === 'all' ? tags.every(matches) : tags.some(matches)
}

export function summarizeTags(transactions: TaggedTransaction[]) {
  const summaries = new Map<string, { tag: string; count: number; expense: number; income: number }>()
  for (const tx of transactions) {
    if (['voided', 'cancelled', 'deleted'].includes(tx.status)) continue
    const parentTags = extractTags(tx.description)
    const amounts = new Map(parentTags.map(tag => [tag, tx.amount]))
    for (const split of tx.splits) {
      for (const tag of extractTags(split.note)) {
        if (!parentTags.includes(tag)) amounts.set(tag, (amounts.get(tag) ?? 0) + split.amount)
      }
    }
    for (const [tag, amount] of amounts) {
      const summary = summaries.get(tag) ?? { tag, count: 0, expense: 0, income: 0 }
      summary.count++
      if (tx.type === 'income') summary.income += amount
      else summary.expense += amount
      summaries.set(tag, summary)
    }
  }
  return [...summaries.values()].sort((a, b) => b.expense - a.expense || a.tag.localeCompare(b.tag))
}
