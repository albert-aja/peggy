import { useTranslation } from 'react-i18next'
import { useEffect, useMemo, useState } from 'react'
import { apiFetch } from '../lib/apiClient'
import { matchesTags, parseTagTransactions, summarizeTags, transactionTags, TaggedTransaction } from '../lib/noteTags'
import { CopyableId, CopyAllButton } from '../components/CopyButton'

export function TransactionSchema() {
  const { t } = useTranslation()
  const [transactions, setTransactions] = useState<TaggedTransaction[]>([])
  const [selected, setSelected] = useState<string[]>([])
  const [mode, setMode] = useState<'any' | 'all'>('any')
  const [error, setError] = useState<string | null>(null)
  const [loading, setLoading] = useState(true)
  const load = async () => {
    setLoading(true)
    setError(null)
    try {
      setTransactions(parseTagTransactions(await apiFetch('/api/transactions')))
    } catch (error) {
      setError(error instanceof Error ? error.message : String(error))
    } finally {
      setLoading(false)
    }
  }
  useEffect(() => { void load() }, [])
  const tags = useMemo(() => [...new Set(transactions.flatMap(transactionTags))].sort(), [transactions])
  const filtered = transactions.filter(tx => matchesTags(tx, selected, mode))
  const summaries = summarizeTags(filtered)
  const exportCsv = () => {
    const rows = [
      ['ID', 'Date', 'Title', 'Amount', 'Type', 'Tags'],
      ...filtered.map(tx => [tx.id, tx.date, tx.title, tx.amount, tx.type,
        transactionTags(tx).map(tag => `#${tag}`).join(' ')]),
    ]
    const csv = rows.map(row => row.map(cell => {
      let value = String(cell)
      if (typeof cell !== 'number' && /^[=+@\-\t\r]/.test(value)) value = `'${value}`
      return `"${value.replace(/"/g, '""')}"`
    }).join(',')).join('\r\n')
    const url = URL.createObjectURL(new Blob(['\uFEFF', csv], { type: 'text/csv;charset=utf-8' }))
    const link = document.createElement('a')
    link.href = url
    link.download = 'peggy-tag-transactions.csv'
    link.click()
    URL.revokeObjectURL(url)
  }
  return (
    <div>
      <h1 className="text-3xl font-bold tracking-tight">{t('transactionSchema.title')}</h1>
      <p className="text-muted-foreground mt-2">{t('transactionSchema.subtitle')}</p>
      <section className="mt-6 space-y-4">
        <h2 className="text-xl font-semibold">{t('tagging.report')}</h2>
        <button type="button" onClick={() => void load()} disabled={loading}>{t('tagging.refresh')}</button>
        {error && <p role="alert">{error}</p>}
        {loading ? <p>{t('tagging.loading')}</p> : !error && <>
          <div className="flex flex-wrap gap-2">
            {tags.map(tag => <button key={tag} type="button" aria-pressed={selected.includes(tag)}
              className={`rounded border px-3 py-1 ${selected.includes(tag) ? 'bg-primary text-primary-foreground' : ''}`}
              onClick={() => setSelected(current => current.includes(tag) ? current.filter(t => t !== tag) : [...current, tag])}>
              #{tag}
            </button>)}
            <select aria-label={t('tagging.mode')} value={mode}
              onChange={event => setMode(event.target.value === 'all' ? 'all' : 'any')}>
              <option value="any">{t('tagging.any')}</option>
              <option value="all">{t('tagging.all')}</option>
            </select>
            <button type="button" onClick={exportCsv}>{t('tagging.export')}</button>
            <CopyAllButton items={filtered} />
          </div>
          <p className="text-sm text-muted-foreground">{t('tagging.overlap')}</p>
          {summaries.length === 0 && <p>{t('tagging.empty')}</p>}
          <table className="w-full text-left">
            <thead><tr>
              <th>{t('tagging.tag')}</th><th>{t('tagging.count')}</th>
              <th>{t('tagging.expense')}</th><th>{t('tagging.income')}</th>
            </tr></thead>
            <tbody>{summaries.map(summary => <tr key={summary.tag}>
              <td>#{summary.tag}</td><td>{summary.count}</td>
              <td>{summary.expense.toLocaleString()}</td><td>{summary.income.toLocaleString()}</td>
            </tr>)}</tbody>
          </table>
          <ul>{filtered.map(tx => <li key={tx.id} className="border-b py-2">
            <CopyableId value={tx.id} label="ID" />
            <strong>{tx.title}</strong> {tx.amount.toLocaleString()} {tx.type}
            <p>{tx.description}</p>
            <p>{transactionTags(tx).map(tag => `#${tag}`).join(' ')}</p>
          </li>)}</ul>
        </>}
      </section>
    </div>
  )
}

export default TransactionSchema
