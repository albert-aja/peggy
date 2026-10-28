import { useEffect, useState, type ChangeEvent } from "react";
import { useTranslation } from "react-i18next";
import { useTranslationStore } from "../stores/translationStore";
import type { Translation, BulkUpsertItem } from "../stores/translationStore";
import { useEnumGroupStore } from "../stores/enumGroupStore";
import { Button } from "../components/Button";
import {
  Card,
  CardHeader,
  CardTitle,
  CardContent,
  CardDescription,
} from "../components/Card";
import { Input } from "../components/Input";
import { Modal } from "../components/Modal";
import { ConfirmDialog } from "../components/ConfirmDialog";
import {
  AlertCircle,
  Save,
  Plus,
  Trash2,
  ChevronLeft,
  ChevronRight,
} from "lucide-react";
import { CopyButton } from "../components/CopyButton";

// ─── Types ────────────────────────────────────────────────────────────────────

interface TranslationRow {
  entityType: string;
  entityId: string;
  field: string;
  displayKey: string;
  en: string;
  id: string;
  enDbId?: string;
  idDbId?: string;
}

interface AddForm {
  entityType: string;
  entityId: string;
  field: string;
  enValue: string;
  idValue: string;
}

const defaultAddForm: AddForm = {
  entityType: "",
  entityId: "",
  field: "name",
  enValue: "",
  idValue: "",
};

// ─── Helpers ──────────────────────────────────────────────────────────────────

function buildRows(items: Translation[]): TranslationRow[] {
  const map = new Map<string, TranslationRow>();
  for (const t of items) {
    const rowKey = `${t.entity_type}|${t.entity_id}|${t.field}`;
    if (!map.has(rowKey)) {
      map.set(rowKey, {
        entityType: t.entity_type,
        entityId: t.entity_id,
        field: t.field,
        displayKey: `${t.entity_type} / ${t.entity_id.slice(0, 8)}… / ${t.field}`,
        en: "",
        id: "",
      });
    }
    const row = map.get(rowKey)!;
    if (t.language_code === "en") {
      row.en = t.value;
      row.enDbId = t.id;
    } else if (t.language_code === "id") {
      row.id = t.value;
      row.idDbId = t.id;
    }
  }
  return Array.from(map.values());
}

function editMapKey(
  entityType: string,
  entityId: string,
  field: string,
  lang: string,
) {
  return `${entityType}|${entityId}|${field}|${lang}`;
}

// ─── Component ────────────────────────────────────────────────────────────────

