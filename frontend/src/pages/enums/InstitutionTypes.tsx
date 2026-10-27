import { useEffect, useState, type FormEvent, type ChangeEvent } from 'react'
import { useTranslation } from 'react-i18next'
import {
  DndContext,
  closestCenter,
  PointerSensor,
  useSensor,
  useSensors,
  type DragEndEvent,
} from '@dnd-kit/core'
import {
  SortableContext,
  verticalListSortingStrategy,
  useSortable,
  arrayMove,
} from '@dnd-kit/sortable'
import { CSS } from '@dnd-kit/utilities'
import { useInstitutionTypeStore } from '../../stores/institutionTypeStore'
import type { InstitutionType } from '../../stores/institutionTypeStore'
import { Button } from '../../components/Button'
import { Card, CardHeader, CardTitle, CardContent, CardDescription } from '../../components/Card'
import { DataTable } from '../../components/DataTable'
import type { Column } from '../../components/DataTable'
import { CopyableId } from '../../components/CopyButton'
import { SearchBar } from '../../components/SearchBar'
import { Modal } from '../../components/Modal'
import { Input } from '../../components/Input'
import { ConfirmDialog } from '../../components/ConfirmDialog'
import { AlertCircle, Plus, GripVertical, ArrowUpDown } from 'lucide-react'
import { useEnumTranslations } from '../../hooks/useEnumTranslations'

interface FormData {
  name: string
  item_order: number
  name_en: string
  name_id: string
}

const defaultFormData: FormData = { name: '', item_order: 0, name_en: '', name_id: '' }

function SortableItem({ item }: { item: InstitutionType }) {
  const { attributes, listeners, setNodeRef, transform, transition, isDragging } = useSortable({ id: item.id })
  const style = {
    transform: CSS.Transform.toString(transform),
    transition,
    opacity: isDragging ? 0.5 : 1,
  }
  return (
    <div
      ref={setNodeRef}
      style={style}
      className="flex items-center gap-3 p-3 bg-card border border-border rounded-md mb-2 cursor-default"
    >
      <button
        type="button"
        {...attributes}
        {...listeners}
        className="text-muted-foreground hover:text-foreground cursor-grab active:cursor-grabbing touch-none"
      >
        <GripVertical size={18} />
      </button>
      <span className="flex-1 text-sm font-medium">{item.name}</span>
      <span className="text-xs text-muted-foreground">#{item.item_order}</span>
    </div>
  )
}

