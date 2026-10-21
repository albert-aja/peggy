import { useTranslation } from 'react-i18next'

export function MetadataSchema() {
  const { t } = useTranslation()
  return (
    <div>
      <h1 className="text-3xl font-bold tracking-tight">{t('metadataSchema.title')}</h1>
      <p className="text-muted-foreground mt-2">{t('metadataSchema.subtitle')}</p>
    </div>
  )
}

export default MetadataSchema
