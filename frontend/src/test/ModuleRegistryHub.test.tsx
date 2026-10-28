import React from "react";
import { describe, it, expect, vi, beforeEach } from "vitest";
import { render, screen, fireEvent, waitFor } from "@testing-library/react";
import { ModuleRegistryHub } from "../pages/ModuleRegistryHub";
import { ToastProvider } from "../components/Toast";

// Mock apiClient
vi.mock("../lib/apiClient", () => ({
  apiFetch: vi.fn().mockImplementation((url: string) => {
    if (url === "/api/v1/admin/modules") {
      return Promise.resolve([
        {
          id: 1,
          idKey: "money_management",
          name: "Money Management Core",
          description: "Essential ledger management and budgets.",
          category: "CORE_FINANCE",
          isCore: true,
          defaultEnabled: true,
          available: true,
          targetAudience: "ALL",
          minAppVersion: "1.0.0",
          clientPlatforms: "ALL",
          dependencies: [],
          estimatedSizeMb: 0.0,
        },
        {
          id: 2,
          idKey: "financial_news",
          name: "Financial News & Macro Pulse",
          description: "Curated macroeconomic insights.",
          category: "INTELLIGENCE",
          isCore: false,
          defaultEnabled: false,
          available: true,
          targetAudience: "ALL",
          minAppVersion: "1.0.0",
          clientPlatforms: "ALL",
          dependencies: [],
          estimatedSizeMb: 1.2,
        },
        {
          id: 5,
          idKey: "aquascape",
          name: "Virtual Aquascape Simulation",
          description: "Aquarium simulation and creature progression.",
          category: "GAMIFICATION",
          isCore: false,
          defaultEnabled: false,
          available: true,
          targetAudience: "ALL",
          minAppVersion: "1.0.0",
          clientPlatforms: "ALL",
          dependencies: [],
          estimatedSizeMb: 18.5,
        },
      ]);
    }
    return Promise.resolve({ ok: true });
  }),
}));

describe("ModuleRegistryHub Admin View", () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  it("renders page header, KPI statistics, and module list", async () => {
    render(
      <ToastProvider>
        <ModuleRegistryHub />
      </ToastProvider>
    );

    expect(screen.getByText("Modular Feature Registry")).toBeInTheDocument();

    await waitFor(() => {
      expect(screen.getByText("Money Management Core")).toBeInTheDocument();
      expect(screen.getByText("Financial News & Macro Pulse")).toBeInTheDocument();
      expect(screen.getByText("Virtual Aquascape Simulation")).toBeInTheDocument();
    });

    // Check Core Invariant badge
    expect(screen.getByText("CORE INVARIANT")).toBeInTheDocument();
    expect(screen.getByText("Always Active")).toBeInTheDocument();
  });

  it("filters module table by search term", async () => {
    render(
      <ToastProvider>
        <ModuleRegistryHub />
      </ToastProvider>
    );

    await waitFor(() => {
      expect(screen.getByText("Virtual Aquascape Simulation")).toBeInTheDocument();
    });

    const searchInput = screen.getByPlaceholderText(/Search modules by key/i);
    fireEvent.change(searchInput, { target: { value: "aquascape" } });

    expect(screen.getByText("Virtual Aquascape Simulation")).toBeInTheDocument();
    expect(screen.queryByText("Financial News & Macro Pulse")).not.toBeInTheDocument();
  });

  it("opens confirmation modal when clicking toggle on an optional module", async () => {
    render(
      <ToastProvider>
        <ModuleRegistryHub />
      </ToastProvider>
    );

    await waitFor(() => {
      expect(screen.getByText("Financial News & Macro Pulse")).toBeInTheDocument();
    });

    // Find available button for optional module
    const availableButtons = screen.getAllByRole("button", { name: /Available/i });
    expect(availableButtons.length).toBeGreaterThan(0);

    fireEvent.click(availableButtons[0]);

    // Modal should appear
    await waitFor(() => {
      expect(screen.getByText(/Restrict Financial News & Macro Pulse\?/i)).toBeInTheDocument();
    });
  });
});
