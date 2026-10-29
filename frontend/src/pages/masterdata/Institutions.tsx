import {
  useEffect,
  useState,
  useMemo,
  type FormEvent,
  type ChangeEvent,
} from "react";
import { useTranslation } from "react-i18next";
import { useInstitutionStore } from "../../stores/institutionStore";
import type { Institution } from "../../stores/institutionStore";
import { useInstitutionTypeStore } from "../../stores/institutionTypeStore";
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
import { exportToExcel, formatInstitutionsForExport, getExportDateSuffix } from "../../lib/excelExport";
import { SmartphoneMockupPreview } from "../../components/masterdata/SmartphoneMockupPreview";
import { IconAssetPicker } from "../../components/masterdata/IconAssetPicker";
import { prepareIcon, iconPreviewSource } from "../../lib/iconAssets";

interface InstitutionFormFields {
  name: string;
  code?: string;
  institution_type_id?: string;
  color?: string;
}

const defaultFormData: InstitutionFormFields = {
  name: "",
  code: "",
  institution_type_id: "",
  color: "#2563EB",
};

export function Institutions() {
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
  } = useInstitutionStore();

  const { items: institutionTypes, fetchItems: fetchInstitutionTypes } =
    useInstitutionTypeStore();

  const [searchQuery, setSearchQuery] = useState("");
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingItem, setEditingItem] = useState<Institution | null>(null);
  const [formData, setFormData] =
    useState<InstitutionFormFields>(defaultFormData);
  const [submitLoading, setSubmitLoading] = useState(false);
  const [submitError, setSubmitError] = useState("");
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [pendingDeleteId, setPendingDeleteId] = useState<
    string | number | null
  >(null);
  const [imagePreview, setImagePreview] = useState<string>("");
  const [iconBusy, setIconBusy] = useState(false);
  const [codeAutoSync, setCodeAutoSync] = useState(true);

  const toSlug = (value: string) =>
    value
      .toLowerCase()
      .trim()
      .replace(/[^a-z0-9\s-]/g, "")
      .replace(/[\s]+/g, "-")
      .replace(/-+/g, "-");

  useEffect(() => {
    fetchItems();
    fetchInstitutionTypes();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const displayData = searchQuery ? searchItems(searchQuery) : getSortedItems();

  const handleAddNew = () => {
    setEditingItem(null);
    setFormData(defaultFormData);
    setImagePreview("");
    setIconBusy(false);
    setCodeAutoSync(true);
    setSubmitError("");
    setIsModalOpen(true);
  };

  const getInstitutionTypeName = (id?: string) => {
    const t = institutionTypes.find((t) => t.id === id || t.name.toLowerCase() === id?.toLowerCase());
    return t ? t.name : id || "";
  };

  const handleEdit = (item: Institution) => {
    setEditingItem(item);
    setFormData({
      name: item.name || "",
      code: item.code || "",
      institution_type_id: item.institution_type_id || item.type || "",
      color: "#2563EB",
    });
    setImagePreview(item.icon_logo || "");
    setIconBusy(false);
    setCodeAutoSync(false);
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
        formData.institution_type_id !== (editingItem.institution_type_id || editingItem.type || "") ||
        imagePreview !== (editingItem.icon_logo || "") ||
        (formData.color && formData.color.toLowerCase() !== "#2563eb")
      );
    }
    return Boolean(
      formData.name.trim() ||
      formData.code.trim() ||
      formData.institution_type_id ||
      imagePreview ||
      (formData.color && formData.color.toLowerCase() !== "#2563eb")
    );
  }, [isModalOpen, editingItem, formData, imagePreview]);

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
      const fd = {
        name: formData.name,
        code: formData.code ?? "",
        type: institutionTypes.find(type => type.id === formData.institution_type_id)?.name.toLowerCase()
          ?? (formData.institution_type_id || editingItem?.type || "bank"),
        itemOrder: editingItem?.itemOrder ?? 0,
        iconLogo: await prepareIcon(imagePreview, editingItem?.icon_logo),
      };
      if (editingItem) {
        await updateItem(editingItem.id, fd);
      } else {
        await createItem(fd);
      }
      setIsModalOpen(false);
      setFormData(defaultFormData);
      setImagePreview("");
      setIconBusy(false);
    } catch (err) {
      const message = err instanceof Error ? err.message : "common.anErrorOccurred";
      setSubmitError(t(message, { defaultValue: message }));
    } finally {
      setSubmitLoading(false);
    }
  };

  const columns: Column<Institution>[] = [
    {
      key: "id",
      label: "ID",
      render: (value) => <CopyableId value={String(value)} truncate={8} label="ID" />,
    },
    { key: "name", label: "Name", sortable: true },
    { key: "code", label: "Code", sortable: true },
    { key: "icon_logo", label: t("iconAssets.preview"), render: value => typeof value === "string" && value
      ? <img src={iconPreviewSource(value)} alt={t("iconAssets.preview")} className="h-8 w-8 object-contain" />
      : "-" },
    {
      key: "institution_type_id",
      label: "Type",
      render: (value) => (
        <span>{getInstitutionTypeName(String(value || ""))}</span>
      ),
    },
  ];

  const handleExport = () => {
    const dataToExport = searchQuery ? displayData : items;
    const typeMap = new Map<string, string>();
    institutionTypes.forEach((t) => typeMap.set(t.id, t.name));
    exportToExcel({
      filename: `peggy-institutions-${getExportDateSuffix()}`,
      sheets: [
        {
          sheetName: "Institutions",
          data: formatInstitutionsForExport(dataToExport, typeMap),
        },
      ],
    });
  };

  return (
    <div className="space-y-8">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold tracking-tight">
            {t("menu.institutions")}
          </h1>
          <p className="text-muted-foreground mt-2">
            {t("institutions.subtitle")}
          </p>
        </div>
        <div className="flex items-center gap-2">
          <ExportExcelButton onExport={handleExport} count={displayData.length} />
          <Button onClick={handleAddNew} className="gap-2">
            <Plus size={18} />
            {t("common.add") + " " + t("menu.institutions")}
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
            placeholder={t("institutions.searchPlaceholder")}
          />
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>
            {t("common.all") + " " + t("menu.institutions")}
          </CardTitle>
          <CardDescription>
            {t("common.showingCount", {
              count: displayData.length,
              total: items.length,
              entity: t("menu.institutions"),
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
            onSort={(key) => setSortConfig(key as keyof Institution)}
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
            ? t("common.edit") + " " + t("menu.institutions")
            : t("common.add") + " " + t("menu.institutions")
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
              <label className="text-sm font-medium">Name *</label>
              <Input
                type="text"
                value={formData.name}
                onChange={(e: ChangeEvent<HTMLInputElement>) => {
                  const name = e.target.value;
                  setFormData((prev) => ({
                    ...prev,
                    name,
                    ...(codeAutoSync ? { code: toSlug(name) } : {}),
                  }));
                }}
                placeholder="Enter institution name (e.g. Bank Central Asia)"
                required
              />
            </div>
            <div className="space-y-2">
              <label className="text-sm font-medium">Code</label>
              <Input
                type="text"
                value={formData.code}
                onChange={(e: ChangeEvent<HTMLInputElement>) => {
                  setCodeAutoSync(false);
                  setFormData({ ...formData, code: e.target.value });
                }}
                placeholder="Institution code (e.g. BCA, MANDIRI)"
              />
            </div>
            <div className="space-y-2">
              <label className="text-sm font-medium">Institution Type</label>
              <select
                value={formData.institution_type_id}
                onChange={(e: ChangeEvent<HTMLSelectElement>) =>
                  setFormData({
                    ...formData,
                    institution_type_id: e.target.value,
                  })
                }
                className="w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
              >
                <option value="">Select institution type</option>
                {institutionTypes.map((t) => (
                  <option key={t.id} value={t.id}>
                    {t.name}
                  </option>
                ))}
              </select>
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

            <IconAssetPicker value={imagePreview} onChange={setImagePreview} onBusyChange={setIconBusy} />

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
                  : editingItem
                    ? t("common.update")
                    : t("common.create")}
              </Button>
            </div>
          </form>

          {/* Real-time Smartphone Canvas Mockup */}
          <div className="lg:col-span-5 flex justify-center sticky top-0 bg-muted/20 p-4 rounded-2xl border border-border/40">
            <SmartphoneMockupPreview
              mode="institution"
              name={formData.name}
              code={formData.code}
              institutionType={getInstitutionTypeName(formData.institution_type_id)}
              icon={imagePreview}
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

export default Institutions;
