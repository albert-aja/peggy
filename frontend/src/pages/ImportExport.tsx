import { useState, useEffect } from "react";
import { useTranslation } from "react-i18next";
import {
  FileSpreadsheet,
  Download,
  CheckSquare,
  Square,
  RefreshCw,
  FolderTree,
  Building2,
  Coins,
  Globe,
  Wallet,
  Store,
  Tag,
  Clock,
  Layers,
  ArrowUpRight,
  Database,
  FileCheck2,
  Calendar,
} from "lucide-react";
import { Button } from "../components/Button";
import { Card, CardHeader, CardTitle, CardDescription, CardContent } from "../components/Card";
import { useToast } from "../components/Toast";
import {
  exportToExcel,
  getExportDateSuffix,
  formatCategoriesForExport,
  formatSubcategoriesForExport,
  formatInstitutionsForExport,
  formatCurrenciesForExport,
  formatCountriesForExport,
  formatPocketTypesForExport,
  formatMerchantsForExport,
  formatMerchantTagsForExport,
  formatMasterDataRequestsForExport,
  type ExcelSheetData,
} from "../lib/excelExport";

// Stores
import { useCategoryStore } from "../stores/categoryStore";
import { useSubcategoryStore } from "../stores/subcategoryStore";
import { useInstitutionStore } from "../stores/institutionStore";
import { useInstitutionTypeStore } from "../stores/institutionTypeStore";
import { useCurrencyStore } from "../stores/currencyStore";
import { useCountryStore } from "../stores/countryStore";
import { usePocketTypeStore } from "../stores/pocketTypeStore";
import { useMerchantStore } from "../stores/merchantStore";
import { useMerchantTagStore } from "../stores/merchantTagStore";
import { useMasterDataRequestStore } from "../stores/masterDataRequestStore";

interface MasterDataEntityConfig {
  key: string;
  titleKey: string;
  defaultTitle: string;
  descKey: string;
  defaultDesc: string;
  route: string;
  icon: typeof FolderTree;
  accentColor: string;
  badgeBg: string;
}

const ENTITY_CONFIGS: MasterDataEntityConfig[] = [
  {
    key: "categories",
    titleKey: "menu.categories",
    defaultTitle: "Categories",
    descKey: "categories.subtitle",
    defaultDesc: "Main income & expense classification categories",
    route: "#/masterdata/categories",
    icon: FolderTree,
    accentColor: "text-blue-500",
    badgeBg: "bg-blue-500/10 text-blue-600 dark:text-blue-400 border-blue-500/20",
  },
  {
    key: "subcategories",
    titleKey: "menu.subcategories",
    defaultTitle: "Subcategories",
    descKey: "subcategories.subtitle",
    defaultDesc: "Detailed sub-level classifications linked to parent categories",
    route: "#/masterdata/subcategories",
    icon: Layers,
    accentColor: "text-indigo-500",
    badgeBg: "bg-indigo-500/10 text-indigo-600 dark:text-indigo-400 border-indigo-500/20",
  },
  {
    key: "institutions",
    titleKey: "menu.institutions",
    defaultTitle: "Institutions",
    descKey: "institutions.subtitle",
    defaultDesc: "Banks, fintech e-wallets, and payment institutions",
    route: "#/masterdata/institutions",
    icon: Building2,
    accentColor: "text-emerald-500",
    badgeBg: "bg-emerald-500/10 text-emerald-600 dark:text-emerald-400 border-emerald-500/20",
  },
  {
    key: "currencies",
    titleKey: "menu.currencies",
    defaultTitle: "Currencies",
    descKey: "currencies.subtitle",
    defaultDesc: "ISO currency codes, names, symbols, and decimal precision",
    route: "#/masterdata/currencies",
    icon: Coins,
    accentColor: "text-amber-500",
    badgeBg: "bg-amber-500/10 text-amber-600 dark:text-amber-400 border-amber-500/20",
  },
  {
    key: "countries",
    titleKey: "menu.countries",
    defaultTitle: "Countries",
    descKey: "countries.subtitle",
    defaultDesc: "ISO country codes and default currency associations",
    route: "#/masterdata/countries",
    icon: Globe,
    accentColor: "text-cyan-500",
    badgeBg: "bg-cyan-500/10 text-cyan-600 dark:text-cyan-400 border-cyan-500/20",
  },
  {
    key: "pocketTypes",
    titleKey: "menu.pocketTypes",
    defaultTitle: "Pocket Types",
    descKey: "pocketTypes.subtitle",
    defaultDesc: "Supported wallet/pocket types, colors, and display icons",
    route: "#/masterdata/pocket-types",
    icon: Wallet,
    accentColor: "text-purple-500",
    badgeBg: "bg-purple-500/10 text-purple-600 dark:text-purple-400 border-purple-500/20",
  },
  {
    key: "merchants",
    titleKey: "menu.merchants",
    defaultTitle: "Merchants",
    descKey: "merchants.subtitle",
    defaultDesc: "Verified merchants, store profiles, and vendor brands",
    route: "#/masterdata/merchants",
    icon: Store,
    accentColor: "text-rose-500",
    badgeBg: "bg-rose-500/10 text-rose-600 dark:text-rose-400 border-rose-500/20",
  },
  {
    key: "merchantTags",
    titleKey: "menu.merchantTags",
    defaultTitle: "Merchant Tags",
    descKey: "merchantTags.subtitle",
    defaultDesc: "Keyword tags for merchant categorization and auto-matching",
    route: "#/masterdata/merchant-tags",
    icon: Tag,
    accentColor: "text-teal-500",
    badgeBg: "bg-teal-500/10 text-teal-600 dark:text-teal-400 border-teal-500/20",
  },
  {
    key: "requests",
    titleKey: "menu.masterDataRequests",
    defaultTitle: "Master Data Requests",
    descKey: "masterDataRequests.subtitle",
    defaultDesc: "Crowdsourced requests for new merchants or institutions",
    route: "#/masterdata/requests",
    icon: Clock,
    accentColor: "text-orange-500",
    badgeBg: "bg-orange-500/10 text-orange-600 dark:text-orange-400 border-orange-500/20",
  },
];