export function InstitutionTypes() {
  const { t } = useTranslation()
  const {
    items,
    loading,
    error,
    sortConfig,
    fetchItems,
    createItem,
    updateItem,
    deleteItem,
    reorderItems,
    searchItems,
    setSortConfig,
    getSortedItems,
  } = useInstitutionTypeStore()

  const { translationMap, getTranslations, saveTranslations } = useEnumTranslations('institution_types')

  const [searchQuery, setSearchQuery] = useState('')
  const [isModalOpen, setIsModalOpen] = useState(false)
  const [editingItem, setEditingItem] = useState<InstitutionType | null>(null)
  const [formData, setFormData] = useState<FormData>(defaultFormData)
  const [submitLoading, setSubmitLoading] = useState(false)
  const [submitError, setSubmitError] = useState('')
  const [confirmOpen, setConfirmOpen] = useState(false)
  const [pendingDeleteId, setPendingDeleteId] = useState<string | number | null>(null)
  const [isReorderOpen, setIsReorderOpen] = useState(false)
  const [reorderList, setReorderList] = useState<InstitutionType[]>([])
  const [reorderSaving, setReorderSaving] = useState(false)

  const sensors = useSensors(useSensor(PointerSensor))

  useEffect(() => {
    fetchItems()
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  // Backfill translation fields if they were empty when modal opened (async load race)
  useEffect(() => {
    if (editingItem && isModalOpen) {
      const tr = translationMap[editingItem.id]
      if (tr) {
        setFormData((f) => ({ ...f, name_en: f.name_en || tr.en, name_id: f.name_id || tr.id }))
      }
    }
  }, [translationMap, editingItem, isModalOpen])

  const displayData = searchQuery ? searchItems(searchQuery) : getSortedItems()

  const handleAddNew = () => {
    setEditingItem(null)
    setFormData(defaultFormData)
    setSubmitError('')
    setIsModalOpen(true)
  }

  const handleEdit = (item: InstitutionType) => {
    setEditingItem(item)
    const tr = getTranslations(item.id)
    setFormData({ name: item.name || '', item_order: item.item_order || 0, name_en: tr.en, name_id: tr.id })
    setSubmitError('')
    setIsModalOpen(true)
  }

  const handleDelete = async (id: string | number) => {
    setPendingDeleteId(id)
    setConfirmOpen(true)
  }

  const confirmDelete = async () => {
    try {
      if (pendingDeleteId != null) await deleteItem(String(pendingDeleteId))
    } catch (err) {
      console.error('Delete failed:', err)
    } finally {
      setConfirmOpen(false)
      setPendingDeleteId(null)
    }
  }

  const handleSubmit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault()
    setSubmitLoading(true)
    setSubmitError('')
    try {
      let savedId: string
      if (editingItem) {
        await updateItem(editingItem.id, formData)
        savedId = editingItem.id
      } else {
        const created = await createItem(formData)
        savedId = created.id
      }
      await saveTranslations(savedId, formData.name_en, formData.name_id)
      setIsModalOpen(false)
      setFormData(defaultFormData)
    } catch (err) {
      setSubmitError((err as Error).message || t('common.anErrorOccurred', { defaultValue: 'An error occurred' }))
    } finally {
      setSubmitLoading(false)
    }
  }

  const handleOpenReorder = () => {
    const sorted = [...items].sort((a, b) => a.item_order - b.item_order)
    setReorderList(sorted)
    setIsReorderOpen(true)
  }

  const handleDragEnd = (event: DragEndEvent) => {
    const { active, over } = event
    if (!over || active.id === over.id) return
    setReorderList((prev) => {
      const oldIndex = prev.findIndex((i) => i.id === active.id)
      const newIndex = prev.findIndex((i) => i.id === over.id)
      return arrayMove(prev, oldIndex, newIndex)
    })
  }

  const handleSaveOrder = async () => {
    setReorderSaving(true)
    try {
      await reorderItems(reorderList.map((i) => i.id))
      setIsReorderOpen(false)
    } catch (err) {
      console.error('Reorder failed:', err)
    } finally {
      setReorderSaving(false)
    }
  }

  const columns: Column<InstitutionType>[] = [
    {
      key: 'id',
      label: 'ID',
      render: (value) => <CopyableId value={String(value)} truncate={8} label="ID" />,
    },
    { key: 'name', label: t('institutionTypes.columns.name'), sortable: true },
    { key: 'item_order', label: 'Item Order' },
  ]

  return (
    <div className="space-y-8">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold tracking-tight">{t('institutionTypes.title')}</h1>
          <p className="text-muted-foreground mt-2">{t('institutionTypes.subtitle')}</p>
        </div>
        <div className="flex gap-2">
          <Button variant="outline" onClick={handleOpenReorder} className="gap-2">
            <ArrowUpDown size={18} />
            {t('common.manage') + ' ' + t('common.order')}
          </Button>
          <Button onClick={handleAddNew} className="gap-2">
            <Plus size={18} />
            {t('common.add') + ' ' + t('menu.institutionTypes')}
          </Button>
        </div>
      </div>

      {error && (
        <Card className="border-destructive bg-destructive/5">
          <CardContent className="flex gap-3 pt-6">
            <AlertCircle className="text-destructive flex-shrink-0 mt-0.5" size={20} />
            <div>
              <p className="font-semibold text-destructive">{t('institutionTypes.error')}</p>
              <p className="text-sm text-destructive/80">{error}</p>
            </div>
          </CardContent>
        </Card>
      )}

      <Card>
        <CardContent className="pt-6">
          <SearchBar
            value={searchQuery}
            onChange={setSearchQuery}
            placeholder={t('institutionTypes.searchPlaceholder')}
          />
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>{t('common.all') + ' ' + t('menu.institutionTypes')}</CardTitle>
          <CardDescription>
            {t('common.showingCount', { count: displayData.length, total: items.length, entity: t('menu.institutionTypes') })}
          </CardDescription>
        </CardHeader>
        <CardContent className="px-0 pb-0">
          <DataTable
            columns={columns}
            data={displayData}
            onEdit={handleEdit}
            onDelete={handleDelete}
            sortConfig={sortConfig}
            onSort={(key) => setSortConfig(key as keyof InstitutionType)}
            isLoading={loading}
          />
        </CardContent>
      </Card>

      <Modal
        isOpen={isModalOpen}
        onClose={() => setIsModalOpen(false)}
        title={editingItem ? t('common.edit') + ' ' + t('menu.institutionTypes') : t('common.add') + ' ' + t('menu.institutionTypes')}
        size="md"
      >
        <form onSubmit={handleSubmit} className="space-y-4">
          {submitError && (
            <div className="p-3 bg-destructive/10 border border-destructive rounded-md">
              <p className="text-sm text-destructive">{submitError}</p>
            </div>
          )}
          <div className="space-y-2">
            <label className="text-sm font-medium">{t('institutionTypes.form.name')} *</label>
            <Input
              type="text"
              value={formData.name}
              onChange={(e: ChangeEvent<HTMLInputElement>) => setFormData((f) => ({ ...f, name: e.target.value }))}
              placeholder={t('institutionTypes.form.namePlaceholder')}
              required
            />
          </div>
          <div className="grid grid-cols-2 gap-3">
            <div className="space-y-2">
              <label className="text-sm font-medium">{t('common.form.nameEn')}</label>
              <Input
                type="text"
                value={formData.name_en}
                onChange={(e: ChangeEvent<HTMLInputElement>) => setFormData((f) => ({ ...f, name_en: e.target.value }))}
                placeholder={t('common.form.nameEnPlaceholder')}
              />
            </div>
            <div className="space-y-2">
              <label className="text-sm font-medium">{t('common.form.nameId')}</label>
              <Input
                type="text"
                value={formData.name_id}
                onChange={(e: ChangeEvent<HTMLInputElement>) => setFormData((f) => ({ ...f, name_id: e.target.value }))}
                placeholder={t('common.form.nameIdPlaceholder')}
              />
            </div>
          </div>
          <div className="flex gap-2 justify-end pt-4">
            <Button type="button" variant="outline" onClick={() => setIsModalOpen(false)} disabled={submitLoading}>
              {t('institutionTypes.form.cancel')}
            </Button>
            <Button type="submit" disabled={submitLoading || !formData.name.trim()}>
              {submitLoading ? t('institutionTypes.form.saving') : editingItem ? t('institutionTypes.form.update') : t('institutionTypes.form.create')}
            </Button>
          </div>
        </form>
      </Modal>

      {/* Reorder Modal */}
      <Modal
        isOpen={isReorderOpen}
        onClose={() => setIsReorderOpen(false)}
        title="Manage Order"
        size="lg"
      >
        <div className="space-y-4">
          <p className="text-sm text-muted-foreground">Drag items to reorder them, then click Save.</p>
          <DndContext sensors={sensors} collisionDetection={closestCenter} onDragEnd={handleDragEnd}>
            <SortableContext items={reorderList.map((i) => i.id)} strategy={verticalListSortingStrategy}>
              {reorderList.map((item) => (
                <SortableItem key={item.id} item={item} />
              ))}
            </SortableContext>
          </DndContext>
          <div className="flex gap-2 justify-end pt-2">
            <Button type="button" variant="outline" onClick={() => setIsReorderOpen(false)} disabled={reorderSaving}>
              Cancel
            </Button>
            <Button onClick={handleSaveOrder} disabled={reorderSaving}>
              {reorderSaving ? 'Saving...' : 'Save Order'}
            </Button>
          </div>
        </div>
      </Modal>

      <ConfirmDialog
        isOpen={confirmOpen}
        title={t('institutionTypes.deleteConfirm')}
        description={t('institutionTypes.deleteConfirm')}
        onConfirm={confirmDelete}
        onClose={() => setConfirmOpen(false)}
      />
    </div>
  )
}
