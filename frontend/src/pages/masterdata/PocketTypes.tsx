import { useEffect, useState, useMemo, type FormEvent, type ChangeEvent } from "react";
import { useTranslation } from "react-i18next";
import { usePocketTypeStore } from "../../stores/pocketTypeStore";
import type { PocketType } from "../../stores/pocketTypeStore";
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
import { exportToExcel, formatPocketTypesForExport, getExportDateSuffix } from "../../lib/excelExport";

interface FormData {
  name: string;
  description?: string;
  icon?: string;
  color?: string;
}

const defaultFormData: FormData = {
  name: "",
  description: "",
  icon: "",
  color: "",
};

export function PocketTypes() {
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
  } = usePocketTypeStore();

  const [searchQuery, setSearchQuery] = useState("");
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingItem, setEditingItem] = useState<PocketType | null>(null);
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

  const displayData = searchQuery ? searchItems(searchQuery) : getSortedItems();

  const handleAddNew = () => {
    setEditingItem(null);
    setFormData(defaultFormData);
    setSubmitError("");
    setIsModalOpen(true);
  };

  const handleEdit = (item: PocketType) => {
    setEditingItem(item);
    setFormData({
      name: item.name || "",
      description: item.description || "",
      icon: item.icon || "",
      color: item.color || "",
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

  const isFormDirty = useMemo(() => {
    if (!isModalOpen) return false;
    if (editingItem) {
      return (
        formData.name !== (editingItem.name || "") ||
        formData.code !== (editingItem.code || "") ||
        formData.description !== (editingItem.description || "")
      );
    }
    return Boolean(
      formData.name.trim() ||
      formData.code.trim() ||
      formData.description.trim()
    );
  }, [isModalOpen, editingItem, formData]);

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

  const columns: Column<PocketType>[] = [
    {
      key: "id",
      label: "ID",
      render: (value) => <CopyableId value={String(value)} truncate={8} label="ID" />,
    },
    { key: "name", label: "Name", sortable: true, align: "left" },
    { key: "description", label: "Description", align: "left" },
    {
      key: "color",
      label: "Color",
      render: (value) =>
        value ? (
          <span className="flex items-center gap-1.5">
            <span
              className="inline-block w-4 h-4 rounded-full border"
              style={{ backgroundColor: value as string }}
            />
            <span className="text-xs">{value as string}</span>
          </span>
        ) : null,
    },
    { key: "icon", label: "Icon", align: "center" },
  ];

  const handleExport = () => {
    const dataToExport = searchQuery ? displayData : items;
    exportToExcel({
      filename: `peggy-pocket-types-${getExportDateSuffix()}`,
      sheets: [
        {
          sheetName: "Pocket Types",
          data: formatPocketTypesForExport(dataToExport),
        },
      ],
    });
  };

  return (
    <div className="space-y-8">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold tracking-tight">
            {t("menu.pocketTypes")}
          </h1>
          <p className="text-muted-foreground mt-2">
            {t("pocketTypes.subtitle")}
          </p>
        </div>
        <div className="flex items-center gap-2">
          <ExportExcelButton onExport={handleExport} count={displayData.length} />
          <Button onClick={handleAddNew} className="gap-2">
            <Plus size={18} />
            {t("common.add") + " " + t("menu.pocketTypes")}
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
            placeholder={t("pocketTypes.searchPlaceholder")}
          />
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>{t("common.all") + " " + t("menu.pocketTypes")}</CardTitle>
          <CardDescription>
            {t("common.showingCount", {
              count: displayData.length,
              total: items.length,
              entity: t("menu.pocketTypes"),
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
            onSort={(key) => setSortConfig(key as keyof PocketType)}
            isLoading={loading}
          />
        </CardContent>
      </Card>

      <Modal
        isOpen={isModalOpen}
        onClose={() => setIsModalOpen(false)}
        isDirty={isFormDirty}
        title={
          editingItem
            ? t("common.edit") + " " + t("menu.pocketTypes")
            : t("common.add") + " " + t("menu.pocketTypes")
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
            <label className="text-sm font-medium">Name *</label>
            <Input
              type="text"
              value={formData.name}
              onChange={(e: ChangeEvent<HTMLInputElement>) =>
                setFormData({ ...formData, name: e.target.value })
              }
              placeholder="Enter pocket type name"
              required
            />
          </div>
          <div className="space-y-2">
            <label className="text-sm font-medium">Description</label>
            <Input
              type="text"
              value={formData.description}
              onChange={(e: ChangeEvent<HTMLInputElement>) =>
                setFormData({ ...formData, description: e.target.value })
              }
              placeholder="Enter description"
            />
          </div>
          <div className="grid grid-cols-2 gap-4">
            <div className="space-y-2">
              <label className="text-sm font-medium">Icon</label>
              <Input
                type="text"
                value={formData.icon}
                onChange={(e: ChangeEvent<HTMLInputElement>) =>
                  setFormData({ ...formData, icon: e.target.value })
                }
                placeholder="Icon name"
              />
            </div>
            <div className="space-y-2">
              <label className="text-sm font-medium">Color</label>
              <Input
                type="text"
                value={formData.color}
                onChange={(e: ChangeEvent<HTMLInputElement>) =>
                  setFormData({ ...formData, color: e.target.value })
                }
                placeholder="#000000"
              />
            </div>
          </div>
          <div className="flex gap-2 justify-end pt-4">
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

export default PocketTypes;
