import { useEffect, useState, type FormEvent, type ChangeEvent } from "react";
import { useTranslation } from "react-i18next";
import { useSubcategoryStore } from "../../stores/subcategoryStore";
import type { Subcategory } from "../../stores/subcategoryStore";
import { useCategoryStore } from "../../stores/categoryStore";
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
import { exportToExcel, formatSubcategoriesForExport, getExportDateSuffix } from "../../lib/excelExport";

interface FormData {
  name: string;
  category_id: string;
  is_essential: boolean;
}

const defaultFormData: FormData = {
  name: "",
  category_id: "",
  is_essential: false,
};

export function Subcategories() {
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
  } = useSubcategoryStore();

  const { categories, fetchCategories } = useCategoryStore();

  const [searchQuery, setSearchQuery] = useState("");
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingItem, setEditingItem] = useState<Subcategory | null>(null);
  const [formData, setFormData] = useState<FormData>(defaultFormData);
  const [submitLoading, setSubmitLoading] = useState(false);
  const [submitError, setSubmitError] = useState("");
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [pendingDeleteId, setPendingDeleteId] = useState<
    string | number | null
  >(null);

  useEffect(() => {
    fetchItems();
    fetchCategories();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // All categories as candidates for category_id
  const categoryCandidates = categories;

  const displayData = searchQuery ? searchItems(searchQuery) : getSortedItems();

  const handleAddNew = () => {
    setEditingItem(null);
    setFormData(defaultFormData);
    setSubmitError("");
    setIsModalOpen(true);
  };

  const handleEdit = (item: Subcategory) => {
    setEditingItem(item);
    setFormData({
      name: item.name || "",
      category_id: item.category_id || "",
      is_essential: item.is_essential ?? false,
    });
    setSubmitError("");
    setIsModalOpen(true);
  };

  const handleDelete = async (id: string | number) => {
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

  const getCategoryName = (categoryId: string) => {
    const cat = categories.find((c) => c.id === categoryId);
    return cat ? cat.name : categoryId;
  };

  const columns: Column<Subcategory>[] = [
    {
      key: "id",
      label: "ID",
      render: (value) => (
        <span className="text-xs font-mono text-muted-foreground">
          {String(value).slice(0, 8)}&hellip;
        </span>
      ),
    },
    { key: "name", label: t("subcategories.columns.name"), sortable: true },
    {
      key: "category_id",
      label: t("subcategories.columns.category", { defaultValue: "Category" }),
      render: (value) => <span>{getCategoryName(String(value))}</span>,
    },
    {
      key: "is_essential",
      label: t("subcategories.columns.isEssential", {
        defaultValue: "Essential",
      }),
      render: (value) => (
        <span
          className={`inline-flex items-center px-2 py-0.5 rounded text-xs font-medium ${
            value ? "bg-blue-100 text-blue-800" : "bg-gray-100 text-gray-600"
          }`}
        >
          {value ? "Yes" : "No"}
        </span>
      ),
    },
  ];

  const handleExport = () => {
    const dataToExport = searchQuery ? displayData : items;
    const catMap = new Map<string, string>();
    categories.forEach((c) => catMap.set(c.id, c.name));
    exportToExcel({
      filename: `peggy-subcategories-${getExportDateSuffix()}`,
      sheets: [
        {
          sheetName: "Subcategories",
          data: formatSubcategoriesForExport(dataToExport, catMap),
        },
      ],
    });
  };

  return (
    <div className="space-y-8">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold tracking-tight">
            {t("subcategories.title")}
          </h1>
          <p className="text-muted-foreground mt-2">
            {t("subcategories.subtitle")}
          </p>
        </div>
        <div className="flex items-center gap-2">
          <ExportExcelButton onExport={handleExport} count={displayData.length} />
          <Button onClick={handleAddNew} className="gap-2">
            <Plus size={18} />
            {t("common.add") + " " + t("menu.subcategories")}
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
                {t("subcategories.error")}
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
            placeholder={t("subcategories.searchPlaceholder")}
          />
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>
            {t("common.all") + " " + t("menu.subcategories")}
          </CardTitle>
          <CardDescription>
            {t("common.showingCount", {
              count: displayData.length,
              total: items.length,
              entity: t("menu.subcategories"),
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
            onSort={(key) => setSortConfig(key as keyof Subcategory)}
            isLoading={loading}
          />
        </CardContent>
      </Card>

      <Modal
        isOpen={isModalOpen}
        onClose={() => setIsModalOpen(false)}
        title={
          editingItem
            ? t("common.edit") + " " + t("menu.subcategories")
            : t("common.add") + " " + t("menu.subcategories")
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
              {t("subcategories.form.name")} *
            </label>
            <Input
              type="text"
              value={formData.name}
              onChange={(e: ChangeEvent<HTMLInputElement>) =>
                setFormData({ ...formData, name: e.target.value })
              }
              placeholder={t("subcategories.form.namePlaceholder")}
              required
            />
          </div>
          <div className="space-y-2">
            <label className="text-sm font-medium">
              {t("subcategories.form.category", { defaultValue: "Category" })} *
            </label>
            <select
              value={formData.category_id}
              onChange={(e: ChangeEvent<HTMLSelectElement>) =>
                setFormData({ ...formData, category_id: e.target.value })
              }
              required
              className="w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
            >
              <option value="">
                {t("subcategories.form.categoryPlaceholder", {
                  defaultValue: "Select a category",
                })}
              </option>
              {categoryCandidates.map((c) => (
                <option key={c.id} value={c.id}>
                  {c.name}
                </option>
              ))}
            </select>
          </div>
          <div className="space-y-2">
            <label className="flex items-center gap-2 text-sm font-medium cursor-pointer">
              <input
                type="checkbox"
                checked={formData.is_essential}
                onChange={(e: ChangeEvent<HTMLInputElement>) =>
                  setFormData({ ...formData, is_essential: e.target.checked })
                }
                className="rounded border-input"
              />
              {t("subcategories.form.isEssential", {
                defaultValue: "Essential",
              })}
            </label>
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
              disabled={
                submitLoading || !formData.name.trim() || !formData.category_id
              }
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
        title={t("subcategories.deleteConfirm")}
        description={t("subcategories.deleteConfirm")}
        onConfirm={confirmDelete}
        onClose={() => setConfirmOpen(false)}
      />
    </div>
  );
}
