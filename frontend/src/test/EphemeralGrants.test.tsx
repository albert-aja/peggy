import React from "react";
import { describe, it, expect, vi, beforeEach } from "vitest";
import { render, screen, fireEvent, waitFor } from "@testing-library/react";
import { EphemeralGrants } from "../pages/EphemeralGrants";
import { ToastProvider } from "../components/Toast";

// Mock apiClient
vi.mock("../lib/apiClient", () => ({
  apiFetch: vi.fn().mockImplementation((url: string, opts?: any) => {
    if (url === "/api/auth/ephemeral-grants" && !opts) {
      return Promise.resolve([
        {
          id: 1,
          grantType: "CAPABILITY",
          granteeUsername: "auditor_lead",
          capabilityCode: "reports:export",
          status: "ACTIVE",
          ttlSeconds: 7200,
          startsAt: new Date().toISOString(),
          expiresAt: new Date(Date.now() + 7200 * 1000).toISOString(),
          justification: "Q3 External Financial Audit Review Window",
          grantedBy: "admin",
          remainingSeconds: 7200,
          isExpired: false,
        },
        {
          id: 2,
          grantType: "ROLE_DELEGATION",
          granteeUsername: "ops_junior",
          roleName: "FINANCE_AUDITOR",
          status: "EXPIRED",
          ttlSeconds: 3600,
          startsAt: new Date(Date.now() - 7200 * 1000).toISOString(),
          expiresAt: new Date(Date.now() - 3600 * 1000).toISOString(),
          justification: "Shift coverage for senior auditor",
          grantedBy: "admin",
          remainingSeconds: 0,
          isExpired: true,
        },
      ]);
    }
    if (url === "/api/auth/ephemeral-grants/stats") {
      return Promise.resolve({
        totalCount: 2,
        activeCount: 1,
        expiringSoonCount: 0,
        expiredCount: 1,
        revokedCount: 0,
        capabilityGrantsCount: 1,
        roleDelegationsCount: 1,
      });
    }
    if (url === "/api/auth/capabilities") {
      return Promise.resolve([
        { id: 1, code: "reports:export", resource: "reports", action: "export" },
        { id: 2, code: "data_quality:reconcile", resource: "data_quality", action: "reconcile" },
      ]);
    }
    if (url === "/api/auth/role-templates") {
      return Promise.resolve([
        { id: 1, name: "FINANCE_AUDITOR", description: "Auditor role" },
        { id: 2, name: "OPERATIONS_MODERATOR", description: "Moderator role" },
      ]);
    }
    if (url === "/api/auth/ephemeral-grants" && opts?.method === "POST") {
      return Promise.resolve({ id: 3, ...opts.body, status: "ACTIVE" });
    }
    if (url.includes("/revoke") && opts?.method === "POST") {
      return Promise.resolve({ ok: true });
    }
    if (url.includes("/reap") && opts?.method === "POST") {
      return Promise.resolve({ reapedCount: 0, message: "All active grants are within TTL" });
    }
    return Promise.resolve({});
  }),
}));

describe("EphemeralGrants Component", () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  it("renders page header and stats metrics", async () => {
    render(
      <ToastProvider>
        <EphemeralGrants />
      </ToastProvider>
    );

    await waitFor(() => {
      expect(
        screen.getByText("Temporal Role Delegation & Ephemeral Grants")
      ).toBeInTheDocument();
    });

    expect(screen.getByText("Active Ephemeral Grants")).toBeInTheDocument();
    expect(screen.getByText("auditor_lead")).toBeInTheDocument();
    expect(screen.getAllByText("reports:export").length).toBeGreaterThan(0);
  });

  it("allows opening creation modal and filling elevation details", async () => {
    render(
      <ToastProvider>
        <EphemeralGrants />
      </ToastProvider>
    );

    await waitFor(() => {
      expect(screen.getByText("New Ephemeral Grant")).toBeInTheDocument();
    });

    const newBtn = screen.getByText("New Ephemeral Grant");
    fireEvent.click(newBtn);

    expect(
      screen.getByText("Elevate Ephemeral Privilege / Role Delegation")
    ).toBeInTheDocument();
    expect(screen.getByText("Elevation Modality")).toBeInTheDocument();
  });

  it("allows clicking early revoke button to open confirmation modal", async () => {
    render(
      <ToastProvider>
        <EphemeralGrants />
      </ToastProvider>
    );

    await waitFor(() => {
      expect(screen.getByText("auditor_lead")).toBeInTheDocument();
    });

    const revokeBtn = screen.getByTitle("Revoke privilege immediately");
    fireEvent.click(revokeBtn);

    expect(
      screen.getByText("Revoke Ephemeral Privilege Early")
    ).toBeInTheDocument();
    expect(
      screen.getByText("Mandatory Revocation Reason")
    ).toBeInTheDocument();
  });
});
