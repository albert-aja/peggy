import {
  useEffect,
  useState,
  useRef,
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
import { SearchBar } from "../../components/SearchBar";
import { Modal } from "../../components/Modal";
import { Input } from "../../components/Input";
import { ConfirmDialog } from "../../components/ConfirmDialog";
import { AlertCircle, Plus } from "lucide-react";
import { ExportExcelButton } from "../../components/ExportExcelButton";
import { exportToExcel, formatInstitutionsForExport, getExportDateSuffix } from "../../lib/excelExport";

interface InstitutionFormFields {
  name: string;
  code?: string;
  institution_type_id?: string;
}

const defaultFormData: InstitutionFormFields = {
  name: "",
  code: "",
  institution_type_id: "",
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
  const [logoFile, setLogoFile] = useState<File | null>(null);
  const [codeAutoSync, setCodeAutoSync] = useState(true);
  const fileInputRef = useRef<HTMLInputElement>(null);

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
    setLogoFile(null);
    setCodeAutoSync(true);
    setSubmitError("");
    setIsModalOpen(true);
  };

  const getInstitutionTypeName = (id?: string) => {
    const t = institutionTypes.find((t) => t.id === id);
    return t ? t.name : id || "";
  };

  const handleEdit = (item: Institution) => {
    setEditingItem(item);
    setFormData({
      name: item.name || "",
      code: item.code || "",
      institution_type_id: item.institution_type_id || "",
    });
    setImagePreview(item.icon_logo || "");
    setLogoFile(null);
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

  const handleSubmit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setSubmitLoading(true);
    setSubmitError("");
    try {
      const fd = new FormData();
      fd.append("name", formData.name);
      if (formData.code) fd.append("code", formData.code);
      if (formData.institution_type_id)
        fd.append("institution_type_id", formData.institution_type_id);
      if (logoFile) fd.append("icon_logo", logoFile);
      if (editingItem) {
        await updateItem(editingItem.id, fd);
      } else {
        await createItem(fd);
      }
      setIsModalOpen(false);
      setFormData(defaultFormData);
      setImagePreview("");
      setLogoFile(null);
    } catch (err) {
      setSubmitError(
        (err as Error).message ||
          t("common.anErrorOccurred", { defaultValue: "An error occurred" }),
      );
    } finally {
      setSubmitLoading(false);
    }
  };

  const columns: Column<Institution>[] = [
    {
      key: "id",
      label: "ID",
      render: (value) => (
        <span className="text-xs font-mono text-muted-foreground">
          {String(value).slice(0, 8)}&hellip;
        </span>
      ),
    },
    { key: "name", label: "Name", sortable: true },
    { key: "code", label: "Code", sortable: true },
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
        title={
          editingItem
            ? t("common.edit") + " " + t("menu.institutions")
            : t("common.add") + " " + t("menu.institutions")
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
              onChange={(e: ChangeEvent<HTMLInputElement>) => {
                const name = e.target.value;
                setFormData((prev) => ({
                  ...prev,
                  name,
                  ...(codeAutoSync ? { code: toSlug(name) } : {}),
                }));
              }}
              placeholder="Enter institution name"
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
              placeholder="Institution code"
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
          <div className="space-y-2">
            <label className="text-sm font-medium">Icon / Logo</label>
            <input
              ref={fileInputRef}
              type="file"
              accept="image/*"
              className="hidden"
              onChange={(e: ChangeEvent<HTMLInputElement>) => {
                const file = e.target.files?.[0];
                if (!file) return;
                setLogoFile(file);
                setImagePreview(URL.createObjectURL(file));
              }}
            />
            <div className="flex items-center gap-4">
              <Button
                type="button"
                variant="outline"
                onClick={() => fileInputRef.current?.click()}
              >
                Choose Image
              </Button>
              {imagePreview && (
                <button
                  type="button"
                  className="text-xs text-muted-foreground underline"
                  onClick={() => {
                    setImagePreview("");
                    setLogoFile(null);
                    if (fileInputRef.current) fileInputRef.current.value = "";
                  }}
                >
                  Remove
                </button>
              )}
            </div>
            {imagePreview && (
              <div className="mt-2 rounded-md border border-input overflow-hidden w-24 h-24 flex items-center justify-center bg-muted">
                <img
                  src={imagePreview}
                  alt="Preview"
                  className="object-contain w-full h-full"
                />
              </div>
            )}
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

export default Institutions;
