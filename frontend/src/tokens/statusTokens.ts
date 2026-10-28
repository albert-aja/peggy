/**
 * Standardized Admin Status Badge Design Tokens
 * 
 * Canonical tokens:
 * - PENDING: Amber (Awaiting review, queued, in-progress, open, running)
 * - APPROVED: Emerald (Approved, active, completed, resolved, verified)
 * - REJECTED: Crimson (Rejected, failed, blocked, confirmed fraud, denied)
 * - DISABLED: Slate/Gray (Disabled, suspended, frozen, paused, dismissed)
 * - ARCHIVED: Purple (Archived, escalated, historical, deprecated)
 */

import {
  Clock,
  CheckCircle2,
  XCircle,
  Ban,
  Archive,
  type LucideIcon,
} from "lucide-react";

export type StandardStatus =
  | "PENDING"
  | "APPROVED"
  | "REJECTED"
  | "DISABLED"
  | "ARCHIVED";

export interface StatusTokenConfig {
  token: StandardStatus;
  label: string;
  colorName: "amber" | "emerald" | "crimson" | "slate" | "purple";
  badgeClasses: string;
  borderClass: string;
  textClass: string;
  bgClass: string;
  dotClass: string;
  filterActiveClasses: string;
  softBgClass: string;
  icon: LucideIcon;
}

export const STATUS_TOKENS: Record<StandardStatus, StatusTokenConfig> = {
  PENDING: {
    token: "PENDING",
    label: "Pending",
    colorName: "amber",
    badgeClasses:
      "bg-amber-500/10 text-amber-700 border-amber-500/30 dark:bg-amber-500/15 dark:text-amber-300 dark:border-amber-500/30",
    borderClass: "border-amber-500/30",
    textClass: "text-amber-700 dark:text-amber-300",
    bgClass: "bg-amber-500/10 dark:bg-amber-500/15",
    dotClass: "bg-amber-500",
    filterActiveClasses:
      "bg-amber-500/15 text-amber-700 dark:text-amber-300 border-amber-500/50 shadow-sm ring-1 ring-amber-500/30 font-semibold",
    softBgClass: "bg-amber-50 dark:bg-amber-950/20",
    icon: Clock,
  },
  APPROVED: {
    token: "APPROVED",
    label: "Approved",
    colorName: "emerald",
    badgeClasses:
      "bg-emerald-500/10 text-emerald-700 border-emerald-500/30 dark:bg-emerald-500/15 dark:text-emerald-300 dark:border-emerald-500/30",
    borderClass: "border-emerald-500/30",
    textClass: "text-emerald-700 dark:text-emerald-300",
    bgClass: "bg-emerald-500/10 dark:bg-emerald-500/15",
    dotClass: "bg-emerald-500",
    filterActiveClasses:
      "bg-emerald-500/15 text-emerald-700 dark:text-emerald-300 border-emerald-500/50 shadow-sm ring-1 ring-emerald-500/30 font-semibold",
    softBgClass: "bg-emerald-50 dark:bg-emerald-950/20",
    icon: CheckCircle2,
  },
  REJECTED: {
    token: "REJECTED",
    label: "Rejected",
    colorName: "crimson",
    badgeClasses:
      "bg-rose-500/10 text-rose-700 border-rose-500/30 dark:bg-rose-500/15 dark:text-rose-300 dark:border-rose-500/30",
    borderClass: "border-rose-500/30",
    textClass: "text-rose-700 dark:text-rose-300",
    bgClass: "bg-rose-500/10 dark:bg-rose-500/15",
    dotClass: "bg-rose-500",
    filterActiveClasses:
      "bg-rose-500/15 text-rose-700 dark:text-rose-300 border-rose-500/50 shadow-sm ring-1 ring-rose-500/30 font-semibold",
    softBgClass: "bg-rose-50 dark:bg-rose-950/20",
    icon: XCircle,
  },
  DISABLED: {
    token: "DISABLED",
    label: "Disabled",
    colorName: "slate",
    badgeClasses:
      "bg-slate-500/10 text-slate-700 border-slate-500/30 dark:bg-slate-500/15 dark:text-slate-300 dark:border-slate-500/30",
    borderClass: "border-slate-500/30",
    textClass: "text-slate-700 dark:text-slate-300",
    bgClass: "bg-slate-500/10 dark:bg-slate-500/15",
    dotClass: "bg-slate-400 dark:bg-slate-500",
    filterActiveClasses:
      "bg-slate-500/15 text-slate-700 dark:text-slate-300 border-slate-500/50 shadow-sm ring-1 ring-slate-500/30 font-semibold",
    softBgClass: "bg-slate-50 dark:bg-slate-900/30",
    icon: Ban,
  },
  ARCHIVED: {
    token: "ARCHIVED",
    label: "Archived",
    colorName: "purple",
    badgeClasses:
      "bg-purple-500/10 text-purple-700 border-purple-500/30 dark:bg-purple-500/15 dark:text-purple-300 dark:border-purple-500/30",
    borderClass: "border-purple-500/30",
    textClass: "text-purple-700 dark:text-purple-300",
    bgClass: "bg-purple-500/10 dark:bg-purple-500/15",
    dotClass: "bg-purple-500",
    filterActiveClasses:
      "bg-purple-500/15 text-purple-700 dark:text-purple-300 border-purple-500/50 shadow-sm ring-1 ring-purple-500/30 font-semibold",
    softBgClass: "bg-purple-50 dark:bg-purple-950/20",
    icon: Archive,
  },
};

