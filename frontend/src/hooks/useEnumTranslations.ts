import { useCallback, useEffect, useMemo } from 'react'
import { useTranslationStore } from '../stores/translationStore'

export interface TranslationValues {
  en: string
  id: string
}

/**
 * Loads all translations for a given entity_type on mount,
 * builds a { [entity_id]: { en, id } } lookup map,
 * and exposes a `saveTranslations` function for dual-write after enum upsert.
 */
export function useEnumTranslations(entityType: string) {
  const { items, fetchItems, bulkUpsert } = useTranslationStore()

  useEffect(() => {
    fetchItems(entityType)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [entityType])

  /** Map of entity_id → { en, id } */
  const translationMap = useMemo(() => {
    const map: Record<string, TranslationValues> = {}
    for (const t of items) {
      if (t.entity_type !== entityType) continue
      if (!map[t.entity_id]) map[t.entity_id] = { en: '', id: '' }
      if (t.language_code === 'en') map[t.entity_id].en = t.value
      if (t.language_code === 'id') map[t.entity_id].id = t.value
    }
    return map
  }, [items, entityType])

  /** Get translations for a specific entity, falling back to empty strings */
  const getTranslations = useCallback(
    (entityId: string): TranslationValues => translationMap[entityId] ?? { en: '', id: '' },
    [translationMap],
  )

  /**
   * Upsert name translations after saving an enum record.
   * Skips empty values so partial saves are safe.
   */
  const saveTranslations = useCallback(
    async (entityId: string, nameEn: string, nameId: string) => {
      const upsertItems = []
      if (nameEn.trim()) {
        upsertItems.push({ entity_type: entityType, entity_id: entityId, field: 'name', language_code: 'en', value: nameEn.trim() })
      }
      if (nameId.trim()) {
        upsertItems.push({ entity_type: entityType, entity_id: entityId, field: 'name', language_code: 'id', value: nameId.trim() })
      }
      if (upsertItems.length > 0) {
        await bulkUpsert(upsertItems)
        // refresh translation cache for this entity type
        await fetchItems(entityType)
      }
    },
    [entityType, bulkUpsert, fetchItems],
  )

  return { translationMap, getTranslations, saveTranslations }
}
