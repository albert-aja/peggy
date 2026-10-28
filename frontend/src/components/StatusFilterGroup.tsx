import React from "react";
import {
  STATUS_TOKENS,
  normalizeStatus,
  type StandardStatus,
} from "../tokens/statusTokens";
import { cn } from "../lib/utils";

export interface StatusFilterOption {
  id: string;
  label: string;
  token?: StandardStatus | string;
  count?: number;
}

export interface StatusFilterGroupProps {
  options: StatusFilterOption[];
  value: string;
  onChange: (id: string) => void;
  className?: string;
  size?: "sm" | "md";
}

export function StatusFilterGroup({
  options,
  value,
  onChange,
  className,
  size = "sm",
}: StatusFilterGroupProps) {
  return (
    <div
      className={cn(
        "flex flex-wrap items-center gap-1.5 p-1 rounded-xl bg-muted/60 border border-border/50",
        className
      )}
      role="group"
      aria-label="Filter by status"
    >
      {options.map((opt) => {
        const isSelected = value === opt.id;
        const isAll = opt.id === "ALL" || opt.id === "";
        const token = isAll ? null : normalizeStatus(opt.token || opt.id);
        const config = token ? STATUS_TOKENS[token] : null;

        let activeClasses =
          "bg-primary text-primary-foreground border-primary shadow-sm font-semibold";
        if (config) {
          activeClasses = config.filterActiveClasses;
        }

        const sizeClasses =
          size === "sm"
            ? "px-2.5 py-1 text-xs"
            : "px-3 py-1.5 text-xs sm:text-sm";

        return (
          <button
            key={opt.id}
            type="button"
            onClick={() => onChange(opt.id)}
            className={cn(
              "inline-flex items-center gap-1.5 rounded-lg border transition-all duration-150 select-none",
              sizeClasses,
              isSelected
                ? activeClasses
                : "bg-background/80 text-muted-foreground border-transparent hover:bg-background hover:text-foreground hover:border-border/60"
            )}
            data-filter-id={opt.id}
            data-active={isSelected ? "true" : "false"}
          >
            {config && (
              <span
                className={cn(
                  "w-1.5 h-1.5 rounded-full shrink-0",
                  isSelected ? config.dotClass : "bg-muted-foreground/40"
                )}
              />
            )}
            <span>{opt.label}</span>
            {typeof opt.count === "number" && (
              <span
                className={cn(
                  "ml-0.5 text-[10px] px-1.5 py-0.2 rounded-full font-mono",
                  isSelected
                    ? "bg-black/10 dark:bg-white/10"
                    : "bg-muted text-muted-foreground"
                )}
              >
                {opt.count}
              </span>
            )}
          </button>
        );
      })}
    </div>
  );
}
