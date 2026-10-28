import { create } from "zustand";
import { apiFetch } from "../lib/apiClient";

export interface MasterDataRequest {
  id: string;
  ticketCode: string;
  category: "INS" | "MRC";
  scope: "LOCAL" | "GLB";
  countryCode?: string;
  countryId?: number;
  requestedName: string;
  normalizedName: string;
  status: "PENDING" | "PROCESSING" | "DONE" | "APPROVED" | "REJECTED";
  requesterId: string;
  reviewerId?: string;
  reviewNotes?: string;
  rejectionReason?: string;
  possibleDuplicateId?: number;
  resultEntityType?: string;
  resultEntityId?: string;
  payload?: string;
  createTime?: string;
  updateTime?: string;
}

export interface MerchantDuplicateCandidate {
  id: number;
  name: string;
  normalizedName: string;
  matchType: "EXACT" | "ALIAS" | "FUZZY";
  similarityScore: number;
  isVerified?: boolean;
  countryId?: number;
  iconLogo?: string;
}

export interface PendingPocketIntent {
  id: string;
  requestId: string;
  requesterId: string;
  pocketPayload: string;
  status: "WAITING" | "PROCESSING" | "COMPLETED" | "FAILED" | "CANCELLED";
  createdPocketId?: string;
  idempotencyKey: string;
  errorMessage?: string;
  retryCount?: number;
  createTime?: string;
  updateTime?: string;
}

export interface MasterDataRequestDetail extends MasterDataRequest {
  possibleDuplicates?: MerchantDuplicateCandidate[];
  pendingIntent?: PendingPocketIntent;
  resultEntity?: unknown;
}

interface RequestFilterParams {
  page?: number;
  size?: number;
  status?: string;
  category?: string;
  countryCode?: string;
  search?: string;
}

interface MasterDataRequestState {
  items: MasterDataRequest[];
  total: number;
  page: number;
  size: number;
  loading: boolean;
  actionLoading: boolean;
  error: string | null;
  selectedDetail: MasterDataRequestDetail | null;

  fetchRequests: (params?: RequestFilterParams) => Promise<void>;
  fetchDetail: (id: string) => Promise<MasterDataRequestDetail>;
  approveRequest: (id: string, notes?: string) => Promise<MasterDataRequestDetail>;
  rejectRequest: (id: string, reason: string, notes?: string) => Promise<MasterDataRequestDetail>;
  addAlias: (id: string, existingMerchantId: number, notes?: string) => Promise<MasterDataRequestDetail>;
  retryIntent: (intentId: string, institutionId?: number) => Promise<boolean>;
  clearSelected: () => void;
}

export const useMasterDataRequestStore = create<MasterDataRequestState>((set, get) => ({
  items: [],
  total: 0,
  page: 1,
  size: 20,
  loading: false,
  actionLoading: false,
  error: null,
  selectedDetail: null,

  fetchRequests: async (params = {}) => {
    set({ loading: true, error: null });
    try {
      const q = new URLSearchParams();
      if (params.page) q.set("page", String(params.page));
      if (params.size) q.set("size", String(params.size));
      if (params.status && params.status !== "ALL") {
        const queryStatus = params.status === "APPROVED" ? "DONE" : params.status;
        q.set("status", queryStatus);
      }
      if (params.category && params.category !== "ALL") q.set("category", params.category);
      if (params.countryCode) q.set("countryCode", params.countryCode);
      if (params.search) q.set("search", params.search);

      const res = (await apiFetch(`/api/v1/admin/masterdata/requests?${q.toString()}`)) as {
        records?: MasterDataRequest[];
        total?: number;
        current?: number;
        size?: number;
      };

      const records = res?.records || (Array.isArray(res) ? res : []);
      const total = res?.total ?? records.length;
      set({
        items: records,
        total,
        page: params.page || 1,
        size: params.size || 20,
        loading: false,
      });
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to load requests";
      set({ error: msg, loading: false });
    }
  },

  fetchDetail: async (id: string) => {
    set({ actionLoading: true, error: null });
    try {
      const detail = (await apiFetch(`/api/v1/admin/masterdata/requests/${id}`)) as MasterDataRequestDetail;
      set({ selectedDetail: detail, actionLoading: false });
      return detail;
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to load request detail";
      set({ error: msg, actionLoading: false });
      throw err;
    }
  },

  approveRequest: async (id: string, notes?: string) => {
    set({ actionLoading: true, error: null });
    try {
      const updated = (await apiFetch(`/api/v1/admin/masterdata/requests/${id}/approve`, {
        method: "POST",
        body: { reviewNotes: notes },
      })) as MasterDataRequestDetail;
      set({ selectedDetail: updated, actionLoading: false });
      await get().fetchRequests({ page: get().page, size: get().size });
      return updated;
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to approve request";
      set({ error: msg, actionLoading: false });
      throw err;
    }
  },

  rejectRequest: async (id: string, reason: string, notes?: string) => {
    set({ actionLoading: true, error: null });
    try {
      const updated = (await apiFetch(`/api/v1/admin/masterdata/requests/${id}/reject`, {
        method: "POST",
        body: { rejectionReason: reason, reviewNotes: notes },
      })) as MasterDataRequestDetail;
      set({ selectedDetail: updated, actionLoading: false });
      await get().fetchRequests({ page: get().page, size: get().size });
      return updated;
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to reject request";
      set({ error: msg, actionLoading: false });
      throw err;
    }
  },

  addAlias: async (id: string, existingMerchantId: number, notes?: string) => {
    set({ actionLoading: true, error: null });
    try {
      const updated = (await apiFetch(`/api/v1/admin/masterdata/requests/${id}/alias`, {
        method: "POST",
        body: { existingMerchantId, reviewNotes: notes },
      })) as MasterDataRequestDetail;
      set({ selectedDetail: updated, actionLoading: false });
      await get().fetchRequests({ page: get().page, size: get().size });
      return updated;
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to map merchant alias";
      set({ error: msg, actionLoading: false });
      throw err;
    }
  },

  retryIntent: async (intentId: string, institutionId?: number) => {
    set({ actionLoading: true, error: null });
    try {
      const q = institutionId ? `?institutionId=${institutionId}` : "";
      const success = (await apiFetch(`/api/v1/admin/masterdata/requests/intents/${intentId}/retry${q}`, {
        method: "POST",
      })) as boolean;
      if (get().selectedDetail) {
        await get().fetchDetail(get().selectedDetail!.id);
      }
      set({ actionLoading: false });
      return success;
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Failed to retry intent";
      set({ error: msg, actionLoading: false });
      throw err;
    }
  },

  clearSelected: () => set({ selectedDetail: null }),
}));