export function Translations() {
  const { t } = useTranslation();
  const { items, loading, error, fetchItems, bulkUpsert, deleteById } =
    useTranslationStore();
  const { items: enumGroups, fetchItems: fetchEnumGroups } =
    useEnumGroupStore();

  const [filterEntityType, setFilterEntityType] = useState("");
  const [searchQuery, setSearchQuery] = useState("");
  const [editMap, setEditMap] = useState<Record<string, string>>({});
  const [saving, setSaving] = useState(false);
  const [saveError, setSaveError] = useState("");

  // pagination
  const PAGE_SIZE_OPTIONS = [10, 25, 50, 100];
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState(10);

  // delete confirm
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [pendingDeleteRow, setPendingDeleteRow] =
    useState<TranslationRow | null>(null);

  // add modal
  const [addOpen, setAddOpen] = useState(false);
  const [addForm, setAddForm] = useState<AddForm>(defaultAddForm);
  const [addError, setAddError] = useState("");
  const [addLoading, setAddLoading] = useState(false);

  useEffect(() => {
    fetchItems();
    fetchEnumGroups();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // Re-fetch when filter changes
  useEffect(() => {
    fetchItems(filterEntityType || undefined);
    setEditMap({});
    setPage(1);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [filterEntityType]);

  const allRows = buildRows(items);
  const filteredRows = searchQuery
    ? allRows.filter(
        (r) =>
          r.displayKey.toLowerCase().includes(searchQuery.toLowerCase()) ||
          r.en.toLowerCase().includes(searchQuery.toLowerCase()) ||
          r.id.toLowerCase().includes(searchQuery.toLowerCase()),
      )
    : allRows;

  const totalPages = Math.max(1, Math.ceil(filteredRows.length / pageSize));
  const pagedRows = filteredRows.slice((page - 1) * pageSize, page * pageSize);

  const isDirty = Object.keys(editMap).length > 0;

  const getValue = (row: TranslationRow, lang: "en" | "id") => {
    const k = editMapKey(row.entityType, row.entityId, row.field, lang);
    return k in editMap ? editMap[k] : lang === "en" ? row.en : row.id;
  };

  const handleCellChange = (
    row: TranslationRow,
    lang: "en" | "id",
    value: string,
  ) => {
    const k = editMapKey(row.entityType, row.entityId, row.field, lang);
    setEditMap((prev) => ({ ...prev, [k]: value }));
  };

  const handleSave = async () => {
    if (!isDirty) return;
    setSaving(true);
    setSaveError("");
    try {
      const upsertItems: BulkUpsertItem[] = Object.entries(editMap).map(
        ([key, value]) => {
          const [entityType, entityId, field, languageCode] = key.split("|");
          return {
            entity_type: entityType,
            entity_id: entityId,
            field,
            language_code: languageCode,
            value,
          };
        },
      );
      await bulkUpsert(upsertItems);
      setEditMap({});
      await fetchItems(filterEntityType || undefined);
    } catch (err) {
      setSaveError((err as Error).message || t("translations.saveError"));
    } finally {
      setSaving(false);
    }
  };

  const handleDeleteRow = (row: TranslationRow) => {
    setPendingDeleteRow(row);
    setConfirmOpen(true);
  };

  const confirmDelete = async () => {
    if (!pendingDeleteRow) return;
    try {
      const { enDbId, idDbId } = pendingDeleteRow;
      if (enDbId) await deleteById(enDbId);
      if (idDbId) await deleteById(idDbId);
      await fetchItems(filterEntityType || undefined);
    } catch (err) {
      console.error("Delete failed:", err);
    } finally {
      setConfirmOpen(false);
      setPendingDeleteRow(null);
    }
  };

  const handleAddSubmit = async () => {
    setAddError("");
    if (!addForm.entityType || !addForm.entityId || !addForm.field) {
      setAddError(t("translations.form.validationError"));
      return;
    }
    setAddLoading(true);
    try {
      const toUpsert: BulkUpsertItem[] = [];
      if (addForm.enValue)
        toUpsert.push({
          entity_type: addForm.entityType,
          entity_id: addForm.entityId,
          field: addForm.field,
          language_code: "en",
          value: addForm.enValue,
        });
      if (addForm.idValue)
        toUpsert.push({
          entity_type: addForm.entityType,
          entity_id: addForm.entityId,
          field: addForm.field,
          language_code: "id",
          value: addForm.idValue,
        });
      if (toUpsert.length > 0) await bulkUpsert(toUpsert);
      await fetchItems(filterEntityType || undefined);
      setAddOpen(false);
      setAddForm(defaultAddForm);
    } catch (err) {
      setAddError((err as Error).message || t("translations.addError"));
    } finally {
      setAddLoading(false);
    }
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between flex-wrap gap-4">
        <div>
          <h1 className="text-3xl font-bold tracking-tight">
            {t("translations.title")}
          </h1>
          <p className="text-muted-foreground mt-2">
            {t("translations.subtitle")}
          </p>
        </div>
        {/* <div className="flex items-center gap-2">
          <Button onClick={handleSave} disabled={saving || !isDirty} className="gap-2">
            <Save size={16} />
            {saving ? t('translations.saving') : t('common.save')}
          </Button>
          <Button onClick={() => setAddOpen(true)} className="gap-2">
            <Plus size={16} />
            {t('common.add')}
          </Button>
        </div> */}
      </div>

      {/* Error banner */}
      {(error || saveError) && (
        <div className="flex items-center gap-2 text-destructive bg-destructive/10 px-4 py-3 rounded-md text-sm">
          <AlertCircle size={16} />
          {error || saveError}
        </div>
      )}

      {/* Table card */}
      <Card>
        <CardHeader>
          <div className="flex items-center gap-4 flex-wrap">
            <CardTitle>{t("translations.tableTitle")}</CardTitle>
            <div className="flex items-center gap-2 ml-auto flex-wrap">
              {/* Entity type filter */}
              <select
                value={filterEntityType}
                onChange={(e) => setFilterEntityType(e.target.value)}
                className="h-9 rounded-md border border-input bg-background px-3 text-sm focus:outline-none focus:ring-1 focus:ring-ring"
              >
                <option value="">{t("translations.filter.all")}</option>
                {enumGroups.map((g) => (
                  <option key={g.id} value={g.entity_type}>
                    {g.name} ({g.entity_type})
                  </option>
                ))}
              </select>
              {/* Search */}
              <input
                type="text"
                placeholder={t("translations.searchPlaceholder")}
                value={searchQuery}
                onChange={(e: ChangeEvent<HTMLInputElement>) => {
                  setSearchQuery(e.target.value);
                  setPage(1);
                }}
                className="h-9 w-52 rounded-md border border-input bg-background px-3 text-sm focus:outline-none focus:ring-1 focus:ring-ring"
              />
            </div>
          </div>
          <CardDescription>
            {filteredRows.length} {t("translations.rows")}
            {isDirty && (
              <span className="ml-2 text-yellow-500 font-medium">
                ● {t("translations.unsavedChanges")}
              </span>
            )}
          </CardDescription>
        </CardHeader>

        <CardContent className="p-0">
          {loading ? (
            <div className="p-8 text-center text-muted-foreground text-sm">
              {t("translations.loading")}
            </div>
          ) : filteredRows.length === 0 ? (
            <div className="p-8 text-center text-muted-foreground text-sm">
              {t("translations.empty")}
            </div>
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full text-sm">
                <thead>
                  <tr className="border-b border-border bg-muted/30">
                    <th className="w-10 px-4 py-3" />
                    <th className="px-4 py-3 text-left text-xs font-semibold uppercase tracking-wide text-muted-foreground">
                      KEY
                    </th>
                    <th className="px-4 py-3 text-left text-xs font-semibold uppercase tracking-wide text-muted-foreground">
                      en
                    </th>
                    <th className="px-4 py-3 text-left text-xs font-semibold uppercase tracking-wide text-muted-foreground">
                      id
                    </th>
                  </tr>
                </thead>
                <tbody>
                  {pagedRows.map((row) => {
                    const rowKey = `${row.entityType}|${row.entityId}|${row.field}`;
                    const enDirty =
                      editMapKey(
                        row.entityType,
                        row.entityId,
                        row.field,
                        "en",
                      ) in editMap;
                    const idDirty =
                      editMapKey(
                        row.entityType,
                        row.entityId,
                        row.field,
                        "id",
                      ) in editMap;
                    return (
                      <tr
                        key={rowKey}
                        className="border-b border-border hover:bg-accent/20 transition-colors"
                      >
                        <td className="px-4 py-2">
                          <button
                            onClick={() => handleDeleteRow(row)}
                            className="text-destructive/60 hover:text-destructive transition-colors"
                            title={t("translations.deleteRow")}
                          >
                            <Trash2 size={14} />
                          </button>
                        </td>
                        <td className="px-4 py-2">
                          <div className="flex items-center gap-1.5 font-mono text-xs text-muted-foreground">
                            <span className="break-all">{row.displayKey}</span>
                            <CopyButton value={row.entityId} label="Entity ID" />
                          </div>
                        </td>
                        <td className="px-4 py-2">
                          <input
                            type="text"
                            value={getValue(row, "en")}
                            onChange={(e) =>
                              handleCellChange(row, "en", e.target.value)
                            }
                            className={`w-full min-w-[160px] rounded border px-2 py-1 text-sm bg-transparent focus:outline-none focus:ring-1 focus:ring-primary transition-colors ${
                              enDirty
                                ? "border-yellow-400 bg-yellow-400/5"
                                : "border-transparent hover:border-border"
                            }`}
                          />
                        </td>
                        <td className="px-4 py-2">
                          <input
                            type="text"
                            value={getValue(row, "id")}
                            onChange={(e) =>
                              handleCellChange(row, "id", e.target.value)
                            }
                            className={`w-full min-w-[160px] rounded border px-2 py-1 text-sm bg-transparent focus:outline-none focus:ring-1 focus:ring-primary transition-colors ${
                              idDirty
                                ? "border-yellow-400 bg-yellow-400/5"
                                : "border-transparent hover:border-border"
                            }`}
                          />
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
              {/* Pagination footer */}
              <div className="flex items-center justify-between px-4 py-3 border-t border-border bg-muted/30 text-sm text-muted-foreground">
                <div className="flex items-center gap-2">
                  <span>Rows per page:</span>
                  <select
                    value={pageSize}
                    onChange={(e) => {
                      setPageSize(Number(e.target.value));
                      setPage(1);
                    }}
                    className="border border-border rounded px-2 py-1 bg-background text-foreground text-sm focus:outline-none focus:ring-1 focus:ring-primary"
                  >
                    {PAGE_SIZE_OPTIONS.map((s) => (
                      <option key={s} value={s}>
                        {s}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="flex items-center gap-3">
                  <span>
                    {filteredRows.length === 0
                      ? "0"
                      : `${(page - 1) * pageSize + 1}–${Math.min(page * pageSize, filteredRows.length)}`}{" "}
                    of {filteredRows.length}
                  </span>
                  <div className="flex items-center gap-1">
                    <button
                      onClick={() => setPage((p) => Math.max(1, p - 1))}
                      disabled={page === 1}
                      className="p-1 rounded hover:bg-accent disabled:opacity-40 disabled:cursor-not-allowed transition-colors"
                    >
                      <ChevronLeft size={16} />
                    </button>
                    <button
                      onClick={() =>
                        setPage((p) => Math.min(totalPages, p + 1))
                      }
                      disabled={page === totalPages}
                      className="p-1 rounded hover:bg-accent disabled:opacity-40 disabled:cursor-not-allowed transition-colors"
                    >
                      <ChevronRight size={16} />
                    </button>
                  </div>
                </div>
              </div>
            </div>
          )}
        </CardContent>
      </Card>

      {/* Add Translation Modal */}
      <Modal
        isOpen={addOpen}
        onClose={() => {
          setAddOpen(false);
          setAddError("");
        }}
        title={t("translations.addTitle")}
        size="md"
      >
        <div className="space-y-4">
          {addError && (
            <div className="flex items-center gap-2 text-destructive text-sm p-3 bg-destructive/10 rounded-md">
              <AlertCircle size={14} />
              {addError}
            </div>
          )}
          <div className="space-y-2">
            <label className="text-sm font-medium">
              {t("translations.form.entityType")} *
            </label>
            <select
              value={addForm.entityType}
              onChange={(e) =>
                setAddForm((f) => ({ ...f, entityType: e.target.value }))
              }
              className="w-full h-9 rounded-md border border-input bg-background px-3 text-sm focus:outline-none focus:ring-1 focus:ring-ring"
            >
              <option value="">
                — {t("translations.form.selectEntityType")} —
              </option>
              {enumGroups.map((g) => (
                <option key={g.id} value={g.entity_type}>
                  {g.name} ({g.entity_type})
                </option>
              ))}
            </select>
          </div>
          <div className="space-y-2">
            <label className="text-sm font-medium">
              {t("translations.form.entityId")} *
            </label>
            <Input
              value={addForm.entityId}
              onChange={(e: ChangeEvent<HTMLInputElement>) =>
                setAddForm((f) => ({ ...f, entityId: e.target.value }))
              }
              placeholder={t("translations.form.entityIdPlaceholder")}
            />
          </div>
          <div className="space-y-2">
            <label className="text-sm font-medium">
              {t("translations.form.field")} *
            </label>
            <Input
              value={addForm.field}
              onChange={(e: ChangeEvent<HTMLInputElement>) =>
                setAddForm((f) => ({ ...f, field: e.target.value }))
              }
              placeholder={t("translations.form.fieldPlaceholder")}
            />
          </div>
          <div className="space-y-2">
            <label className="text-sm font-medium">
              {t("translations.form.enValue")}
            </label>
            <Input
              value={addForm.enValue}
              onChange={(e: ChangeEvent<HTMLInputElement>) =>
                setAddForm((f) => ({ ...f, enValue: e.target.value }))
              }
              placeholder={t("translations.form.enValuePlaceholder")}
            />
          </div>
          <div className="space-y-2">
            <label className="text-sm font-medium">
              {t("translations.form.idValue")}
            </label>
            <Input
              value={addForm.idValue}
              onChange={(e: ChangeEvent<HTMLInputElement>) =>
                setAddForm((f) => ({ ...f, idValue: e.target.value }))
              }
              placeholder={t("translations.form.idValuePlaceholder")}
            />
          </div>
          <div className="flex justify-end gap-2 pt-2">
            <Button
              variant="outline"
              onClick={() => {
                setAddOpen(false);
                setAddError("");
              }}
              disabled={addLoading}
            >
              {t("translations.form.cancel")}
            </Button>
            <Button onClick={handleAddSubmit} disabled={addLoading}>
              {addLoading
                ? t("translations.form.saving")
                : t("translations.form.create")}
            </Button>
          </div>
        </div>
      </Modal>

      {/* Delete confirm */}
      <ConfirmDialog
        isOpen={confirmOpen}
        title={t("translations.deleteConfirm")}
        description={
          pendingDeleteRow
            ? `${t("translations.deleteDescription")} "${pendingDeleteRow.displayKey}"?`
            : ""
        }
        onConfirm={confirmDelete}
        onClose={() => {
          setConfirmOpen(false);
          setPendingDeleteRow(null);
        }}
      />
    </div>
  );
}
