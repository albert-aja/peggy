import { create } from "zustand";
import { apiFetch } from "../lib/apiClient";
import type { ApiError } from "../lib/apiClient";

const getToken = (): string => localStorage.getItem("admin_token") || "";

export interface Integration {
  id: string;
  name: string;
  base_url: string;
  auth_type?: string;
  auth_value?: string;
  auth_param_name?: string;
  auth_position?: string;
  created_at?: string;
  updated_at?: string;
}

export interface IntegrationEndpoint {
  id: string;
  integration_id: string;
  name: string;
  path: string;
  method: string;
  query_template?: Record<string, unknown>;
  body_template?: Record<string, unknown>;
  header_template?: Record<string, unknown>;
}

export interface IntegrationParam {
  id: string;
  service_id: string;
  key: string;
  label?: string;
  type: string;
  required: boolean;
  position: string;
  default_value?: string;
}

export interface IntegrationHeader {
  id: string;
  integration_id: string;
  key: string;
  value: string;
}

export interface IntegrationLog {
  id: string;
  service_id?: string;
  request_method?: string;
  request_url?: string;
  request_headers?: Record<string, unknown>;
  request_query?: Record<string, unknown>;
  request_body?: unknown;
  response_status?: number;
  response_headers?: Record<string, unknown>;
  response_body?: unknown;
  error_message?: string;
  duration_ms?: number;
  created_at?: string;
}

export interface ExecuteResponse {
  status: number;
  headers: Record<string, string>;
  body: unknown;
  log_id: string;
}

interface IntegrationPlaygroundState {
  integrations: Integration[];
  selectedIntegration: Integration | null;
  endpoints: IntegrationEndpoint[];
  selectedEndpoint: IntegrationEndpoint | null;
  params: IntegrationParam[];
  headers: IntegrationHeader[];
  logs: IntegrationLog[];
  loading: boolean;
  executing: boolean;
  error: string | null;
  lastResult: ExecuteResponse | null;

  fetchIntegrations: () => Promise<void>;
  createIntegration: (
    data: Omit<Integration, "id" | "created_at" | "updated_at">,
  ) => Promise<Integration>;
  updateIntegration: (
    id: string,
    data: Omit<Integration, "id" | "created_at" | "updated_at">,
  ) => Promise<Integration>;
  deleteIntegration: (id: string) => Promise<void>;
  selectIntegration: (integration: Integration | null) => void;

  fetchEndpoints: (integrationId: string) => Promise<void>;
  createEndpoint: (
    data: Omit<IntegrationEndpoint, "id">,
  ) => Promise<IntegrationEndpoint>;
  updateEndpoint: (
    id: string,
    data: Omit<IntegrationEndpoint, "id">,
  ) => Promise<IntegrationEndpoint>;
  deleteEndpoint: (id: string) => Promise<void>;
  selectEndpoint: (endpoint: IntegrationEndpoint | null) => void;

  fetchParams: (serviceId: string) => Promise<void>;
  createParam: (
    data: Omit<IntegrationParam, "id">,
  ) => Promise<IntegrationParam>;
  updateParam: (
    id: string,
    data: Omit<IntegrationParam, "id">,
  ) => Promise<IntegrationParam>;
  deleteParam: (id: string) => Promise<void>;

  fetchHeaders: (integrationId: string) => Promise<void>;
  createHeader: (
    data: Omit<IntegrationHeader, "id">,
  ) => Promise<IntegrationHeader>;
  deleteHeader: (id: string) => Promise<void>;

  executeEndpoint: (
    serviceId: string,
    params: Record<string, unknown>,
  ) => Promise<ExecuteResponse>;

  fetchLogs: (limit?: number) => Promise<void>;
  clearResult: () => void;
}

