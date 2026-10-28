import { act, fireEvent, render, screen, within } from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { DataTable, type Column } from "../components/DataTable";
import { VirtualDataTable } from "../components/VirtualDataTable";
import * as clipboard from "../lib/clipboard";

vi.mock("react-i18next", () => ({
  useTranslation: () => ({
    t: (key: string, options?: { defaultValue?: string }) => options?.defaultValue ?? key,
  }),
}));

const scrollToIndex = vi.fn();
vi.mock("@tanstack/react-virtual", () => ({
  useVirtualizer: () => ({
    getVirtualItems: () => [{ key: 0, index: 0, start: 0, end: 44, size: 44 }],
    getTotalSize: () => 44,
    scrollToIndex,
    measureElement: vi.fn(),
  }),
}));

type Row = { id: string; email: string };
const data: Row[] = Array.from({ length: 12 }, (_, index) => ({
  id: `full-record-uuid-${index + 1}`,
  email: `user${index + 1}@example.com`,
}));
const columns: Column<Row>[] = [
  { key: "email", label: "Email", copyable: { mask: true } },
  { key: "id", label: "ID", copyable: true },
];

afterEach(() => {
  vi.restoreAllMocks();
  window.history.replaceState(null, "", "/");
});

describe("table clipboard integration", () => {
  it("copies only current page IDs, not first copyable column", async () => {
    const copy = vi.spyOn(clipboard, "copyText").mockResolvedValue(true);
    render(<DataTable columns={columns} data={data} />);
    await act(async () => fireEvent.click(screen.getByRole("button", { name: "Copy all 10 ID" })));
    expect(copy).toHaveBeenLastCalledWith(data.slice(0, 10).map(row => row.id).join("\n"));
    fireEvent.click(screen.getByTitle("common.nextPage"));
    await act(async () => fireEvent.click(screen.getByRole("button", { name: "Copy all 2 ID" })));
    expect(copy).toHaveBeenLastCalledWith(data.slice(10).map(row => row.id).join("\n"));
  });

  it("copies focused row ID with Alt+Shift+C, not email; ignores text-field shortcuts", async () => {
    const copy = vi.spyOn(clipboard, "copyText").mockResolvedValue(true);
    render(<DataTable columns={columns} data={data.slice(0, 1)} />);
    const row = screen.getAllByRole("row")[1];
    row.focus();
    await act(async () => fireEvent.keyDown(row, { key: "C", altKey: true, shiftKey: true }));
    expect(copy).toHaveBeenCalledTimes(1);
    expect(copy).toHaveBeenCalledWith(data[0].id);
    copy.mockClear();
    fireEvent.keyDown(row, { key: "c", ctrlKey: true });
    fireEvent.keyDown(within(row).getByRole("button", { name: "Copy ID" }),
      { key: "C", altKey: true, shiftKey: true });
    expect(copy).not.toHaveBeenCalled();
  });

  it("allows explicit copy-all disable", () => {
    render(<DataTable columns={columns} data={data} showCopyAll={false} />);
    expect(screen.queryByRole("button", { name: /Copy all/ })).not.toBeInTheDocument();
  });

  it("opens correct page and highlights linked record", () => {
    window.history.replaceState(null, "", "/?id=full-record-uuid-12#/users");
    render(<DataTable columns={columns} data={data} />);
    expect(screen.queryByTitle(data[0].id)).not.toBeInTheDocument();
    expect(screen.getByTitle(data[11].id).closest("tr")).toHaveClass("bg-primary/10");
  });

  it("virtual copy-all covers filtered dataset beyond mounted rows and isolates row click", async () => {
    const copy = vi.spyOn(clipboard, "copyText").mockResolvedValue(true);
    const onRowClick = vi.fn();
    render(<VirtualDataTable columns={columns} data={data} onRowClick={onRowClick} />);
    await act(async () => fireEvent.click(screen.getByRole("button", { name: "Copy all 12 ID" })));
    expect(copy).toHaveBeenLastCalledWith(data.map(row => row.id).join("\n"));
    await act(async () => fireEvent.click(screen.getByRole("button", { name: "Copy ID" })));
    expect(copy).toHaveBeenLastCalledWith(data[0].id);
    expect(onRowClick).not.toHaveBeenCalled();
    const row = screen.getByTitle(data[0].id).closest("tr")!;
    await act(async () => fireEvent.keyDown(row, { key: "c", altKey: true, shiftKey: true }));
    expect(copy).toHaveBeenLastCalledWith(data[0].id);
    expect(onRowClick).not.toHaveBeenCalled();
  });

  it("virtual table scrolls to linked record", () => {
    window.history.replaceState(null, "", "/?id=full-record-uuid-12#/users");
    render(<VirtualDataTable columns={columns} data={data} />);
    expect(scrollToIndex).toHaveBeenCalledWith(11, { align: "center" });
  });
});