/**
 * Normalizes any free-form status string or enum value into one of the 5 canonical design tokens.
 */
export function normalizeStatus(rawStatus?: string | null): StandardStatus {
  if (!rawStatus) return "PENDING";
  const normalized = String(rawStatus).trim().toUpperCase();

  switch (normalized) {
    // PENDING (Amber)
    case "PENDING":
    case "PROCESSING":
    case "RUNNING":
    case "IN_PROGRESS":
    case "REVIEW":
    case "OPEN":
    case "SUBMITTED":
    case "QUEUED":
    case "WAITING":
    case "ACKNOWLEDGED":
      return "PENDING";

    // APPROVED (Emerald)
    case "APPROVED":
    case "ACTIVE":
    case "DONE":
    case "RESOLVED":
    case "SUCCESS":
    case "COMPLETED":
    case "HEALTHY":
    case "DELIVERED":
    case "PUBLISHED":
    case "ENABLED":
    case "CONFIRMED":
    case "SETTLED":
    case "PAID":
    case "FALSE_POSITIVE":
      return "APPROVED";

    // REJECTED (Crimson)
    case "REJECTED":
    case "FAILED":
    case "FAILURE":
    case "CRITICAL":
    case "CONFIRMED_FRAUD":
    case "BLOCKED":
    case "ERROR":
    case "DENIED":
    case "DECLINED":
    case "CANCELLED":
      return "REJECTED";

    // DISABLED (Slate/Gray)
    case "DISABLED":
    case "INACTIVE":
    case "SUSPENDED":
    case "FROZEN":
    case "PAUSED":
    case "DISMISSED":
    case "OFF":
    case "DEGRADED":
    case "REVOKED":
      return "DISABLED";

    // ARCHIVED (Purple)
    case "ARCHIVED":
    case "ESCALATED":
    case "RETIRED":
    case "DEPRECATED":
    case "HISTORICAL":
    case "PURGED":
      return "ARCHIVED";

    default:
      return "PENDING";
  }
}

/**
 * Returns user-facing canonical terminology for a raw status string.
 */
export function getStatusLabel(
  rawStatus?: string | null,
  overrideLabel?: string
): string {
  if (overrideLabel) return overrideLabel;
  if (!rawStatus) return STATUS_TOKENS.PENDING.label;

  const token = normalizeStatus(rawStatus);

  // Preserve friendly case if already descriptive, else canonical label
  const rawUpper = String(rawStatus).trim().toUpperCase();
  if (rawUpper === "DONE") return "Approved";
  if (rawUpper === "FROZEN") return "Disabled (Frozen)";
  if (rawUpper === "SUSPENDED") return "Disabled (Suspended)";
  if (rawUpper === "ACTIVE") return "Active";
  if (rawUpper === "CONFIRMED_FRAUD") return "Confirmed Fraud";
  if (rawUpper === "FALSE_POSITIVE") return "False Positive";
  if (rawUpper === "OPEN") return "Open";
  if (rawUpper === "RESOLVED") return "Resolved";
  if (rawUpper === "DISMISSED") return "Dismissed";
  if (rawUpper === "ESCALATED") return "Escalated";

  return STATUS_TOKENS[token].label;
}