export const useIntegrationPlaygroundStore = create<IntegrationPlaygroundState>(
  (set, get) => ({
    integrations: [],
    selectedIntegration: null,
    endpoints: [],
    selectedEndpoint: null,
    params: [],
    headers: [],
    logs: [],
    loading: false,
    executing: false,
    error: null,
    lastResult: null,

    // ── Integrations ──────────────────────────────────────────
    fetchIntegrations: async () => {
      set({ loading: true, error: null });
      try {
        const data = await apiFetch("/api/integrations", { token: getToken() });
        set({ integrations: data as Integration[], loading: false });
      } catch (e) {
        set({ error: (e as ApiError).message, loading: false });
      }
    },

    createIntegration: async (data) => {
      const created = (await apiFetch("/api/integrations", {
        method: "POST",
        token: getToken(),
        body: data,
      })) as Integration;
      set((s) => ({ integrations: [created, ...s.integrations] }));
      return created;
    },

    updateIntegration: async (id, data) => {
      const updated = (await apiFetch(`/api/integrations/${id}`, {
        method: "PUT",
        token: getToken(),
        body: data,
      })) as Integration;
      set((s) => ({
        integrations: s.integrations.map((i) => (i.id === id ? updated : i)),
        selectedIntegration:
          s.selectedIntegration?.id === id ? updated : s.selectedIntegration,
      }));
      return updated;
    },

    deleteIntegration: async (id) => {
      await apiFetch(`/api/integrations/${id}`, {
        method: "DELETE",
        token: getToken(),
      });
      set((s) => ({
        integrations: s.integrations.filter((i) => i.id !== id),
        selectedIntegration:
          s.selectedIntegration?.id === id ? null : s.selectedIntegration,
        endpoints: s.selectedIntegration?.id === id ? [] : s.endpoints,
      }));
    },

    selectIntegration: (integration) => {
      set({
        selectedIntegration: integration,
        selectedEndpoint: null,
        params: [],
        lastResult: null,
      });
      if (integration) {
        get().fetchEndpoints(integration.id);
        get().fetchHeaders(integration.id);
      }
    },

    // ── Endpoints ─────────────────────────────────────────────
    fetchEndpoints: async (integrationId) => {
      set({ loading: true, error: null });
      try {
        const data = await apiFetch(
          `/api/integrations/${integrationId}/services`,
          { token: getToken() },
        );
        set({ endpoints: data as IntegrationEndpoint[], loading: false });
      } catch (e) {
        set({ error: (e as ApiError).message, loading: false });
      }
    },

    createEndpoint: async (data) => {
      const created = (await apiFetch("/api/integration-services", {
        method: "POST",
        token: getToken(),
        body: data,
      })) as IntegrationEndpoint;
      set((s) => ({ endpoints: [...s.endpoints, created] }));
      return created;
    },

    updateEndpoint: async (id, data) => {
      const updated = (await apiFetch(`/api/integration-services/${id}`, {
        method: "PUT",
        token: getToken(),
        body: data,
      })) as IntegrationEndpoint;
      set((s) => ({
        endpoints: s.endpoints.map((e) => (e.id === id ? updated : e)),
        selectedEndpoint:
          s.selectedEndpoint?.id === id ? updated : s.selectedEndpoint,
      }));
      return updated;
    },

    deleteEndpoint: async (id) => {
      await apiFetch(`/api/integration-services/${id}`, {
        method: "DELETE",
        token: getToken(),
      });
      set((s) => ({
        endpoints: s.endpoints.filter((e) => e.id !== id),
        selectedEndpoint:
          s.selectedEndpoint?.id === id ? null : s.selectedEndpoint,
      }));
    },

    selectEndpoint: (endpoint) => {
      set({ selectedEndpoint: endpoint, lastResult: null });
      if (endpoint) get().fetchParams(endpoint.id);
    },

    // ── Params ────────────────────────────────────────────────
    fetchParams: async (serviceId) => {
      const data = await apiFetch(
        `/api/integration-services/${serviceId}/params`,
        { token: getToken() },
      );
      set({ params: data as IntegrationParam[] });
    },

    createParam: async (data) => {
      const created = (await apiFetch("/api/integration-params", {
        method: "POST",
        token: getToken(),
        body: data,
      })) as IntegrationParam;
      set((s) => ({ params: [...s.params, created] }));
      return created;
    },

    updateParam: async (id, data) => {
      const updated = (await apiFetch(`/api/integration-params/${id}`, {
        method: "PUT",
        token: getToken(),
        body: data,
      })) as IntegrationParam;
      set((s) => ({
        params: s.params.map((p) => (p.id === id ? updated : p)),
      }));
      return updated;
    },

    deleteParam: async (id) => {
      await apiFetch(`/api/integration-params/${id}`, {
        method: "DELETE",
        token: getToken(),
      });
      set((s) => ({ params: s.params.filter((p) => p.id !== id) }));
    },

    // ── Headers ───────────────────────────────────────────────
    fetchHeaders: async (integrationId) => {
      const data = await apiFetch(
        `/api/integrations/${integrationId}/headers`,
        { token: getToken() },
      );
      set({ headers: data as IntegrationHeader[] });
    },

    createHeader: async (data) => {
      const created = (await apiFetch("/api/integration-headers", {
        method: "POST",
        token: getToken(),
        body: data,
      })) as IntegrationHeader;
      set((s) => ({ headers: [...s.headers, created] }));
      return created;
    },

    deleteHeader: async (id) => {
      await apiFetch(`/api/integration-headers/${id}`, {
        method: "DELETE",
        token: getToken(),
      });
      set((s) => ({ headers: s.headers.filter((h) => h.id !== id) }));
    },

    // ── Execute ───────────────────────────────────────────────
    executeEndpoint: async (serviceId, params) => {
      set({ executing: true, error: null, lastResult: null });
      try {
        const result = (await apiFetch(`/api/execute/${serviceId}`, {
          method: "POST",
          token: getToken(),
          body: { params },
        })) as ExecuteResponse;
        set({ executing: false, lastResult: result });
        return result;
      } catch (e) {
        set({ executing: false, error: (e as ApiError).message });
        throw e;
      }
    },

    // ── Logs ──────────────────────────────────────────────────
    fetchLogs: async (limit = 50) => {
      const data = await apiFetch(`/api/integration-logs?limit=${limit}`, {
        token: getToken(),
      });
      set({ logs: data as IntegrationLog[] });
    },

    clearResult: () => set({ lastResult: null }),
  }),
);
