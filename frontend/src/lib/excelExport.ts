import * as XLSX from "xlsx";
import type { Category } from "../stores/categoryStore";
import type { Subcategory } from "../stores/subcategoryStore";
import type { Institution } from "../stores/institutionStore";
import type { Currency } from "../stores/currencyStore";
import type { Country } from "../stores/countryStore";
import type { PocketType } from "../stores/pocketTypeStore";
import type { Merchant } from "../stores/merchantStore";
import type { MerchantTag } from "../stores/merchantTagStore";
import type { MasterDataRequest } from "../stores/masterDataRequestStore";

export interface ExcelSheetData {
  sheetName: string;
  data: Record<string, unknown>[];
}

export interface ExportExcelOptions {
  filename: string;
  sheets: ExcelSheetData[];
}

/**
 * Calculates responsive column widths for an Excel worksheet based on content length.
 */
function calculateColumnWidths(data: Record<string, unknown>[]): { wch: number }[] {
  if (data.length === 0) return [];
  const keys = Object.keys(data[0]);
  return keys.map((key) => {
    let maxLength = key.length;
    for (const row of data) {
      const val = row[key];
      const str = val === null || val === undefined ? "" : String(val);
      if (str.length > maxLength) {
        maxLength = str.length;
      }
    }
    // Constrain width between 10 and 55 characters
    return { wch: Math.min(Math.max(maxLength + 3, 10), 55) };
  });
}

/**
 * Cleanly format an ISO timestamp string into YYYY-MM-DD HH:mm:ss
 */
function formatTimestamp(isoStr?: string): string {
  if (!isoStr) return "";
  try {
    const d = new Date(isoStr);
    if (isNaN(d.getTime())) return isoStr;
    return d.toISOString().replace("T", " ").replace(/\.\d+Z$/, "");
  } catch {
    return isoStr;
  }
}

/**
 * Core export function that converts sheets into an XLSX workbook and triggers download.
 */
export function exportToExcel({ filename, sheets }: ExportExcelOptions): void {
  const wb = XLSX.utils.book_new();

  let hasData = false;
  sheets.forEach(({ sheetName, data }) => {
    // Sanitize sheet name: max 31 characters, remove invalid chars \ / ? * [ ] :
    const cleanSheetName = sheetName.replace(/[\\/?*[\]:]/g, "").slice(0, 31) || "Sheet";
    
    // Fallback if data is empty: create an empty sheet with a placeholder header
    const rows = data.length > 0 ? data : [{ "Status": "No data available" }];
    const ws = XLSX.utils.json_to_sheet(rows);

    // Apply auto-sizing column widths
    ws["!cols"] = calculateColumnWidths(rows);

    XLSX.utils.book_append_sheet(wb, ws, cleanSheetName);
    if (data.length > 0) hasData = true;
  });

  // Ensure valid filename extension
  const safeFilename = filename.endsWith(".xlsx") ? filename : `${filename}.xlsx`;
  XLSX.writeFile(wb, safeFilename);
}

// -------------------------------------------------------------
// Formatters for each Master Data Entity
// -------------------------------------------------------------

export function formatCategoriesForExport(categories: Category[]) {
  return categories.map((c, index) => ({
    "No": index + 1,
    "ID": c.id,
    "Name": c.name,
    "Type": c.type === "income" ? "Income" : "Expense",
    "Sort Order": c.sort_order ?? 0,
    "SVG Icon Path": c.svg_path || "",
  }));
}

export function formatSubcategoriesForExport(
  subcategories: Subcategory[],
  categoriesMap: Map<string, string> = new Map()
) {
  return subcategories.map((s, index) => ({
    "No": index + 1,
    "ID": s.id,
    "Subcategory Name": s.name,
    "Category Name": categoriesMap.get(s.category_id) || s.category_id || "",
    "Category ID": s.category_id,
    "Is Essential": s.is_essential ? "Yes" : "No",
    "User ID": s.user_id || "System Default",
  }));
}

export function formatInstitutionsForExport(
  institutions: Institution[],
  typeMap: Map<string, string> = new Map()
) {
  return institutions.map((inst, index) => ({
    "No": index + 1,
    "ID": inst.id,
    "Institution Name": inst.name,
    "Code": inst.code || "",
    "Institution Type": (inst.institution_type_id && typeMap.get(inst.institution_type_id)) || inst.institution_type_id || "",
    "Type ID": inst.institution_type_id || "",
    "Description": inst.description || "",
    "Logo Path": inst.icon_logo || "",
  }));
}

export function formatCurrenciesForExport(currencies: Currency[]) {
  return currencies.map((curr, index) => ({
    "No": index + 1,
    "ID": curr.id,
    "Currency Code": curr.code,
    "Currency Name": curr.name,
    "Symbol": curr.symbol || "",
    "Decimal Places": curr.decimal_places ?? 2,
  }));
}

export function formatCountriesForExport(
  countries: Country[],
  currenciesMap: Map<string, { code: string; name: string }> = new Map()
) {
  return countries.map((cnt, index) => {
    const curr = cnt.currency_id ? currenciesMap.get(cnt.currency_id) : undefined;
    return {
      "No": index + 1,
      "ID": cnt.id,
      "Country Name": cnt.name,
      "ISO-2 Code": cnt.iso2_code,
      "ISO-3 Code": cnt.iso3_code || "",
      "Currency Code": curr?.code || cnt.currency?.code || "",
      "Currency Name": curr?.name || cnt.currency?.name || "",
      "Currency ID": cnt.currency_id || "",
    };
  });
}

export function formatPocketTypesForExport(pocketTypes: PocketType[]) {
  return pocketTypes.map((pt, index) => ({
    "No": index + 1,
    "ID": pt.id,
    "Type Name": pt.name,
    "Description": pt.description || "",
    "Icon": pt.icon || "",
    "Color": pt.color || "",
  }));
}

export function formatMerchantsForExport(merchants: Merchant[]) {
  return merchants.map((m, index) => ({
    "No": index + 1,
    "ID": m.id,
    "Merchant Name": m.name,
    "Description": m.description || "",
    "Logo Path": m.icon_logo || "",
  }));
}

export function formatMerchantTagsForExport(merchantTags: MerchantTag[]) {
  return merchantTags.map((mt, index) => ({
    "No": index + 1,
    "ID": mt.id,
    "Tag Name": mt.name,
    "Description": mt.description || "",
  }));
}

export function formatMasterDataRequestsForExport(requests: MasterDataRequest[]) {
  return requests.map((req, index) => ({
    "No": index + 1,
    "Ticket Code": req.ticketCode || req.id,
    "Category": req.category === "INS" ? "Institution" : req.category === "MRC" ? "Merchant" : req.category,
    "Scope": req.scope === "LOCAL" ? "Local" : req.scope === "GLB" ? "Global" : req.scope,
    "Requested Name": req.requestedName,
    "Normalized Name": req.normalizedName,
    "Status": req.status,
    "Country Code": req.countryCode || "",
    "Requester ID": req.requesterId || "",
    "Reviewer ID": req.reviewerId || "",
    "Review Notes": req.reviewNotes || "",
    "Rejection Reason": req.rejectionReason || "",
    "Created Date": formatTimestamp(req.createTime),
    "Updated Date": formatTimestamp(req.updateTime),
  }));
}

/**
 * Returns a standardized timestamp string for exported filenames: YYYY-MM-DD
 */
export function getExportDateSuffix(): string {
  const now = new Date();
  const year = now.getFullYear();
  const month = String(now.getMonth() + 1).padStart(2, "0");
  const day = String(now.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}
