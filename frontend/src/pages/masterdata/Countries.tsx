import { useEffect, useState, type FormEvent, type ChangeEvent } from "react";
import { useTranslation } from "react-i18next";
import { useCountryStore } from "../../stores/countryStore";
import type { Country } from "../../stores/countryStore";
import { useCurrencyStore } from "../../stores/currencyStore";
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
import { exportToExcel, formatCountriesForExport, getExportDateSuffix } from "../../lib/excelExport";

interface FormData {
  iso2_code: string;
  iso3_code?: string;
  name: string;
  currency_id?: string;
}

const defaultFormData: FormData = {
  iso2_code: "",
  iso3_code: "",
  name: "",
  currency_id: "",
};

export function Countries() {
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
  } = useCountryStore();

  const { items: currencies, fetchItems: fetchCurrencies } = useCurrencyStore();

  const [searchQuery, setSearchQuery] = useState("");
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingItem, setEditingItem] = useState<Country | null>(null);
  const [formData, setFormData] = useState<FormData>(defaultFormData);
  const [submitLoading, setSubmitLoading] = useState(false);
  const [submitError, setSubmitError] = useState("");
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [pendingDeleteId, setPendingDeleteId] = useState<
    string | number | null
  >(null);

  useEffect(() => {
    fetchItems();
    fetchCurrencies();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const displayData = searchQuery ? searchItems(searchQuery) : getSortedItems();

  const getCurrencyLabel = (id?: string) => {
    const c = currencies.find((c) => c.id === id);
    return c ? `${c.code} — ${c.name}` : id || "";
  };

  const handleAddNew = () => {
    setEditingItem(null);
    setFormData(defaultFormData);
    setSubmitError("");
    setIsModalOpen(true);
  };

  const handleEdit = (item: Country) => {
    setEditingItem(item);
    setFormData({
      iso2_code: item.iso2_code || "",
      iso3_code: item.iso3_code || "",
      name: item.name || "",
      currency_id: item.currency_id || "",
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
      const payload: Partial<Country> = {
        iso2_code: formData.iso2_code,
        iso3_code: formData.iso3_code || undefined,
        name: formData.name,
        currency_id: formData.currency_id || undefined,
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

  const columns: Column<Country>[] = [
    {
      key: "id",
      label: "ID",
      render: (value) => (
        <span className="text-xs font-mono text-muted-foreground">
          {String(value).slice(0, 8)}&hellip;
        </span>
      ),
    },
    {
      key: "iso2_code",
      label: "Flag",
      align: "center",
      render: (value) =>
        value ? (
          <img
            src={`https://flagcdn.com/w40/${String(value).toLowerCase()}.png`}
            alt={String(value)}
            className="h-5 rounded-sm mx-auto"
          />
        ) : null,
    },
    { key: "name", label: "Name", sortable: true, align: "left" },
    { key: "iso2_code", label: "ISO2", sortable: true, align: "center" },
    { key: "iso3_code", label: "ISO3", sortable: true, align: "center" },
    {
      key: "currency_id",
      label: "Currency",
      render: (value) => <span>{getCurrencyLabel(String(value || ""))}</span>,
    },
  ];

  const handleExport = () => {
    const dataToExport = searchQuery ? displayData : items;
    const currMap = new Map<string, { code: string; name: string }>();
    currencies.forEach((c) => currMap.set(c.id, { code: c.code, name: c.name }));
    exportToExcel({
      filename: `peggy-countries-${getExportDateSuffix()}`,
      sheets: [
        {
          sheetName: "Countries",
          data: formatCountriesForExport(dataToExport, currMap),
        },
      ],
    });
  };

  return (
    <div className="space-y-8">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold tracking-tight">{t('menu.countries')}</h1>
          <p className="text-muted-foreground mt-2">{t('countries.subtitle')}</p>
        </div>
        <div className="flex items-center gap-2">
          <ExportExcelButton onExport={handleExport} count={displayData.length} />
          <Button onClick={handleAddNew} className="gap-2">
            <Plus size={18} />
            {t('common.add') + ' ' + t('menu.countries')}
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
              <p className="font-semibold text-destructive">{t('common.error')}</p>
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
            placeholder={t('countries.searchPlaceholder')}
          />
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>{t('common.all') + ' ' + t('menu.countries')}</CardTitle>
          <CardDescription>
            {t('common.showingCount', { count: displayData.length, total: items.length, entity: t('menu.countries') })}
          </CardDescription>
        </CardHeader>
        <CardContent className="px-0 pb-0">
          <DataTable
            columns={columns}
            data={displayData}
            onEdit={handleEdit}
            onDelete={handleDelete}
            sortConfig={sortConfig}
            onSort={(key) => setSortConfig(key as keyof Country)}
            isLoading={loading}
          />
        </CardContent>
      </Card>

      <Modal
        isOpen={isModalOpen}
        onClose={() => setIsModalOpen(false)}
        title={editingItem ? t('common.edit') + ' ' + t('menu.countries') : t('common.add') + ' ' + t('menu.countries')}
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
              placeholder="Indonesia, United States..."
              required
            />
          </div>
          <div className="grid grid-cols-2 gap-4">
            <div className="space-y-2">
              <label className="text-sm font-medium">ISO2 Code *</label>
              <Input
                type="text"
                value={formData.iso2_code}
                onChange={(e: ChangeEvent<HTMLInputElement>) =>
                  setFormData({
                    ...formData,
                    iso2_code: e.target.value.toUpperCase().slice(0, 2),
                  })
                }
                placeholder="ID, US..."
                maxLength={2}
                required
              />
            </div>
            <div className="space-y-2">
              <label className="text-sm font-medium">ISO3 Code</label>
              <Input
                type="text"
                value={formData.iso3_code}
                onChange={(e: ChangeEvent<HTMLInputElement>) =>
                  setFormData({
                    ...formData,
                    iso3_code: e.target.value.toUpperCase().slice(0, 3),
                  })
                }
                placeholder="IDN, USA..."
                maxLength={3}
              />
            </div>
          </div>
          <div className="space-y-2">
            <label className="text-sm font-medium">Currency</label>
            <select
              value={formData.currency_id}
              onChange={(e: ChangeEvent<HTMLSelectElement>) =>
                setFormData({ ...formData, currency_id: e.target.value })
              }
              className="w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
            >
              <option value="">Select currency</option>
              {currencies.map((c) => (
                <option key={c.id} value={c.id}>
                  {c.code} — {c.name}
                </option>
              ))}
            </select>
          </div>
          <div className="flex gap-2 justify-end pt-4">
            <Button
              type="button"
              variant="outline"
              onClick={() => setIsModalOpen(false)}
              disabled={submitLoading}
            >
              {t('common.cancel')}
            </Button>
            <Button
              type="submit"
              disabled={submitLoading || !formData.iso2_code.trim() || !formData.name.trim()}
            >
              {submitLoading ? t('common.saving') : editingItem ? t('common.update') : t('common.create')}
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

export default Countries;
