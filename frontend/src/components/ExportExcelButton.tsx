import { useState } from "react";
import { useTranslation } from "react-i18next";
import { FileSpreadsheet, Loader2 } from "lucide-react";
import { Button } from "./Button";
import { useToast } from "./Toast";
import { cn } from "../lib/utils";

interface ExportExcelButtonProps {
  onExport: () => void | Promise<void>;
  label?: string;
  count?: number;
  disabled?: boolean;
  size?: "sm" | "md" | "lg";
  variant?: "outline" | "secondary" | "default" | "ghost";
  className?: string;
  successMessage?: string;
}

export function ExportExcelButton({
  onExport,
  label,
  count,
  disabled = false,
  size = "md",
  variant = "outline",
  className,
  successMessage,
}: ExportExcelButtonProps) {
  const { t } = useTranslation();
  const toast = useToast();
  const [isExporting, setIsExporting] = useState(false);

  const handleClick = async () => {
    if (isExporting || disabled) return;
    setIsExporting(true);
    try {
      await onExport();
      toast.success(successMessage || t("common.exportSuccess", { defaultValue: "Excel file exported successfully!" }));
    } catch (err) {
      console.error("Export error:", err);
      toast.error((err as Error)?.message || t("common.exportError", { defaultValue: "Failed to export Excel file." }));
    } finally {
      setIsExporting(false);
    }
  };

  const buttonText = label || t("common.exportExcel", { defaultValue: "Export Excel" });

  return (
    <Button
      type="button"
      variant={variant}
      size={size}
      onClick={handleClick}
      disabled={disabled || isExporting}
      className={cn(
        "gap-2 border-emerald-600/40 text-emerald-600 hover:bg-emerald-50 hover:text-emerald-700 dark:border-emerald-500/30 dark:text-emerald-400 dark:hover:bg-emerald-950/40 transition-all shadow-sm",
        className
      )}
      title={buttonText}
    >
      {isExporting ? (
        <Loader2 size={size === "sm" ? 14 : 16} className="animate-spin" />
      ) : (
        <FileSpreadsheet size={size === "sm" ? 14 : 16} className="text-emerald-600 dark:text-emerald-400" />
      )}
      <span>{isExporting ? t("common.exporting", { defaultValue: "Exporting..." }) : buttonText}</span>
      {count !== undefined && !isExporting && (
        <span className="ml-1 px-1.5 py-0.5 text-xs rounded-full bg-emerald-100 text-emerald-800 dark:bg-emerald-900/60 dark:text-emerald-200">
          {count}
        </span>
      )}
    </Button>
  );
}
