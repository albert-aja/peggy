import { useEffect, useState, type FormEvent, type ChangeEvent } from "react";
import { useTranslation } from "react-i18next";
import { useCategoryStore } from "../../stores/categoryStore";
import type { Category } from "../../stores/categoryStore";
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
import { exportToExcel, formatCategoriesForExport, getExportDateSuffix } from "../../lib/excelExport";

interface CategoryFormData {
  name: string;
  type: "income" | "expense";
  sort_order: number;
  svg_path: string;
}

const defaultFormData: CategoryFormData = {
  name: "",
  type: "expense",
  sort_order: 0,
  svg_path: "",
};

export function Categories() {
  const { t } = useTranslation();
  const {
    categories,
    loading,
    error,
    sortConfig,
    fetchCategories,
    createCategory,
    updateCategory,
    deleteCategory,
    searchCategories,
    setSortConfig,
    getSortedCategories,
  } = useCategoryStore();

  const [searchQuery, setSearchQuery] = useState("");
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingCategory, setEditingCategory] = useState<Category | null>(null);
  const [formData, setFormData] = useState<CategoryFormData>(defaultFormData);
  const [submitLoading, setSubmitLoading] = useState(false);
  const [submitError, setSubmitError] = useState("");
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [pendingDeleteId, setPendingDeleteId] = useState<
    string | number | null
  >(null);

  useEffect(() => {
    fetchCategories();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const displayData = searchQuery
    ? searchCategories(searchQuery)
    : getSortedCategories();

  const handleAddNew = () => {
    setEditingCategory(null);
    setFormData(defaultFormData);
    setSubmitError("");
    setIsModalOpen(true);
  };

  const handleEdit = (category: Category) => {
    setEditingCategory(category);
    setFormData({
      name: category.name || "",
      type: category.type || "expense",
      sort_order: category.sort_order || 0,
      svg_path: category.svg_path || "",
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
      if (pendingDeleteId != null)
        await deleteCategory(String(pendingDeleteId));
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
      if (editingCategory) {
        await updateCategory(editingCategory.id, formData);
      } else {
        await createCategory(formData);
      }
      setIsModalOpen(false);
      setFormData(defaultFormData);
    } catch (err) {
      setSubmitError((err as Error).message || t("categories.anErrorOccurred"));
    } finally {
      setSubmitLoading(false);
    }
  };

  const columns: Column<Category>[] = [
    {
      key: "id",
      label: "ID",
      render: (value) => (
        <span className="text-xs font-mono text-muted-foreground">
          {String(value).slice(0, 8)}&hellip;
        </span>
      ),
    },
    { key: "name", label: "Name", sortable: true, align: "left" },
    {
      key: "type",
      label: "Type",
      sortable: true,
      render: (value) => (
        <span
          className={`inline-flex items-center px-2 py-0.5 rounded text-xs font-medium ${
            value === "income"
              ? "bg-green-100 text-green-800"
              : "bg-red-100 text-red-800"
          }`}
        >
          {value as string}
        </span>
      ),
    },
    { key: "sort_order", label: "Order", sortable: true, align: "right" },
    { key: "svg_path", label: "SVG Path" },
  ];

  const handleExport = () => {
    const dataToExport = searchQuery ? displayData : categories;
    exportToExcel({
      filename: `peggy-categories-${getExportDateSuffix()}`,
      sheets: [
        {
          sheetName: "Categories",
          data: formatCategoriesForExport(dataToExport),
        },
      ],
    });
  };

  return (
    <div className="space-y-8">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold tracking-tight">
            {t("categories.title")}
          </h1>
          <p className="text-muted-foreground mt-2">
            {t("categories.subtitle")}
          </p>
        </div>
        <div className="flex items-center gap-2">
          <ExportExcelButton onExport={handleExport} count={displayData.length} />
          <Button onClick={handleAddNew} className="gap-2">
            <Plus size={18} />
            {t("common.add") + " " + t("menu.categories")}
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
                {t("categories.error")}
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
            placeholder={t("categories.searchPlaceholder")}
          />
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>{t("common.all") + " " + t("menu.categories")}</CardTitle>
          <CardDescription>
            {t("common.showingCount", {
              count: displayData.length,
              total: categories.length,
              entity: t("menu.categories"),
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
            onSort={(key) => setSortConfig(key as keyof Category)}
            isLoading={loading}
          />
        </CardContent>
      </Card>

      <Modal
        isOpen={isModalOpen}
        onClose={() => setIsModalOpen(false)}
        title={
          editingCategory
            ? t("common.edit") + " " + t("menu.categories")
            : t("common.add") + " " + t("menu.categories")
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
              {t("categories.form.name")} *
            </label>
            <Input
              type="text"
              value={formData.name}
              onChange={(e: ChangeEvent<HTMLInputElement>) =>
                setFormData({ ...formData, name: e.target.value })
              }
              placeholder={t("categories.form.namePlaceholder")}
              required
            />
          </div>
          <div className="space-y-2">
            <label className="text-sm font-medium">
              {t("categories.form.type")} *
            </label>
            <select
              className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
              value={formData.type}
              onChange={(e: ChangeEvent<HTMLSelectElement>) =>
                setFormData({
                  ...formData,
                  type: e.target.value as "income" | "expense",
                })
              }
              required
            >
              <option value="expense">{t("categories.form.expense")}</option>
              <option value="income">{t("categories.form.income")}</option>
            </select>
          </div>
          <div className="grid grid-cols-2 gap-4">
            <div className="space-y-2">
              <label className="text-sm font-medium">
                {t("categories.form.svgPath", { defaultValue: "SVG Path" })}
              </label>
              <Input
                type="text"
                value={formData.svg_path}
                onChange={(e: ChangeEvent<HTMLInputElement>) =>
                  setFormData({ ...formData, svg_path: e.target.value })
                }
                placeholder="/assets/icons/category-foo.svg"
              />
            </div>
          </div>
          <div className="space-y-2">
            <label className="text-sm font-medium">
              {t("categories.form.sortOrder")}
            </label>
            <Input
              type="number"
              value={formData.sort_order}
              onChange={(e: ChangeEvent<HTMLInputElement>) =>
                setFormData({ ...formData, sort_order: Number(e.target.value) })
              }
              placeholder={t("categories.form.sortOrderPlaceholder")}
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
                : editingCategory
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

export default Categories;
