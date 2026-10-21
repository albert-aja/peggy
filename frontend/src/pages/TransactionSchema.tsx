import { useTranslation } from 'react-i18next'

export function TransactionSchema() {
  const { t } = useTranslation()
  return (
    <div>
      <h1 className="text-3xl font-bold tracking-tight">{t('transactionSchema.title')}</h1>
      <p className="text-muted-foreground mt-2">{t('transactionSchema.subtitle')}</p>
    </div>
  )
}

export default TransactionSchema
