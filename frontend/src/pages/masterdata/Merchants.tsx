import { useEffect, useState, type FormEvent, type ChangeEvent } from "react";
import { useTranslation } from "react-i18next";
import { useMerchantStore } from "../../stores/merchantStore";
import type { Merchant } from "../../stores/merchantStore";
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
import { exportToExcel, formatMerchantsForExport, getExportDateSuffix } from "../../lib/excelExport";
import { SmartphoneMockupPreview } from "../../components/masterdata/SmartphoneMockupPreview";

interface FormData {
  name: string;
  description?: string;
  icon_logo?: string;
  color?: string;
}

const defaultFormData: FormData = { name: "", description: "", icon_logo: "", color: "#2563EB" };

export function Merchants() {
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
  } = useMerchantStore();

  const [searchQuery, setSearchQuery] = useState("");
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingItem, setEditingItem] = useState<Merchant | null>(null);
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

  const handleEdit = (item: Merchant) => {
    setEditingItem(item);
    setFormData({
      name: item.name || "",
      description: item.description || "",
      icon_logo: item.icon_logo || "",
      color: "#2563EB",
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
      const payload = {
        name: formData.name,
        description: formData.description,
        icon_logo: formData.icon_logo,
      };
      if (editingItem) {
        await updateItem(editingItem.id, payload);
      } else {
        await createItem(payload);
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

  const columns: Column<Merchant>[] = [
    {
      key: "id",
      label: "ID",
      render: (value) => <CopyableId value={String(value)} truncate={8} label="ID" />,
    },
    { key: "name", label: "Name", sortable: true, align: "left" },
    { key: "description", label: "Description", align: "left" },
    { key: "icon_logo", label: "Icon Logo", align: "center" },
  ];

  const handleExport = () => {
    const dataToExport = searchQuery ? displayData : items;
    exportToExcel({
      filename: `peggy-merchants-${getExportDateSuffix()}`,
      sheets: [
        {
          sheetName: "Merchants",
          data: formatMerchantsForExport(dataToExport),
        },
      ],
    });
  };

  return (
    <div className="space-y-8">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold tracking-tight">Merchants</h1>
          <p className="text-muted-foreground mt-2">Manage merchants</p>
        </div>
        <div className="flex items-center gap-2">
          <ExportExcelButton onExport={handleExport} count={displayData.length} />
          <Button onClick={handleAddNew} className="gap-2">
            <Plus size={18} />
            Add Merchant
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
              <p className="font-semibold text-destructive">Error</p>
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
            placeholder="Search merchants..."
          />
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>All Merchants</CardTitle>
          <CardDescription>
            Showing {displayData.length} of {items.length} merchants
          </CardDescription>
        </CardHeader>
        <CardContent className="px-0 pb-0">
          <DataTable
            columns={columns}
            data={displayData}
            onEdit={handleEdit}
            onDelete={handleDelete}
            sortConfig={sortConfig}
            onSort={(key) => setSortConfig(key as keyof Merchant)}
            isLoading={loading}
          />
        </CardContent>
      </Card>

      <Modal
        isOpen={isModalOpen}
        onClose={() => setIsModalOpen(false)}
        title={editingItem ? "Edit Merchant" : "Add Merchant"}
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
              <label className="text-sm font-medium">Name *</label>
              <Input
                type="text"
                value={formData.name}
                onChange={(e: ChangeEvent<HTMLInputElement>) =>
                  setFormData({ ...formData, name: e.target.value })
                }
                placeholder="Enter merchant name (e.g. Starbucks, Tokopedia)"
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
                placeholder="Enter description (e.g. Verified Coffee & Beverage • QRIS)"
              />
            </div>

            {/* Brand / Theme Hex Color Picker */}
            <div className="space-y-2">
              <div className="flex items-center justify-between">
                <label className="text-sm font-medium">Brand Hex Color</label>
                <span className="text-xs font-mono text-muted-foreground">{formData.color || "#2563EB"}</span>
              </div>
              <div className="flex items-center gap-3">
                <input
                  type="color"
                  value={formData.color || "#2563EB"}
                  onChange={(e) => setFormData({ ...formData, color: e.target.value })}
                  className="w-10 h-10 rounded-lg cursor-pointer border border-input p-1 bg-background flex-shrink-0"
                />
                <Input
                  type="text"
                  value={formData.color || "#2563EB"}
                  onChange={(e: ChangeEvent<HTMLInputElement>) =>
                    setFormData({ ...formData, color: e.target.value })
                  }
                  placeholder="#2563EB"
                  className="font-mono text-sm"
                />
              </div>
            </div>

            <div className="space-y-2">
              <label className="text-sm font-medium">Icon Logo URL</label>
              <Input
                type="text"
                value={formData.icon_logo}
                onChange={(e: ChangeEvent<HTMLInputElement>) =>
                  setFormData({ ...formData, icon_logo: e.target.value })
                }
                placeholder="https://..."
              />
            </div>

            <div className="flex gap-2 justify-end pt-4 border-t border-border/40">
              <Button
                type="button"
                variant="outline"
                onClick={() => setIsModalOpen(false)}
                disabled={submitLoading}
              >
                Cancel
              </Button>
              <Button
                type="submit"
                disabled={submitLoading || !formData.name.trim()}
              >
                {submitLoading ? "Saving..." : editingItem ? "Update" : "Create"}
              </Button>
            </div>
          </form>

          {/* Real-time Smartphone Canvas Mockup */}
          <div className="lg:col-span-5 flex justify-center sticky top-0 bg-muted/20 p-4 rounded-2xl border border-border/40">
            <SmartphoneMockupPreview
              mode="merchant"
              name={formData.name}
              description={formData.description}
              icon={formData.icon_logo}
              color={formData.color || "#2563EB"}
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

export default Merchants;
