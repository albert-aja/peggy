import { useEffect, useState, type FormEvent, type ChangeEvent } from "react";
import { useTranslation } from "react-i18next";
import { useNotificationStatusStore } from "../../stores/notificationStatusStore";
import type { NotificationStatus as NotificationStatusItem } from "../../stores/notificationStatusStore";
import { Button } from "../../components/Button";
import {
  Card,
  CardHeader,
  CardTitle,
  CardContent,
  CardDescription,
} from "../../components/Card";
import { DataTable } from "../../components/DataTable";
import type { Column } from "../../components/DataTable";
import { CopyableId } from "../../components/CopyButton";
import { SearchBar } from "../../components/SearchBar";
import { Modal } from "../../components/Modal";
import { Input } from "../../components/Input";
import { ConfirmDialog } from "../../components/ConfirmDialog";
import { StatusBadge } from "../../components/StatusBadge";
import { AlertCircle, Plus } from "lucide-react";
import { useEnumTranslations } from "../../hooks/useEnumTranslations";

interface FormData {
  name: string;
  name_en: string;
  name_id: string;
}

const defaultFormData: FormData = { name: "", name_en: "", name_id: "" };

export function NotificationStatus() {
  const { t } = useTranslation();
  const {
    items,
    loading,
    error,
    sortConfig,
    fetchItems,
    createItem,
    updateItem,
    deleteItem,
    searchItems,
    setSortConfig,
    getSortedItems,
  } = useNotificationStatusStore();

  const { translationMap, getTranslations, saveTranslations } =
    useEnumTranslations("notification_statuses");

  const [searchQuery, setSearchQuery] = useState("");
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingItem, setEditingItem] = useState<NotificationStatusItem | null>(
    null,
  );
  const [formData, setFormData] = useState<FormData>(defaultFormData);
  const [submitLoading, setSubmitLoading] = useState(false);
  const [submitError, setSubmitError] = useState("");
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [pendingDeleteId, setPendingDeleteId] = useState<
    string | number | null
  >(null);

  useEffect(() => {
    fetchItems();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // Backfill translation fields if they were empty when modal opened (async load race)
  useEffect(() => {
    if (editingItem && isModalOpen) {
      const tr = translationMap[editingItem.id];
      if (tr) {
        setFormData((f) => ({
          ...f,
          name_en: f.name_en || tr.en,
          name_id: f.name_id || tr.id,
        }));
      }
    }
  }, [translationMap, editingItem, isModalOpen]);

  const displayData = searchQuery ? searchItems(searchQuery) : getSortedItems();

  const handleAddNew = () => {
    setEditingItem(null);
    setFormData(defaultFormData);
    setSubmitError("");
    setIsModalOpen(true);
  };

  const handleEdit = (item: NotificationStatusItem) => {
    setEditingItem(item);
    const tr = getTranslations(item.id);
    setFormData({ name: item.name || "", name_en: tr.en, name_id: tr.id });
    setSubmitError("");
    setIsModalOpen(true);
  };

  const handleDelete = (id: string | number) => {
    setPendingDeleteId(id);
    setConfirmOpen(true);
  };

  const confirmDelete = async () => {
    try {
      if (pendingDeleteId != null) await deleteItem(String(pendingDeleteId));
    } catch (err) {
      console.error("Delete failed:", err);
    } finally {
      setConfirmOpen(false);
      setPendingDeleteId(null);
    }
  };

  const handleSubmit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setSubmitLoading(true);
    setSubmitError("");
    try {
      let savedId: string;
      if (editingItem) {
        await updateItem(editingItem.id, formData);
        savedId = editingItem.id;
      } else {
        const created = await createItem(formData);
        savedId = created.id;
      }
      await saveTranslations(savedId, formData.name_en, formData.name_id);
      setIsModalOpen(false);
      setFormData(defaultFormData);
    } catch (err) {
      setSubmitError(
        (err as Error).message ||
          t("common.anErrorOccurred", { defaultValue: "An error occurred" }),
      );
    } finally {
      setSubmitLoading(false);
    }
  };

  const columns: Column<NotificationStatusItem>[] = [
    {
      key: "id",
      label: "ID",
      render: (value) => <CopyableId value={String(value)} truncate={8} label="ID" />,
    },
    {
      key: "name",
      label: t("notificationStatus.columns.name"),
      sortable: true,
      render: (_val, item) => (
        <div className="flex items-center gap-2">
          <span className="font-medium text-foreground">{item.name}</span>
          <StatusBadge status={item.name} size="xs" />
        </div>
      ),
    },
  ];

  return (
    <div className="space-y-8">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold tracking-tight">
            {t("menu.notificationStatus")}
          </h1>
          <p className="text-muted-foreground mt-2">
            {t("notificationStatus.subtitle")}
          </p>
        </div>
        <Button onClick={handleAddNew} className="gap-2">
          <Plus size={18} />
          {t("common.add") + " " + t("menu.notificationStatus")}
        </Button>
      </div>

      {error && (
        <Card className="border-destructive bg-destructive/5">
          <CardContent className="flex gap-3 pt-6">
            <AlertCircle
              className="text-destructive flex-shrink-0 mt-0.5"
              size={20}
            />
            <div>
              <p className="font-semibold text-destructive">
                {t("notificationStatus.error")}
              </p>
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
            placeholder={t("notificationStatus.searchPlaceholder")}
          />
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>
            {t("common.all") + " " + t("menu.notificationStatus")}
          </CardTitle>
          <CardDescription>
            {t("common.showingCount", {
              count: displayData.length,
              total: items.length,
              entity: t("menu.notificationStatus"),
            })}
          </CardDescription>
        </CardHeader>
        <CardContent className="px-0 pb-0">
          <DataTable
            columns={columns}
            data={displayData}
            onEdit={handleEdit}
            onDelete={handleDelete}
            sortConfig={sortConfig}
            onSort={(key) => setSortConfig(key as keyof NotificationStatusItem)}
            isLoading={loading}
          />
        </CardContent>
      </Card>

      <Modal
        isOpen={isModalOpen}
        onClose={() => setIsModalOpen(false)}
        title={
          editingItem
            ? t("common.edit") + " " + t("menu.notificationStatus")
            : t("common.add") + " " + t("menu.notificationStatus")
        }
        size="md"
      >
        <form onSubmit={handleSubmit} className="space-y-4">
          {submitError && (
            <div className="p-3 bg-destructive/10 border border-destructive rounded-md">
              <p className="text-sm text-destructive">{submitError}</p>
            </div>
          )}
          <div className="space-y-2">
            <label className="text-sm font-medium">
              {t("notificationStatus.form.name")} *
            </label>
            <Input
              type="text"
              value={formData.name}
              onChange={(e: ChangeEvent<HTMLInputElement>) =>
                setFormData((f) => ({ ...f, name: e.target.value }))
              }
              placeholder={t("notificationStatus.form.namePlaceholder")}
              required
            />
          </div>
          <div className="grid grid-cols-2 gap-3">
            <div className="space-y-2">
              <label className="text-sm font-medium">
                {t("common.form.nameEn")}
              </label>
              <Input
                type="text"
                value={formData.name_en}
                onChange={(e: ChangeEvent<HTMLInputElement>) =>
                  setFormData((f) => ({ ...f, name_en: e.target.value }))
                }
                placeholder={t("common.form.nameEnPlaceholder")}
              />
            </div>
            <div className="space-y-2">
              <label className="text-sm font-medium">
                {t("common.form.nameId")}
              </label>
              <Input
                type="text"
                value={formData.name_id}
                onChange={(e: ChangeEvent<HTMLInputElement>) =>
                  setFormData((f) => ({ ...f, name_id: e.target.value }))
                }
                placeholder={t("common.form.nameIdPlaceholder")}
              />
            </div>
          </div>
          <div className="flex gap-2 justify-end pt-4">
            <Button
              type="button"
              variant="outline"
              onClick={() => setIsModalOpen(false)}
              disabled={submitLoading}
            >
              {t("notificationStatus.form.cancel")}
            </Button>
            <Button
              type="submit"
              disabled={submitLoading || !formData.name.trim()}
            >
              {submitLoading
                ? t("notificationStatus.form.saving")
                : editingItem
                  ? t("notificationStatus.form.update")
                  : t("notificationStatus.form.create")}
            </Button>
          </div>
        </form>
      </Modal>

      <ConfirmDialog
        isOpen={confirmOpen}
        title={t("notificationStatus.deleteConfirm")}
        description={t("notificationStatus.deleteConfirm")}
        onConfirm={confirmDelete}
        onClose={() => setConfirmOpen(false)}
      />
    </div>
  );
}
