import { useEffect, useState, useMemo, type FormEvent, type ChangeEvent } from "react";
import { useTranslation } from "react-i18next";
import { useCurrencyStore } from "../../stores/currencyStore";
import type { Currency } from "../../stores/currencyStore";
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
import { exportToExcel, formatCurrenciesForExport, getExportDateSuffix } from "../../lib/excelExport";

interface FormData {
  code: string;
  name: string;
  symbol?: string;
  decimal_places?: number;
}

const defaultFormData: FormData = {
  code: "",
  name: "",
  symbol: "",
  decimal_places: 2,
};

export function Currencies() {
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
  } = useCurrencyStore();

  const [searchQuery, setSearchQuery] = useState("");
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingItem, setEditingItem] = useState<Currency | null>(null);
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

  const handleEdit = (item: Currency) => {
    setEditingItem(item);
    setFormData({
      code: item.code || "",
      name: item.name || "",
      symbol: item.symbol || "",
      decimal_places: item.decimal_places || 2,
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
        formData.code !== (editingItem.code || "") ||
        formData.name !== (editingItem.name || "") ||
        formData.symbol !== (editingItem.symbol || "") ||
        formData.decimal_places !== (editingItem.decimal_places ?? 2)
      );
    }
    return Boolean(
      formData.code.trim() ||
      formData.name.trim() ||
      formData.symbol.trim() ||
      formData.decimal_places !== defaultFormData.decimal_places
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

  const columns: Column<Currency>[] = [
    {
      key: "id",
      label: "ID",
      render: (value) => <CopyableId value={String(value)} truncate={8} label="ID" />,
    },
    { key: "code", label: "Code", sortable: true, align: "left" },
    { key: "name", label: "Name", sortable: true, align: "left" },
    { key: "symbol", label: "Symbol", align: "center" },
    {
      key: "decimal_places",
      label: "Decimal Places",
      sortable: true,
      align: "right",
    },
    {
      key: "example",
      label: "Example",
      align: "right",
      render: (_value, row) => {
        const dp = (row.decimal_places ?? 2) as number;
        const sample = 1234.56;
        const formatted = sample.toLocaleString(undefined, {
          minimumFractionDigits: dp,
          maximumFractionDigits: dp,
        });
        const prefix = row.symbol ? String(row.symbol) : `${String(row.code)} `;
        return (
          <span>
            {prefix}
            {formatted}
          </span>
        );
      },
    },
  ];

  const handleExport = () => {
    const dataToExport = searchQuery ? displayData : items;
    exportToExcel({
      filename: `peggy-currencies-${getExportDateSuffix()}`,
      sheets: [
        {
          sheetName: "Currencies",
          data: formatCurrenciesForExport(dataToExport),
        },
      ],
    });
  };

  return (
    <div className="space-y-8">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold tracking-tight">{t('menu.currencies')}</h1>
          <p className="text-muted-foreground mt-2">{t('currencies.subtitle')}</p>
        </div>
        <div className="flex items-center gap-2">
          <ExportExcelButton onExport={handleExport} count={displayData.length} />
          <Button onClick={handleAddNew} className="gap-2">
            <Plus size={18} />
            {t('common.add') + ' ' + t('menu.currencies')}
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
            placeholder={t('currencies.searchPlaceholder')}
          />
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>{t('common.all') + ' ' + t('menu.currencies')}</CardTitle>
          <CardDescription>
            {t('common.showingCount', { count: displayData.length, total: items.length, entity: t('menu.currencies') })}
          </CardDescription>
        </CardHeader>
        <CardContent className="px-0 pb-0">
          <DataTable
            columns={columns}
            data={displayData}
            onEdit={handleEdit}
            onDelete={handleDelete}
            sortConfig={sortConfig}
            onSort={(key) => setSortConfig(key as keyof Currency)}
            isLoading={loading}
          />
        </CardContent>
      </Card>

      <Modal
        isOpen={isModalOpen}
        onClose={() => setIsModalOpen(false)}
        isDirty={isFormDirty}
        title={editingItem ? t('common.edit') + ' ' + t('menu.currencies') : t('common.add') + ' ' + t('menu.currencies')}
        size="md"
      >
        <form onSubmit={handleSubmit} className="space-y-4">
          {submitError && (
            <div className="p-3 bg-destructive/10 border border-destructive rounded-md">
              <p className="text-sm text-destructive">{submitError}</p>
            </div>
          )}
          <div className="space-y-2">
            <label className="text-sm font-medium">Code *</label>
            <Input
              type="text"
              value={formData.code}
              onChange={(e: ChangeEvent<HTMLInputElement>) =>
                setFormData({ ...formData, code: e.target.value })
              }
              placeholder="USD, EUR, IDR..."
              required
            />
          </div>
          <div className="space-y-2">
            <label className="text-sm font-medium">Name *</label>
            <Input
              type="text"
              value={formData.name}
              onChange={(e: ChangeEvent<HTMLInputElement>) =>
                setFormData({ ...formData, name: e.target.value })
              }
              placeholder="United States Dollar..."
              required
            />
          </div>
          <div className="grid grid-cols-2 gap-4">
            <div className="space-y-2">
              <label className="text-sm font-medium">Symbol</label>
              <Input
                type="text"
                value={formData.symbol}
                onChange={(e: ChangeEvent<HTMLInputElement>) =>
                  setFormData({ ...formData, symbol: e.target.value })
                }
                placeholder="$, €, ₩..."
              />
            </div>
            <div className="space-y-2">
              <label className="text-sm font-medium">Decimal Places</label>
              <Input
                type="number"
                value={formData.decimal_places}
                onChange={(e: ChangeEvent<HTMLInputElement>) =>
                  setFormData({
                    ...formData,
                    decimal_places: Number(e.target.value),
                  })
                }
                placeholder="2"
                min="0"
                max="8"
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
              {t('common.cancel')}
            </Button>
            <Button
              type="submit"
              disabled={submitLoading || !formData.code.trim() || !formData.name.trim()}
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

export default Currencies;
