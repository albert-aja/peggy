import { useEffect, useState, type FormEvent, type ChangeEvent } from "react";
import { useTranslation } from "react-i18next";
import { useMerchantTagStore } from "../../stores/merchantTagStore";
import type { MerchantTag } from "../../stores/merchantTagStore";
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
import { SearchBar } from "../../components/SearchBar";
import { Modal } from "../../components/Modal";
import { Input } from "../../components/Input";
import { ConfirmDialog } from "../../components/ConfirmDialog";
import { AlertCircle, Plus } from "lucide-react";
import { ExportExcelButton } from "../../components/ExportExcelButton";
import { exportToExcel, formatMerchantTagsForExport, getExportDateSuffix } from "../../lib/excelExport";

interface FormData {
  name: string;
  description?: string;
}

const defaultFormData: FormData = { name: "", description: "" };

export function MerchantTags() {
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
  } = useMerchantTagStore();

  const [searchQuery, setSearchQuery] = useState("");
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingItem, setEditingItem] = useState<MerchantTag | null>(null);
  const [formData, setFormData] = useState<FormData>(defaultFormData);
  const [submitLoading, setSubmitLoading] = useState(false);
  const [submitError, setSubmitError] = useState("");
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [pendingDeleteId, setPendingDeleteId] = useState<string | null>(null);

  useEffect(() => {
    fetchItems();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const displayData = searchQuery ? searchItems(searchQuery) : getSortedItems();

  const handleAddNew = () => {
    setEditingItem(null);
    setFormData(defaultFormData);
    setSubmitError("");
    setIsModalOpen(true);
  };

  const handleEdit = (item: MerchantTag) => {
    setEditingItem(item);
    setFormData({
      name: item.name || "",
      description: item.description || "",
    });
    setSubmitError("");
    setIsModalOpen(true);
  };

  const handleDelete = async (id: string | number) => {
    setPendingDeleteId(String(id));
    setConfirmOpen(true);
  };

  const confirmDelete = async () => {
    try {
      if (pendingDeleteId != null) await deleteItem(pendingDeleteId);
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
      if (editingItem) {
        await updateItem(editingItem.id, formData);
      } else {
        await createItem(formData);
      }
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

  const columns: Column<MerchantTag>[] = [
    {
      key: "id",
      label: t("merchantTags.columns.id"),
      render: (value) => (
        <span className="text-xs font-mono text-muted-foreground">
          {String(value).slice(0, 8)}&hellip;
        </span>
      ),
    },
    { key: "name", label: t("merchantTags.columns.name"), sortable: true },
    { key: "description", label: t("merchantTags.columns.description") },
  ];

  const handleExport = () => {
    const dataToExport = searchQuery ? displayData : items;
    exportToExcel({
      filename: `peggy-merchant-tags-${getExportDateSuffix()}`,
      sheets: [
        {
          sheetName: "Merchant Tags",
          data: formatMerchantTagsForExport(dataToExport),
        },
      ],
    });
  };

  return (
    <div className="space-y-8">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold tracking-tight">
            {t("menu.merchantTags")}
          </h1>
          <p className="text-muted-foreground mt-2">
            {t("merchantTags.subtitle")}
          </p>
        </div>
        <div className="flex items-center gap-2">
          <ExportExcelButton onExport={handleExport} count={displayData.length} />
          <Button onClick={handleAddNew} className="gap-2">
            <Plus size={18} />
            {t("common.add") + ' ' + t("menu.merchantTags")}
          </Button>
        </div>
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
                {t("common.error")}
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
            placeholder={t("merchantTags.searchPlaceholder")}
          />
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>{t("common.all") + ' ' + t("menu.merchantTags")}</CardTitle>
          <CardDescription>
            {t("common.showingCount", { count: displayData.length, total: items.length, entity: t("menu.merchantTags") })}
          </CardDescription>
        </CardHeader>
        <CardContent className="px-0 pb-0">
          <DataTable
            columns={columns}
            data={displayData}
            onEdit={handleEdit}
            onDelete={handleDelete}
            sortConfig={sortConfig}
            onSort={(key) => setSortConfig(key as keyof MerchantTag)}
            isLoading={loading}
          />
        </CardContent>
      </Card>

      <Modal
        isOpen={isModalOpen}
        onClose={() => setIsModalOpen(false)}
        title={editingItem ? t("common.edit") + ' ' + t("menu.merchantTags") : t("common.add") + ' ' + t("menu.merchantTags")}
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
              {t("merchantTags.form.name")} *
            </label>
            <Input
              type="text"
              value={formData.name}
              onChange={(e: ChangeEvent<HTMLInputElement>) =>
                setFormData({ ...formData, name: e.target.value })
              }
              placeholder={t("merchantTags.form.namePlaceholder")}
              required
            />
          </div>
          <div className="space-y-2">
            <label className="text-sm font-medium">
              {t("merchantTags.form.description")}
            </label>
            <Input
              type="text"
              value={formData.description}
              onChange={(e: ChangeEvent<HTMLInputElement>) =>
                setFormData({ ...formData, description: e.target.value })
              }
              placeholder={t("merchantTags.form.descriptionPlaceholder")}
            />
          </div>
          <div className="flex gap-2 justify-end pt-4">
            <Button
              type="button"
              variant="outline"
              onClick={() => setIsModalOpen(false)}
              disabled={submitLoading}
            >
              {t("common.cancel")}
            </Button>
            <Button
              type="submit"
              disabled={submitLoading || !formData.name.trim()}
            >
              {submitLoading
                ? t("common.saving")
                : editingItem
                  ? t("common.update")
                  : t("common.create")}
            </Button>
          </div>
        </form>
      </Modal>

      <ConfirmDialog
        isOpen={confirmOpen}
        title={t("common.deleteConfirm")}
        description={t("common.deleteConfirm")}
        onConfirm={confirmDelete}
        onClose={() => setConfirmOpen(false)}
      />
    </div>
  );
}

export default MerchantTags;