export function ImportExport() {
  const { t } = useTranslation();
  const toast = useToast();

  // Stores
  const { categories, fetchCategories, loading: catLoading } = useCategoryStore();
  const { items: subcategories, fetchItems: fetchSubcategories, loading: subLoading } = useSubcategoryStore();
  const { items: institutions, fetchItems: fetchInstitutions, loading: instLoading } = useInstitutionStore();
  const { items: instTypes, fetchItems: fetchInstTypes } = useInstitutionTypeStore();
  const { items: currencies, fetchItems: fetchCurrencies, loading: currLoading } = useCurrencyStore();
  const { items: countries, fetchItems: fetchCountries, loading: countryLoading } = useCountryStore();
  const { items: pocketTypes, fetchItems: fetchPocketTypes, loading: ptLoading } = usePocketTypeStore();
  const { items: merchants, fetchItems: fetchMerchants, loading: merchLoading } = useMerchantStore();
  const { items: merchantTags, fetchItems: fetchMerchantTags, loading: tagLoading } = useMerchantTagStore();
  const { items: requests, fetchRequests, loading: reqLoading } = useMasterDataRequestStore();

  const [selectedKeys, setSelectedKeys] = useState<Set<string>>(
    new Set(ENTITY_CONFIGS.map((e) => e.key))
  );
  const [isExportingAll, setIsExportingAll] = useState(false);
  const [isExportingSelected, setIsExportingSelected] = useState(false);
  const [exportingKey, setExportingKey] = useState<string | null>(null);
  const [lastExportTime, setLastExportTime] = useState<string | null>(() => {
    return localStorage.getItem("peggy_last_master_export");
  });

  const isLoadingAny =
    catLoading ||
    subLoading ||
    instLoading ||
    currLoading ||
    countryLoading ||
    ptLoading ||
    merchLoading ||
    tagLoading ||
    reqLoading;

  const refreshAll = async () => {
    try {
      await Promise.allSettled([
        fetchCategories(),
        fetchSubcategories(),
        fetchInstitutions(),
        fetchInstTypes(),
        fetchCurrencies(),
        fetchCountries(),
        fetchPocketTypes(),
        fetchMerchants(),
        fetchMerchantTags(),
        fetchRequests(),
      ]);
      toast.success(t("common.dataRefreshed", { defaultValue: "Data refreshed successfully" }));
    } catch {
      toast.error(t("common.refreshFailed", { defaultValue: "Failed to refresh some datasets" }));
    }
  };

  useEffect(() => {
    refreshAll();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const getCountForKey = (key: string): number => {
    switch (key) {
      case "categories":
        return categories.length;
      case "subcategories":
        return subcategories.length;
      case "institutions":
        return institutions.length;
      case "currencies":
        return currencies.length;
      case "countries":
        return countries.length;
      case "pocketTypes":
        return pocketTypes.length;
      case "merchants":
        return merchants.length;
      case "merchantTags":
        return merchantTags.length;
      case "requests":
        return requests.length;
      default:
        return 0;
    }
  };

  const totalMasterRecords = ENTITY_CONFIGS.reduce(
    (sum, config) => sum + getCountForKey(config.key),
    0
  );

  const toggleSelect = (key: string) => {
    setSelectedKeys((prev) => {
      const next = new Set(prev);
      if (next.has(key)) next.delete(key);
      else next.add(key);
      return next;
    });
  };

  const selectAll = () => {
    setSelectedKeys(new Set(ENTITY_CONFIGS.map((e) => e.key)));
  };

  const deselectAll = () => {
    setSelectedKeys(new Set());
  };

  const recordExportTimestamp = () => {
    const formatted = new Date().toLocaleString();
    setLastExportTime(formatted);
    localStorage.setItem("peggy_last_master_export", formatted);
  };

  // Helper to compile a specific sheet
  const compileSheetData = (key: string): ExcelSheetData => {
    switch (key) {
      case "categories":
        return {
          sheetName: "Categories",
          data: formatCategoriesForExport(categories),
        };
      case "subcategories": {
        const catMap = new Map<string, string>();
        categories.forEach((c) => catMap.set(c.id, c.name));
        return {
          sheetName: "Subcategories",
          data: formatSubcategoriesForExport(subcategories, catMap),
        };
      }
      case "institutions": {
        const typeMap = new Map<string, string>();
        instTypes.forEach((t) => typeMap.set(t.id, t.name));
        return {
          sheetName: "Institutions",
          data: formatInstitutionsForExport(institutions, typeMap),
        };
      }
      case "currencies":
        return {
          sheetName: "Currencies",
          data: formatCurrenciesForExport(currencies),
        };
      case "countries": {
        const currMap = new Map<string, { code: string; name: string }>();
        currencies.forEach((c) => currMap.set(c.id, { code: c.code, name: c.name }));
        return {
          sheetName: "Countries",
          data: formatCountriesForExport(countries, currMap),
        };
      }
      case "pocketTypes":
        return {
          sheetName: "Pocket Types",
          data: formatPocketTypesForExport(pocketTypes),
        };
      case "merchants":
        return {
          sheetName: "Merchants",
          data: formatMerchantsForExport(merchants),
        };
      case "merchantTags":
        return {
          sheetName: "Merchant Tags",
          data: formatMerchantTagsForExport(merchantTags),
        };
      case "requests":
        return {
          sheetName: "Requests",
          data: formatMasterDataRequestsForExport(requests),
        };
      default:
        return { sheetName: key, data: [] };
    }
  };

  // Export single entity standalone
  const handleExportSingle = async (key: string, name: string) => {
    setExportingKey(key);
    try {
      const sheet = compileSheetData(key);
      const filename = `peggy-${key}-${getExportDateSuffix()}`;
      exportToExcel({
        filename,
        sheets: [sheet],
      });
      recordExportTimestamp();
      toast.success(
        t("common.exportSuccess", {
          defaultValue: `${name} exported successfully!`,
        })
      );
    } catch (err) {
      console.error("Export single error:", err);
      toast.error(
        (err as Error).message ||
          t("common.exportError", { defaultValue: "Export failed." })
      );
    } finally {
      setExportingKey(null);
    }
  };

  // Export ALL 9 master data entities in one multi-sheet workbook
  const handleExportAll = async () => {
    setIsExportingAll(true);
    try {
      const sheets = ENTITY_CONFIGS.map((cfg) => compileSheetData(cfg.key));
      const filename = `peggy-master-data-all-${getExportDateSuffix()}`;
      exportToExcel({
        filename,
        sheets,
      });
      recordExportTimestamp();
      toast.success(
        t("common.exportSuccess", {
          defaultValue: "All master data exported successfully into Excel workbook!",
        })
      );
    } catch (err) {
      console.error("Export all error:", err);
      toast.error(
        (err as Error).message ||
          t("common.exportError", { defaultValue: "Failed to export all master data." })
      );
    } finally {
      setIsExportingAll(false);
    }
  };

  // Export selected entities in one multi-sheet workbook
  const handleExportSelected = async () => {
    if (selectedKeys.size === 0) {
      toast.error(
        t("importExport.noEntitiesSelected", {
          defaultValue: "Please select at least one entity to export.",
        })
      );
      return;
    }
    setIsExportingSelected(true);
    try {
      const sheets = ENTITY_CONFIGS.filter((cfg) => selectedKeys.has(cfg.key)).map(
        (cfg) => compileSheetData(cfg.key)
      );
      const filename = `peggy-master-data-selected-${getExportDateSuffix()}`;
      exportToExcel({
        filename,
        sheets,
      });
      recordExportTimestamp();
      toast.success(
        t("common.exportSuccess", {
          defaultValue: `Selected ${sheets.length} entities exported to Excel!`,
        })
      );
    } catch (err) {
      console.error("Export selected error:", err);
      toast.error(
        (err as Error).message ||
          t("common.exportError", { defaultValue: "Failed to export selected entities." })
      );
    } finally {
      setIsExportingSelected(false);
    }
  };

  return (
    <div className="space-y-8 pb-12">
      {/* Top Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <div className="flex items-center gap-2">
            <h1 className="text-3xl font-bold tracking-tight">
              {t("importExport.title", { defaultValue: "Master Data Export Hub" })}
            </h1>
            <span className="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-emerald-500/10 text-emerald-600 dark:text-emerald-400 border border-emerald-500/20">
              <FileSpreadsheet size={13} />
              .xlsx Ready
            </span>
          </div>
          <p className="text-muted-foreground mt-1.5">
            {t("importExport.subtitle", {
              defaultValue:
                "Export Peggy master data records into organized Excel (.xlsx) workbooks",
            })}
          </p>
        </div>

        <div className="flex items-center gap-2">
          <Button
            variant="outline"
            onClick={refreshAll}
            disabled={isLoadingAny}
            className="gap-2"
            title="Refresh Data"
          >
            <RefreshCw
              size={16}
              className={isLoadingAny ? "animate-spin text-primary" : ""}
            />
            <span className="hidden sm:inline">Refresh</span>
          </Button>
        </div>
      </div>

      {/* KPI Overview Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <Card className="border-border bg-card/60 backdrop-blur shadow-sm">
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                  {t("importExport.totalRecords", { defaultValue: "Total Master Records" })}
                </p>
                <h3 className="text-2xl font-bold mt-1 text-foreground">
                  {isLoadingAny ? "..." : totalMasterRecords.toLocaleString()}
                </h3>
              </div>
              <div className="p-3 bg-emerald-500/10 text-emerald-600 dark:text-emerald-400 rounded-xl">
                <Database size={22} />
              </div>
            </div>
            <p className="text-xs text-muted-foreground mt-3 flex items-center gap-1">
              <FileCheck2 size={13} className="text-emerald-500" />
              Across {ENTITY_CONFIGS.length} master tables
            </p>
          </CardContent>
        </Card>

        <Card className="border-border bg-card/60 backdrop-blur shadow-sm">
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                  {t("importExport.totalEntities", { defaultValue: "Master Data Tables" })}
                </p>
                <h3 className="text-2xl font-bold mt-1 text-foreground">
                  {ENTITY_CONFIGS.length}
                </h3>
              </div>
              <div className="p-3 bg-blue-500/10 text-blue-600 dark:text-blue-400 rounded-xl">
                <Layers size={22} />
              </div>
            </div>
            <p className="text-xs text-muted-foreground mt-3">
              Multi-sheet export compatible
            </p>
          </CardContent>
        </Card>

        <Card className="border-border bg-card/60 backdrop-blur shadow-sm">
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                  Selected For Export
                </p>
                <h3 className="text-2xl font-bold mt-1 text-foreground">
                  {selectedKeys.size} / {ENTITY_CONFIGS.length}
                </h3>
              </div>
              <div className="p-3 bg-indigo-500/10 text-indigo-600 dark:text-indigo-400 rounded-xl">
                <CheckSquare size={22} />
              </div>
            </div>
            <p className="text-xs text-muted-foreground mt-3">
              Custom workbook selection
            </p>
          </CardContent>
        </Card>

        <Card className="border-border bg-card/60 backdrop-blur shadow-sm">
          <CardContent className="pt-6">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                  Audit / Last Export
                </p>
                <h3 className="text-xs font-semibold mt-2 text-foreground truncate max-w-[150px]">
                  {lastExportTime || t("importExport.neverExported", { defaultValue: "Never in this session" })}
                </h3>
              </div>
              <div className="p-3 bg-amber-500/10 text-amber-600 dark:text-amber-400 rounded-xl">
                <Calendar size={22} />
              </div>
            </div>
            <p className="text-xs text-muted-foreground mt-3">
              Standard .xlsx format
            </p>
          </CardContent>
        </Card>
      </div>

      {/* Hero Master Export Card */}
      <Card className="relative overflow-hidden border-emerald-500/30 bg-gradient-to-br from-emerald-500/5 via-card to-emerald-500/10 dark:from-emerald-950/20 dark:via-card dark:to-emerald-900/10 shadow-md">
        <div className="absolute right-0 top-0 translate-x-8 -translate-y-8 w-64 h-64 bg-emerald-500/10 rounded-full blur-3xl pointer-events-none" />
        <CardHeader className="relative">
          <div className="flex flex-col md:flex-row md:items-center justify-between gap-4">
            <div className="space-y-1">
              <div className="flex items-center gap-2">
                <div className="p-2 bg-emerald-500/20 text-emerald-600 dark:text-emerald-400 rounded-lg">
                  <FileSpreadsheet size={24} />
                </div>
                <CardTitle className="text-xl">
                  {t("importExport.exportAll", { defaultValue: "Export All Master Data (Multi-Sheet Workbook)" })}
                </CardTitle>
              </div>
              <CardDescription className="max-w-2xl text-sm pt-1">
                {t("importExport.exportAllDesc", {
                  defaultValue:
                    "Download a comprehensive multi-sheet Excel file (.xlsx) containing all Categories, Subcategories, Institutions, Currencies, Countries, Pocket Types, Merchants, Tags, and Requests.",
                })}
              </CardDescription>
            </div>

            <div className="flex flex-col sm:flex-row gap-3">
              <Button
                variant="outline"
                size="md"
                onClick={handleExportSelected}
                disabled={isExportingSelected || selectedKeys.size === 0}
                className="gap-2 border-emerald-500/40 text-emerald-600 hover:bg-emerald-50 dark:hover:bg-emerald-950/40"
              >
                <Download size={16} />
                {isExportingSelected
                  ? t("common.exporting", { defaultValue: "Exporting..." })
                  : `Export Selected (${selectedKeys.size})`}
              </Button>

              <Button
                size="md"
                onClick={handleExportAll}
                disabled={isExportingAll}
                className="gap-2 bg-emerald-600 hover:bg-emerald-700 text-white font-medium shadow-md shadow-emerald-900/20"
              >
                <FileSpreadsheet size={18} />
                {isExportingAll
                  ? t("common.exporting", { defaultValue: "Exporting..." })
                  : t("importExport.exportAll", { defaultValue: "Export All to Excel" })}
              </Button>
            </div>
          </div>
        </CardHeader>
      </Card>

      {/* Individual Master Data Entities Grid */}
      <Card className="border-border">
        <CardHeader className="flex flex-col sm:flex-row sm:items-center justify-between pb-4 gap-4">
          <div>
            <CardTitle>
              {t("importExport.entitiesTitle", { defaultValue: "Master Data Entities" })}
            </CardTitle>
            <CardDescription className="mt-1">
              {t("importExport.entitiesSubtitle", {
                defaultValue:
                  "Select individual entities or download their standalone Excel spreadsheets",
              })}
            </CardDescription>
          </div>

          <div className="flex items-center gap-2">
            <Button
              variant="outline"
              size="sm"
              onClick={selectAll}
              className="gap-1.5 text-xs"
            >
              <CheckSquare size={14} />
              {t("importExport.selectAll", { defaultValue: "Select All" })}
            </Button>
            <Button
              variant="outline"
              size="sm"
              onClick={deselectAll}
              className="gap-1.5 text-xs"
            >
              <Square size={14} />
              {t("importExport.deselectAll", { defaultValue: "Deselect All" })}
            </Button>
          </div>
        </CardHeader>

        <CardContent>
          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
            {ENTITY_CONFIGS.map((config) => {
              const Icon = config.icon;
              const count = getCountForKey(config.key);
              const isSelected = selectedKeys.has(config.key);
              const isExportingThis = exportingKey === config.key;
              const title = t(config.titleKey, { defaultValue: config.defaultTitle });

              return (
                <div
                  key={config.key}
                  className={`group relative rounded-xl border transition-all p-5 flex flex-col justify-between ${
                    isSelected
                      ? "border-primary/40 bg-accent/20 shadow-sm"
                      : "border-border bg-card hover:border-border/80"
                  }`}
                >
                  <div>
                    {/* Top row: Checkbox, Icon, and Count Badge */}
                    <div className="flex items-center justify-between">
                      <div className="flex items-center gap-3">
                        <button
                          type="button"
                          onClick={() => toggleSelect(config.key)}
                          className="text-muted-foreground hover:text-foreground transition-colors p-1"
                          title={isSelected ? "Deselect" : "Select"}
                        >
                          {isSelected ? (
                            <CheckSquare size={18} className="text-primary" />
                          ) : (
                            <Square size={18} />
                          )}
                        </button>
                        <div className={`p-2 rounded-lg bg-card border border-border/60 ${config.accentColor}`}>
                          <Icon size={20} />
                        </div>
                      </div>

                      <span
                        className={`px-2.5 py-0.5 rounded-full text-xs font-medium border ${config.badgeBg}`}
                      >
                        {isLoadingAny ? "..." : `${count} ${t("importExport.records", { defaultValue: "records" })}`}
                      </span>
                    </div>

                    {/* Title & Description */}
                    <div className="mt-3.5">
                      <h3 className="font-semibold text-base text-foreground group-hover:text-primary transition-colors">
                        {title}
                      </h3>
                      <p className="text-xs text-muted-foreground line-clamp-2 mt-1 leading-relaxed">
                        {t(config.descKey, { defaultValue: config.defaultDesc })}
                      </p>
                    </div>
                  </div>

                  {/* Actions footer */}
                  <div className="pt-5 mt-4 border-t border-border/50 flex items-center justify-between gap-2">
                    <a
                      href={config.route}
                      className="inline-flex items-center gap-1 text-xs text-muted-foreground hover:text-foreground transition-colors font-medium"
                    >
                      <span>{t("importExport.openPage", { defaultValue: "Manage" })}</span>
                      <ArrowUpRight size={14} />
                    </a>

                    <Button
                      type="button"
                      size="sm"
                      variant="outline"
                      onClick={() => handleExportSingle(config.key, title)}
                      disabled={isExportingThis || isLoadingAny}
                      className="gap-1.5 text-xs border-emerald-600/30 text-emerald-600 hover:bg-emerald-50 hover:text-emerald-700 dark:border-emerald-500/30 dark:text-emerald-400 dark:hover:bg-emerald-950/40"
                    >
                      <Download size={13} />
                      {isExportingThis
                        ? t("common.exporting", { defaultValue: "Exporting..." })
                        : "Excel (.xlsx)"}
                    </Button>
                  </div>
                </div>
              );
            })}
          </div>
        </CardContent>
      </Card>
    </div>
  );
}

export default ImportExport;
