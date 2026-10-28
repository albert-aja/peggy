import React from "react";
import {
  STATUS_TOKENS,
  normalizeStatus,
  getStatusLabel,
  type StandardStatus,
} from "../tokens/statusTokens";
import { cn } from "../lib/utils";

export interface StatusBadgeProps {
  status?: StandardStatus | string | null;
  label?: string;
  size?: "xs" | "sm" | "md" | "lg";
  showIcon?: boolean;
  showDot?: boolean;
  pulse?: boolean;
  className?: string;
}

export function StatusBadge({
  status,
  label,
  size = "sm",
  showIcon = true,
  showDot = false,
  pulse = false,
  className,
}: StatusBadgeProps) {
  const token = normalizeStatus(status);
  const config = STATUS_TOKENS[token];
  const displayLabel = getStatusLabel(status, label);
  const IconComponent = config.icon;

  const sizeClasses = {
    xs: "text-[10px] px-1.5 py-0.5 gap-1",
    sm: "text-xs px-2.5 py-0.5 gap-1.5",
    md: "text-xs px-3 py-1 gap-2 font-semibold",
    lg: "text-sm px-3.5 py-1.5 gap-2.5 font-bold",
  };

  const iconSizes = {
    xs: 10,
    sm: 12,
    md: 14,
    lg: 16,
  };

  return (
    <span
      className={cn(
        "inline-flex items-center rounded-full font-medium border transition-colors whitespace-nowrap",
        config.badgeClasses,
        sizeClasses[size],
        className
      )}
      data-status-token={token}
    >
      {showDot && (
        <span
          className={cn(
            "w-1.5 h-1.5 rounded-full shrink-0",
            config.dotClass,
            pulse && "animate-pulse"
          )}
        />
      )}
      {showIcon && !showDot && (
        <IconComponent
          size={iconSizes[size]}
          className={cn("shrink-0", pulse && "animate-spin")}
        />
      )}
      <span>{displayLabel}</span>
    </span>
  );
}

export interface StatusDotProps {
  status?: StandardStatus | string | null;
  size?: "sm" | "md" | "lg";
  pulse?: boolean;
  title?: string;
  className?: string;
}

export function StatusDot({
  status,
  size = "md",
  pulse = false,
  title,
  className,
}: StatusDotProps) {
  const token = normalizeStatus(status);
  const config = STATUS_TOKENS[token];

  const dotSizes = {
    sm: "w-1.5 h-1.5",
    md: "w-2 h-2",
    lg: "w-2.5 h-2.5",
  };

  return (
    <span
      title={title || config.label}
      className={cn(
        "inline-block rounded-full shrink-0",
        config.dotClass,
        dotSizes[size],
        pulse && "animate-pulse",
        className
      )}
      data-status-token={token}
    />
  );
}
