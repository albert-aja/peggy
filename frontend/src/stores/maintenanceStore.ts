import { create } from "zustand";
import { apiFetch } from "../lib/apiClient";

export interface MaintenanceState {
  enabled: boolean;
  title: string;
  bannerMessage: string;
  startTime: number | null;
  estimatedEndTime: number | null;
  updatedAt: number;
  updatedBy: string;
}

export const PRESET_BANNER_TEMPLATES = [
  {
    id: "standard",
    label: "⚡ Scheduled Maintenance",
    title: "Scheduled System Maintenance",
    bannerMessage:
      "Peggy mobile services are temporarily undergoing scheduled upgrades to enhance platform performance. Core access will resume shortly.",
    estimatedMinutes: 60,
  },
  {
    id: "security",
    label: "🛡️ Security Patching",
    title: "Security & Encryption Upgrade",
    bannerMessage:
      "Routine cryptographic hardware security patching in progress. Your funds, keys, and transaction vaults remain fully secure.",
    estimatedMinutes: 30,
  },
  {
    id: "database",
    label: "🚀 Core Database Rebalance",
    title: "Database Cluster Synchronization",
    bannerMessage:
      "We are migrating and rebalancing distributed database partitions. Mobile transaction synchronization is temporarily paused.",
    estimatedMinutes: 90,
  },
  {
    id: "partner",
    label: "💳 Payment Partner Maintenance",
    title: "Banking Partner Interruption",
    bannerMessage:
      "Interbank BI-FAST and QRIS settlement switches are undergoing upstream network maintenance. Instant transfers will resume immediately upon partner recovery.",
    estimatedMinutes: 120,
  },
];

interface MaintenanceStoreState {
  state: MaintenanceState;
  loading: boolean;
  toggling: boolean;
  error: string | null;
  fetchStatus: () => Promise<MaintenanceState>;
  toggle: (
    enabled?: boolean,
    customMessage?: string,
    customTitle?: string,
    estimatedEndTime?: number | null
  ) => Promise<MaintenanceState>;
  updateConfig: (config: Partial<MaintenanceState>) => Promise<MaintenanceState>;
}

const DEFAULT_STATE: MaintenanceState = {
  enabled: false,
  title: "Scheduled System Maintenance",
  bannerMessage:
    "Peggy mobile services are temporarily offline for scheduled system upgrades. Core services will resume shortly. We apologize for any inconvenience.",
  startTime: null,
  estimatedEndTime: null,
  updatedAt: Date.now(),
  updatedBy: "SYSTEM",
};

export const useMaintenanceStore = create<MaintenanceStoreState>((set, get) => ({
  state: DEFAULT_STATE,
  loading: false,
  toggling: false,
  error: null,

  fetchStatus: async () => {
    set({ loading: true, error: null });
    try {
      const data = (await apiFetch("/api/v1/gateway/maintenance/status")) as MaintenanceState;
      if (data && typeof data.enabled === "boolean") {
        set({ state: data, loading: false });
        return data;
      }
      set({ loading: false });
      return get().state;
    } catch {
      // If backend gateway is offline, retain local state
      set({ loading: false });
      return get().state;
    }
  },

  toggle: async (
    enabled?: boolean,
    customMessage?: string,
    customTitle?: string,
    estimatedEndTime?: number | null
  ) => {
    const current = get().state;
    const targetEnabled = enabled !== undefined ? enabled : !current.enabled;
    const nextState: MaintenanceState = {
      ...current,
      enabled: targetEnabled,
      title: customTitle || current.title,
      bannerMessage: customMessage || current.bannerMessage,
      startTime: targetEnabled ? Date.now() : null,
      estimatedEndTime: targetEnabled ? (estimatedEndTime ?? current.estimatedEndTime) : null,
      updatedAt: Date.now(),
      updatedBy: "ADMIN",
    };

    // Optimistic UI update
    set({ state: nextState, toggling: true, error: null });

    try {
      const payload = {
        enabled: targetEnabled,
        bannerMessage: nextState.bannerMessage,
        title: nextState.title,
        estimatedEndTime: nextState.estimatedEndTime,
      };
      const res = (await apiFetch("/api/v1/gateway/maintenance/toggle", {
        method: "POST",
        body: payload,
      })) as MaintenanceState;

      if (res && typeof res.enabled === "boolean") {
        set({ state: res, toggling: false });
        return res;
      }
      set({ toggling: false });
      return nextState;
    } catch {
      // In standalone frontend mode or proxy error, persist optimistic state
      set({ toggling: false });
      return nextState;
    }
  },

  updateConfig: async (config: Partial<MaintenanceState>) => {
    const current = get().state;
    const nextState: MaintenanceState = {
      ...current,
      ...config,
      updatedAt: Date.now(),
      updatedBy: "ADMIN",
    };

    set({ state: nextState, loading: true, error: null });

    try {
      const res = (await apiFetch("/api/v1/gateway/maintenance/config", {
        method: "PUT",
        body: nextState,
      })) as MaintenanceState;

      if (res && typeof res.enabled === "boolean") {
        set({ state: res, loading: false });
        return res;
      }
      set({ loading: false });
      return nextState;
    } catch {
      set({ loading: false });
      return nextState;
    }
  },
}));
