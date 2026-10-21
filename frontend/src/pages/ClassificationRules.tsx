import { useTranslation } from 'react-i18next'

export function ClassificationRules() {
  const { t } = useTranslation()
  return (
    <div>
      <h1 className="text-3xl font-bold tracking-tight">{t('classificationRules.title')}</h1>
      <p className="text-muted-foreground mt-2">{t('classificationRules.subtitle')}</p>
    </div>
  )
}

export default ClassificationRules
