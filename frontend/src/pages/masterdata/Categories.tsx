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
import { CopyableId } from "../../components/CopyButton";
import { SearchBar } from "../../components/SearchBar";
import { Modal } from "../../components/Modal";
import { Input } from "../../components/Input";
import { ConfirmDialog } from "../../components/ConfirmDialog";
import { AlertCircle, Plus } from "lucide-react";
import { ExportExcelButton } from "../../components/ExportExcelButton";
import { exportToExcel, formatCategoriesForExport, getExportDateSuffix } from "../../lib/excelExport";
import { SmartphoneMockupPreview } from "../../components/masterdata/SmartphoneMockupPreview";
import { IconAssetPicker } from "../../components/masterdata/IconAssetPicker";
import { prepareIcon, iconPreviewSource } from "../../lib/iconAssets";
import { useTableState } from "../../hooks/useTableState";
import { TableStateIndicator } from "../../components/TableStateIndicator";
import { useMemo } from "react";

interface CategoryFormData {
  name: string;
  type: "income" | "expense";
  sort_order: number;
  svg_path: string;
  color: string;
}

const defaultFormData: CategoryFormData = {
  name: "",
  type: "expense",
  sort_order: 0,
  svg_path: "",
  color: "#3B82F6",
};

export function Categories() {
  const { t } = useTranslation();
  const {
    categories,
    loading,
    error,
    fetchCategories,
    createCategory,
    updateCategory,
    deleteCategory,
    searchCategories,
    getSortedCategories,
  } = useCategoryStore();

  const {
    search: searchQuery,
    setSearch: setSearchQuery,
    sortConfig,
    onSort: handleTableSort,
    resetTableState,
    isPreserved,
    tableStateProps,
  } = useTableState({
    tableId: "masterdata_categories",
    defaultSearch: "",
    defaultSort: { key: "sort_order", direction: "asc" },
  });

  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingCategory, setEditingCategory] = useState<Category | null>(null);
  const [formData, setFormData] = useState<CategoryFormData>(defaultFormData);
  const [submitLoading, setSubmitLoading] = useState(false);
  const [submitError, setSubmitError] = useState("");
  const [iconBusy, setIconBusy] = useState(false);
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [pendingDeleteId, setPendingDeleteId] = useState<
    string | number | null
  >(null);

  useEffect(() => {
    fetchCategories();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const displayData = useMemo(() => {
    let result = searchQuery ? searchCategories(searchQuery) : categories;
    if (sortConfig.key) {
      result = [...result].sort((a, b) => {
        const aVal = (a as unknown as Record<string, unknown>)[sortConfig.key];
        const bVal = (b as unknown as Record<string, unknown>)[sortConfig.key];
        if (typeof aVal === "string") {
          return sortConfig.direction === "asc"
            ? aVal.localeCompare(String(bVal ?? ""))
            : String(bVal ?? "").localeCompare(aVal);
        }
        return sortConfig.direction === "asc"
          ? (Number(aVal) || 0) - (Number(bVal) || 0)
          : (Number(bVal) || 0) - (Number(aVal) || 0);
      });
    }
    return result;
  }, [searchQuery, categories, sortConfig, searchCategories]);

  const handleAddNew = () => {
    setIconBusy(false);
    setEditingCategory(null);
    setFormData(defaultFormData);
    setSubmitError("");
    setIsModalOpen(true);
  };

  const handleEdit = (category: Category) => {
    setIconBusy(false);
    setEditingCategory(category);
    setFormData({
      name: category.name || "",
      type: category.type || "expense",
      sort_order: category.sort_order || 0,
      svg_path: category.svg_path || "",
      color: category.type === "income" ? "#10B981" : "#3B82F6",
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
  const isFormDirty = useMemo(() => {
    if (!isModalOpen) return false;
    if (editingCategory) {
      return (
        formData.name !== (editingCategory.name || "") ||
        formData.type !== (editingCategory.type || "expense") ||
        formData.sort_order !== (editingCategory.sort_order || 0) ||
        formData.svg_path !== (editingCategory.svg_path || "")
      );
    }
    return (
      formData.name.trim().length > 0 ||
      formData.svg_path.length > 0 ||
      formData.sort_order !== 0 ||
      formData.type !== defaultFormData.type
    );
  }, [isModalOpen, editingCategory, formData]);

  const handleCancel = () => {
    if (isFormDirty) {
      if (window.confirm("Discard unsaved changes? Any edits you made will be lost.")) {
        setIsModalOpen(false);
      }
    } else {
      setIsModalOpen(false);
    }
  };

  const handleSubmit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    if (iconBusy) return;
    setSubmitLoading(true);
    setSubmitError("");
    try {
      const payload = {
        name: formData.name,
        type: formData.type,
        sort_order: formData.sort_order,
        svg_path: await prepareIcon(formData.svg_path, editingCategory?.svg_path),
      };
      if (editingCategory) {
        await updateCategory(editingCategory.id, payload);
      } else {
        await createCategory(payload);
      }
      setIsModalOpen(false);
      setFormData(defaultFormData);
    } catch (err) {
      const message = err instanceof Error ? err.message : "categories.anErrorOccurred";
      setSubmitError(t(message, { defaultValue: message }));
    } finally {
      setSubmitLoading(false);
    }
  };

  const columns: Column<Category>[] = [
    {
      key: "id",
      label: "ID",
      render: (value) => <CopyableId value={String(value)} truncate={8} label="ID" />,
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
    { key: "svg_path", label: t("iconAssets.preview"), render: value => typeof value === "string" && value
      ? <img src={iconPreviewSource(value)} alt={t("iconAssets.preview")} className="h-8 w-8 object-contain" />
      : "-" },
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
          <div className="px-6 pb-2">
            <TableStateIndicator
              isPreserved={isPreserved}
              search={searchQuery}
              sortKey={sortConfig.key}
              defaultSortKey="sort_order"
              sortDir={sortConfig.direction}
              page={tableStateProps.page}
              pageSize={tableStateProps.pageSize}
              onReset={resetTableState}
              onClearSearch={() => setSearchQuery("")}
            />
          </div>
          <DataTable
            columns={columns}
            data={displayData}
            onEdit={handleEdit}
            onDelete={handleDelete}
            isLoading={loading}
            tableId="masterdata_categories"
            {...tableStateProps}
          />
        </CardContent>
      </Card>

      <Modal
        isOpen={isModalOpen}
        onClose={() => setIsModalOpen(false)}
        isDirty={isFormDirty}
        title={
          editingCategory
            ? t("common.edit") + " " + t("menu.categories")
            : t("common.add") + " " + t("menu.categories")
        }
        size="4xl"
      >
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-start">
          {/* Form Side */}
          <form onSubmit={handleSubmit} className="lg:col-span-7 space-y-4">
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
                onChange={(e: ChangeEvent<HTMLSelectElement>) => {
                  const newType = e.target.value as "income" | "expense";
                  setFormData({
                    ...formData,
                    type: newType,
                    // Smart default color adjustment if user hasn't heavily modified
                    color: newType === "income" ? "#10B981" : formData.color === "#10B981" ? "#3B82F6" : formData.color,
                  });
                }}
                required
              >
                <option value="expense">{t("categories.form.expense")}</option>
                <option value="income">{t("categories.form.income")}</option>
              </select>
            </div>

            {/* Brand / Theme Hex Color Picker */}
            <div className="space-y-2">
              <div className="flex items-center justify-between">
                <label className="text-sm font-medium">Brand Hex Color</label>
                <span className="text-xs font-mono text-muted-foreground">{formData.color}</span>
              </div>
              <div className="flex items-center gap-3">
                <input
                  type="color"
                  value={formData.color}
                  onChange={(e) => setFormData({ ...formData, color: e.target.value })}
                  className="w-10 h-10 rounded-lg cursor-pointer border border-input p-1 bg-background flex-shrink-0"
                />
                <Input
                  type="text"
                  value={formData.color}
                  onChange={(e: ChangeEvent<HTMLInputElement>) =>
                    setFormData({ ...formData, color: e.target.value })
                  }
                  placeholder="#3B82F6"
                  className="font-mono text-sm"
                />
              </div>
            </div>

            <IconAssetPicker value={formData.svg_path}
              onChange={svg_path => setFormData(current => ({ ...current, svg_path }))}
              onBusyChange={setIconBusy} />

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

            <div className="flex gap-2 justify-end pt-4 border-t border-border/40">
              <Button
                type="button"
                variant="outline"
                onClick={handleCancel}
                disabled={submitLoading}
              >
                {t("common.cancel")}
              </Button>
              <Button
                type="submit"
                disabled={submitLoading || iconBusy || !formData.name.trim()}
              >
                {submitLoading
                  ? t("common.saving")
                  : editingCategory
                    ? t("common.update")
                    : t("common.create")}
              </Button>
            </div>
          </form>

          {/* Real-time Smartphone Canvas Mockup */}
          <div className="lg:col-span-5 flex justify-center sticky top-0 bg-muted/20 p-4 rounded-2xl border border-border/40">
            <SmartphoneMockupPreview
              mode="category"
              name={formData.name}
              type={formData.type}
              icon={formData.svg_path}
              color={formData.color}
              onColorChange={(hex) => setFormData({ ...formData, color: hex })}
            />
          </div>
        </div>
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
