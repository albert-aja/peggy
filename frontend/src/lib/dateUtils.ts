/**
 * Timezone utilities for Peggy Admin Panel & Web Application.
 * Standardizes parsing of UTC ISO-8601 strings and presentation
 * in browser / user-selected timezone.
 */

export function getClientTimezone(): string {
  try {
    return Intl.DateTimeFormat().resolvedOptions().timeZone || 'UTC';
  } catch {
    return 'UTC';
  }
}

/**
 * Safely parses any ISO date string into a Date object.
 * If the string does not end in 'Z' or have an offset, treats as UTC.
 */
export function parseUtcDate(value: string | number | Date | null | undefined): Date | null {
  if (!value) return null;
  if (value instanceof Date) return value;
  if (typeof value === 'number') return new Date(value);

  let str = value.trim();
  // If no timezone offset or Z provided, append Z to ensure UTC interpretation
  if (!str.endsWith('Z') && !str.includes('+') && !/T.*\d{2}-\d{2}/.test(str)) {
    str += 'Z';
  }
  const d = new Date(str);
  return isNaN(d.getTime()) ? null : d;
}

/**
 * Formats a date into a localized string respecting the specified or client timezone.
 */
export function formatDateTime(
  value: string | number | Date | null | undefined,
  timeZone: string = getClientTimezone()
): string {
  const d = parseUtcDate(value);
  if (!d) return '—';

  try {
    return new Intl.DateTimeFormat('default', {
      year: 'numeric',
      month: 'short',
      day: '2-digit',
      hour: '2-digit',
      minute: '2-digit',
      second: '2-digit',
      timeZone,
    }).format(d);
  } catch {
    return d.toLocaleString();
  }
}

export function formatDate(
  value: string | number | Date | null | undefined,
  timeZone: string = getClientTimezone()
): string {
  const d = parseUtcDate(value);
  if (!d) return '—';

  try {
    return new Intl.DateTimeFormat('default', {
      year: 'numeric',
      month: 'short',
      day: '2-digit',
      timeZone,
    }).format(d);
  } catch {
    return d.toLocaleDateString();
  }
}
