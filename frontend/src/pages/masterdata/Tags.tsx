import { useTranslation } from 'react-i18next'

export function Tags() {
  const { t } = useTranslation()
  return (
    <div>
      <h1 className="text-3xl font-bold tracking-tight">{t('tags.title')}</h1>
      <p className="text-muted-foreground mt-2">{t('tags.subtitle')}</p>
    </div>
  )
}

export default Tags
