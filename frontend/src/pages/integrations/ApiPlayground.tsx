import React, { useEffect, useState } from "react";
import {
  useIntegrationPlaygroundStore,
  type Integration,
  type IntegrationEndpoint,
  type IntegrationParam,
} from "../../stores/integrationPlaygroundStore";
import { Button } from "../../components/Button";
import { Modal } from "../../components/Modal";
import { Input } from "../../components/Input";
import { ConfirmDialog } from "../../components/ConfirmDialog";
import {
  Plus,
  Trash2,
  ChevronDown,
  ChevronRight,
  Send,
  Loader,
  AlertCircle,
  Globe,
  Settings2,
} from "lucide-react";

// ── Method colours ────────────────────────────────────────
const METHOD_COLOR: Record<string, string> = {
  GET: "text-green-500",
  POST: "text-blue-500",
  PUT: "text-yellow-500",
  PATCH: "text-orange-500",
  DELETE: "text-red-500",
};
const METHOD_BG: Record<string, string> = {
  GET: "bg-green-100 dark:bg-green-900/40 text-green-700 dark:text-green-300",
  POST: "bg-blue-100 dark:bg-blue-900/40 text-blue-700 dark:text-blue-300",
  PUT: "bg-yellow-100 dark:bg-yellow-900/40 text-yellow-700 dark:text-yellow-300",
  PATCH:
    "bg-orange-100 dark:bg-orange-900/40 text-orange-700 dark:text-orange-300",
  DELETE: "bg-red-100 dark:bg-red-900/40 text-red-700 dark:text-red-300",
};
const METHODS = ["GET", "POST", "PUT", "PATCH", "DELETE"];

function MethodBadge({ method, small }: { method: string; small?: boolean }) {
  const cls = METHOD_BG[method.toUpperCase()] ?? "bg-muted text-foreground";
  return (
    <span
      className={`font-mono font-semibold rounded ${small ? "text-[10px] px-1 py-0.5" : "text-xs px-2 py-0.5"} ${cls}`}
    >
      {method.toUpperCase()}
    </span>
  );
}

function StatusBadge({ status }: { status?: number }) {
  if (!status) return null;
  const cls =
    status < 300
      ? "text-green-600 dark:text-green-400"
      : status < 400
        ? "text-yellow-600 dark:text-yellow-400"
        : "text-red-600 dark:text-red-400";
  const label =
    status < 300
      ? `${status} OK`
      : status < 400
        ? `${status} Redirect`
        : `${status} Error`;
  return <span className={`font-semibold text-sm ${cls}`}>{label}</span>;
}

// ── Form types ────────────────────────────────────────────
interface IntegrationFormData {
  name: string;
  base_url: string;
  auth_type: string;
  auth_value: string;
  auth_param_name: string;
  auth_position: string;
}
const emptyIntegration: IntegrationFormData = {
  name: "",
  base_url: "",
  auth_type: "none",
  auth_value: "",
  auth_param_name: "",
  auth_position: "header",
};

interface EndpointFormData {
  name: string;
  path: string;
  method: string;
  query_template: string;
  body_template: string;
}
const emptyEndpoint: EndpointFormData = {
  name: "",
  path: "",
  method: "GET",
  query_template: "",
  body_template: "",
};

type ActiveTab = "params" | "auth" | "headers" | "body";
type ResponseTab = "pretty" | "raw" | "headers";

// ── Main component ────────────────────────────────────────
export function ApiPlayground() {
  const {
    integrations,
    selectedIntegration,
    endpoints,
    selectedEndpoint,
    params,
    headers,
    loading,
    executing,
    error,
    lastResult,
    fetchIntegrations,
    createIntegration,
    updateIntegration,
    deleteIntegration,
    selectIntegration,
    createEndpoint,
    updateEndpoint,
    deleteEndpoint,
    selectEndpoint,
    createParam,
    deleteParam,
    createHeader,
    deleteHeader,
    executeEndpoint,
  } = useIntegrationPlaygroundStore();

  // Collection sidebar expand state
  const [expanded, setExpanded] = useState<Record<string, boolean>>({});

  // Request / response tabs
  const [activeTab, setActiveTab] = useState<ActiveTab>("params");
  const [responseTab, setResponseTab] = useState<ResponseTab>("pretty");

  // Param input values
  const [paramValues, setParamValues] = useState<Record<string, string>>({});

  // Elapsed time
  const [elapsedMs, setElapsedMs] = useState<number | null>(null);

  // Inline editable templates
  const [bodyDraft, setBodyDraft] = useState("");
  const [queryDraft, setQueryDraft] = useState("");
  const [pathDraft, setPathDraft] = useState("");
  const [templateSaving, setTemplateSaving] = useState(false);
  const [templateErr, setTemplateErr] = useState("");

  // Integration modal
  const [integrationModal, setIntegrationModal] = useState(false);
  const [editingIntegration, setEditingIntegration] =
    useState<Integration | null>(null);
  const [integrationForm, setIntegrationForm] =
    useState<IntegrationFormData>(emptyIntegration);
  const [integrationSaving, setIntegrationSaving] = useState(false);
  const [integrationErr, setIntegrationErr] = useState("");

  // Endpoint modal
  const [endpointModal, setEndpointModal] = useState(false);
  const [editingEndpoint, setEditingEndpoint] =
    useState<IntegrationEndpoint | null>(null);
  const [endpointForm, setEndpointForm] =
    useState<EndpointFormData>(emptyEndpoint);
  const [endpointSaving, setEndpointSaving] = useState(false);
  const [endpointErr, setEndpointErr] = useState("");

  // Param modal
  const [paramModal, setParamModal] = useState(false);
  const [paramForm, setParamForm] = useState({
    key: "",
    label: "",
    type: "string",
    required: false,
    position: "query",
    default_value: "",
  });
  const [paramSaving, setParamSaving] = useState(false);

  // Confirm deletes
  const [confirmDelInt, setConfirmDelInt] = useState<string | null>(null);
  const [confirmDelEp, setConfirmDelEp] = useState<string | null>(null);
  const [confirmDelParam, setConfirmDelParam] = useState<string | null>(null);
  const [confirmDelHeader, setConfirmDelHeader] = useState<string | null>(null);

  // New header form
  const [newHeaderKey, setNewHeaderKey] = useState("");
  const [newHeaderValue, setNewHeaderValue] = useState("");
  const [headerSaving, setHeaderSaving] = useState(false);

  useEffect(() => {
    fetchIntegrations();
  }, []); // eslint-disable-line

  // Sync param input defaults when endpoint/params change
  useEffect(() => {
    const d: Record<string, string> = {};
    params.forEach((p: IntegrationParam) => {
      d[p.key] = p.default_value ?? "";
    });
    setParamValues(d);
  }, [params]);

  // ── helpers ──────────────────────────────────────────────
  const toggleExpand = (id: string) =>
    setExpanded((e) => ({ ...e, [id]: !e[id] }));

  const handleSelectEndpoint = (ep: IntegrationEndpoint) => {
    selectEndpoint(ep);
    setActiveTab("params");
    setElapsedMs(null);
    setPathDraft(ep.path);
    setBodyDraft(
      ep.body_template ? JSON.stringify(ep.body_template, null, 2) : "",
    );
    setQueryDraft(
      ep.query_template ? JSON.stringify(ep.query_template, null, 2) : "",
    );
    setTemplateErr("");
  };

  // Save template on blur
  const saveTemplate = async (field: "body" | "query", raw: string) => {
    if (!selectedEndpoint || !selectedIntegration) return;
    setTemplateErr("");
    let parsed: object | undefined;
    if (raw.trim()) {
      try {
        parsed = JSON.parse(raw);
      } catch {
        setTemplateErr(`Invalid JSON in ${field} template`);
        return;
      }
    }
    setTemplateSaving(true);
    try {
      await updateEndpoint(selectedEndpoint.id, {
        ...selectedEndpoint,
        integration_id: selectedIntegration.id,
        body_template:
          field === "body"
            ? (parsed as Record<string, unknown> | undefined)
            : selectedEndpoint.body_template,
        query_template:
          field === "query"
            ? (parsed as Record<string, unknown> | undefined)
            : selectedEndpoint.query_template,
      });
    } catch (e) {
      setTemplateErr((e as Error).message);
    } finally {
      setTemplateSaving(false);
    }
  };

  // ── execute ───────────────────────────────────────────────
  const handleSend = async () => {
    if (!selectedEndpoint) return;
    setElapsedMs(null);
    const start = Date.now();
    const coerced: Record<string, unknown> = {};
    params.forEach((p: IntegrationParam) => {
      const raw = paramValues[p.key] ?? "";
      coerced[p.key] =
        p.type === "number"
          ? Number(raw)
          : p.type === "boolean"
            ? raw === "true"
            : raw;
    });
    try {
      await executeEndpoint(selectedEndpoint.id, coerced);
    } catch (_) {
      /* store handles error state */
    }
    setElapsedMs(Date.now() - start);
  };

  // ── Integration modal ─────────────────────────────────────
  const openAddIntegration = () => {
    setEditingIntegration(null);
    setIntegrationForm(emptyIntegration);
    setIntegrationErr("");
    setIntegrationModal(true);
  };
  const openEditIntegration = (i: Integration, e: React.MouseEvent) => {
    e.stopPropagation();
    setEditingIntegration(i);
    setIntegrationForm({
      name: i.name,
      base_url: i.base_url,
      auth_type: i.auth_type ?? "none",
      auth_value: i.auth_value ?? "",
      auth_param_name: i.auth_param_name ?? "",
      auth_position: i.auth_position ?? "header",
    });
    setIntegrationErr("");
    setIntegrationModal(true);
  };
  const submitIntegration = async () => {
    setIntegrationSaving(true);
    setIntegrationErr("");
    try {
      const payload = {
        name: integrationForm.name,
        base_url: integrationForm.base_url,
        auth_type: integrationForm.auth_type || undefined,
        auth_value: integrationForm.auth_value || undefined,
        auth_param_name: integrationForm.auth_param_name || undefined,
        auth_position: integrationForm.auth_position || undefined,
      };
      editingIntegration
        ? await updateIntegration(editingIntegration.id, payload)
        : await createIntegration(payload);
      setIntegrationModal(false);
    } catch (err) {
      setIntegrationErr((err as Error).message);
    } finally {
      setIntegrationSaving(false);
    }
  };

  // ── Endpoint modal ────────────────────────────────────────
  const openAddEndpoint = (integrationId: string, e: React.MouseEvent) => {
    e.stopPropagation();
    setEditingEndpoint(null);
    setEndpointForm(emptyEndpoint);
    setEndpointErr("");
    const intg = integrations.find((i) => i.id === integrationId);
    if (intg) selectIntegration(intg);
    setEndpointModal(true);
  };
  const openEditEndpoint = (ep: IntegrationEndpoint, e: React.MouseEvent) => {
    e.stopPropagation();
    setEditingEndpoint(ep);
    setEndpointForm({
      name: ep.name,
      path: ep.path,
      method: ep.method,
      query_template: ep.query_template
        ? JSON.stringify(ep.query_template, null, 2)
        : "",
      body_template: ep.body_template
        ? JSON.stringify(ep.body_template, null, 2)
        : "",
    });
    setEndpointErr("");
    setEndpointModal(true);
  };
  const submitEndpoint = async () => {
    if (!selectedIntegration) return;
    setEndpointSaving(true);
    setEndpointErr("");
    try {
      let qt: object | undefined, bt: object | undefined;
      if (endpointForm.query_template.trim())
        qt = JSON.parse(endpointForm.query_template);
      if (endpointForm.body_template.trim())
        bt = JSON.parse(endpointForm.body_template);
      const payload = {
        integration_id: selectedIntegration.id,
        name: endpointForm.name,
        path: endpointForm.path,
        method: endpointForm.method,
        query_template: qt as Record<string, unknown> | undefined,
        body_template: bt as Record<string, unknown> | undefined,
        header_template: undefined,
      };
      editingEndpoint
        ? await updateEndpoint(editingEndpoint.id, payload)
        : await createEndpoint(payload);
      setEndpointModal(false);
    } catch (err) {
      setEndpointErr((err as Error).message);
    } finally {
      setEndpointSaving(false);
    }
  };

  // ── Param modal ───────────────────────────────────────────
  const submitParam = async () => {
    if (!selectedEndpoint) return;
    setParamSaving(true);
    try {
      await createParam({
        service_id: selectedEndpoint.id,
        key: paramForm.key,
        label: paramForm.label || undefined,
        type: paramForm.type,
        required: paramForm.required,
        position: paramForm.position,
        default_value: paramForm.default_value || undefined,
      });
      setParamModal(false);
      setParamForm({
        key: "",
        label: "",
        type: "string",
        required: false,
        position: "query",
        default_value: "",
      });
    } finally {
      setParamSaving(false);
    }
  };

  // ── Pretty-print response ─────────────────────────────────
  const prettyBody = (() => {
    if (!lastResult) return "";
    try {
      return JSON.stringify(lastResult.body, null, 2);
    } catch {
      return String(lastResult.body);
    }
  })();

  // ── Render ────────────────────────────────────────────────
  return (
    <div className="flex h-[calc(100vh-4rem)] bg-background border border-border rounded-lg overflow-hidden">
      {/* ══ LEFT: Collections ══ */}
      <div className="w-60 flex-shrink-0 border-r border-border flex flex-col bg-card">
        {/* Header */}
        <div className="flex items-center justify-between px-3 py-3 border-b border-border">
          <span className="text-xs font-semibold uppercase tracking-widest text-muted-foreground">
            Collections
          </span>
          <button
            onClick={openAddIntegration}
            title="New Integration"
            className="text-muted-foreground hover:text-foreground transition-colors"
          >
            <Plus className="w-4 h-4" />
          </button>
        </div>

        {/* Tree */}
        <div className="flex-1 overflow-y-auto py-1">
          {loading && integrations.length === 0 && (
            <p className="text-xs text-muted-foreground px-4 py-3">Loading…</p>
          )}
          {!loading && integrations.length === 0 && (
            <p className="text-xs text-muted-foreground px-4 py-3">
              No collections yet.
            </p>
          )}

          {integrations.map((intg) => {
            const isOpen = !!expanded[intg.id];
            const intgEndpoints =
              selectedIntegration?.id === intg.id ? endpoints : [];
            return (
              <div key={intg.id}>
                {/* Integration row */}
                <div
                  className={`group flex items-center gap-1.5 px-2 py-1.5 cursor-pointer hover:bg-muted/60 transition-colors ${
                    selectedIntegration?.id === intg.id && !selectedEndpoint
                      ? "bg-muted"
                      : ""
                  }`}
                  onClick={() => {
                    selectIntegration(intg);
                    setExpanded((e) => ({ ...e, [intg.id]: true }));
                  }}
                >
                  <button
                    className="shrink-0 text-muted-foreground"
                    onClick={(e) => {
                      e.stopPropagation();
                      toggleExpand(intg.id);
                    }}
                  >
                    {isOpen ? (
                      <ChevronDown className="w-3 h-3" />
                    ) : (
                      <ChevronRight className="w-3 h-3" />
                    )}
                  </button>
                  <Globe className="w-3.5 h-3.5 text-muted-foreground shrink-0" />
                  <span className="text-sm truncate flex-1 font-medium">
                    {intg.name}
                  </span>
                  {/* Hover actions */}
                  <div className="hidden group-hover:flex items-center gap-0.5 shrink-0">
                    <button
                      className="p-0.5 rounded hover:bg-muted text-muted-foreground hover:text-foreground"
                      title="Add request"
                      onClick={(e) => openAddEndpoint(intg.id, e)}
                    >
                      <Plus className="w-3 h-3" />
                    </button>
                    <button
                      className="p-0.5 rounded hover:bg-muted text-muted-foreground hover:text-foreground"
                      title="Edit integration"
                      onClick={(e) => openEditIntegration(intg, e)}
                    >
                      <Settings2 className="w-3 h-3" />
                    </button>
                    <button
                      className="p-0.5 rounded hover:bg-muted text-muted-foreground hover:text-destructive"
                      title="Delete"
                      onClick={(e) => {
                        e.stopPropagation();
                        setConfirmDelInt(intg.id);
                      }}
                    >
                      <Trash2 className="w-3 h-3" />
                    </button>
                  </div>
                </div>

                {/* Endpoint rows */}
                {isOpen && (
                  <div>
                    {intgEndpoints.map((ep) => (
                      <div
                        key={ep.id}
                        className={`group flex items-center gap-2 pl-7 pr-2 py-1.5 cursor-pointer hover:bg-muted/60 transition-colors ${
                          selectedEndpoint?.id === ep.id
                            ? "bg-muted border-l-2 border-primary"
                            : "border-l-2 border-transparent"
                        }`}
                        onClick={() => handleSelectEndpoint(ep)}
                      >
                        <MethodBadge method={ep.method} small />
                        <span className="text-sm truncate flex-1 text-muted-foreground">
                          {ep.name}
                        </span>
                        <div className="hidden group-hover:flex items-center gap-0.5 shrink-0">
                          <button
                            className="p-0.5 rounded hover:bg-muted text-muted-foreground hover:text-foreground"
                            onClick={(e) => openEditEndpoint(ep, e)}
                          >
                            <Settings2 className="w-3 h-3" />
                          </button>
                          <button
                            className="p-0.5 rounded hover:bg-muted text-muted-foreground hover:text-destructive"
                            onClick={(e) => {
                              e.stopPropagation();
                              setConfirmDelEp(ep.id);
                            }}
                          >
                            <Trash2 className="w-3 h-3" />
                          </button>
                        </div>
                      </div>
                    ))}
                    {intgEndpoints.length === 0 && (
                      <p className="pl-8 py-1.5 text-xs text-muted-foreground">
                        No requests yet
                      </p>
                    )}
                  </div>
                )}
              </div>
            );
          })}
        </div>
      </div>

      {/* ══ RIGHT: Request + Response ══ */}
      <div className="flex-1 flex flex-col min-w-0">
        {!selectedEndpoint ? (
          /* Empty state */
          <div className="flex-1 flex flex-col items-center justify-center gap-4 text-muted-foreground">
            <Globe className="w-14 h-14 opacity-20" />
            <p className="text-lg font-medium">Select a request</p>
            <p className="text-sm text-center">
              Pick a collection and request from the left panel,
              <br />
              or create a new integration.
            </p>
            <Button onClick={openAddIntegration}>
              <Plus className="w-4 h-4 mr-2" /> New Integration
            </Button>
          </div>
        ) : (
          <>
            {/* Request name bar */}
            <div className="flex items-center gap-2 px-4 py-2 border-b border-border bg-card shrink-0">
              <span className="text-sm font-semibold truncate">
                {selectedEndpoint.name}
              </span>
              <span className="text-xs text-muted-foreground truncate">
                {selectedIntegration?.name}
              </span>
            </div>

            {/* URL bar */}
            <div className="flex items-center gap-2 px-4 py-3 border-b border-border shrink-0">
              {/* Method selector */}
              <div className="relative shrink-0">
                <select
                  className={`appearance-none font-mono font-bold text-sm bg-muted border border-border rounded-md pl-3 pr-7 py-2 focus:outline-none focus:ring-2 focus:ring-ring cursor-pointer ${
                    METHOD_COLOR[selectedEndpoint.method.toUpperCase()] ?? ""
                  }`}
                  value={selectedEndpoint.method}
                  onChange={(e) =>
                    updateEndpoint(selectedEndpoint.id, {
                      ...selectedEndpoint,
                      method: e.target.value,
                    })
                  }
                >
                  {METHODS.map((m) => (
                    <option key={m}>{m}</option>
                  ))}
                </select>
                <ChevronDown className="pointer-events-none absolute right-2 top-1/2 -translate-y-1/2 w-3 h-3 text-muted-foreground" />
              </div>

              {/* URL input */}
              <div className="flex-1 flex items-center border border-border rounded-md bg-muted overflow-hidden focus-within:ring-2 focus-within:ring-ring min-w-0">
                {selectedIntegration && (
                  <span className="pl-3 text-sm font-mono text-foreground/40 whitespace-nowrap shrink-0 select-none">
                    {selectedIntegration.base_url.replace(/\/$/, "")}
                  </span>
                )}
                <input
                  className="flex-1 px-3 py-2 text-sm font-mono bg-transparent outline-none text-foreground placeholder:text-muted-foreground"
                  value={pathDraft}
                  placeholder="/path/to/endpoint"
                  onChange={(e) => setPathDraft(e.target.value)}
                  onBlur={async () => {
                    if (
                      selectedEndpoint &&
                      pathDraft !== selectedEndpoint.path
                    ) {
                      await updateEndpoint(selectedEndpoint.id, {
                        ...selectedEndpoint,
                        path: pathDraft,
                      });
                    }
                  }}
                  onKeyDown={(e) => {
                    if (e.key === "Enter")
                      (e.target as HTMLInputElement).blur();
                  }}
                />
                {selectedEndpoint &&
                  (() => {
                    const qp = params
                      .filter(
                        (p) =>
                          p.position === "query" &&
                          (paramValues[p.key] || p.default_value),
                      )
                      .map(
                        (p) =>
                          `${p.key}=${encodeURIComponent(paramValues[p.key] ?? p.default_value ?? "")}`,
                      );
                    return qp.length ? (
                      <span className="pr-3 text-muted-foreground text-sm font-mono whitespace-nowrap shrink-0">
                        ?{qp.join("&")}
                      </span>
                    ) : null;
                  })()}
              </div>

              {/* Send */}
              <Button
                onClick={handleSend}
                disabled={executing}
                className="shrink-0 px-6"
              >
                {executing ? (
                  <Loader className="w-4 h-4 animate-spin" />
                ) : (
                  <>
                    <Send className="w-4 h-4 mr-2" />
                    Send
                  </>
                )}
              </Button>
            </div>

            {/* Tabs */}
            <div className="flex items-center border-b border-border px-4 bg-card shrink-0">
              {(["params", "auth", "headers", "body"] as ActiveTab[]).map(
                (tab) => {
                  const badge =
                    tab === "params" && params.length > 0
                      ? params.length
                      : null;
                  return (
                    <button
                      key={tab}
                      onClick={() => setActiveTab(tab)}
                      className={`px-4 py-2.5 text-sm capitalize border-b-2 transition-colors ${
                        activeTab === tab
                          ? "border-primary text-foreground font-medium"
                          : "border-transparent text-muted-foreground hover:text-foreground"
                      }`}
                    >
                      {tab}
                      {badge !== null && (
                        <span className="ml-1.5 text-xs bg-muted rounded-full px-1.5 py-0.5">
                          {badge}
                        </span>
                      )}
                    </button>
                  );
                },
              )}
            </div>

            {/* Tab content — scrollable, capped height */}
            <div
              className="overflow-y-auto shrink-0"
              style={{ maxHeight: 240 }}
            >
              {/* Params tab */}
              {activeTab === "params" && (
                <div className="p-4">
                  {params.length > 0 && (
                    <div className="grid grid-cols-[1fr_1fr_80px_32px] gap-2 mb-2">
                      <span className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
                        Key
                      </span>
                      <span className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
                        Value
                      </span>
                      <span className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
                        Position
                      </span>
                      <span />
                    </div>
                  )}
                  {params.length === 0 && (
                    <p className="text-sm text-muted-foreground mb-3">
                      No parameters defined.
                    </p>
                  )}
                  {params.map((p) => (
                    <div
                      key={p.id}
                      className="grid grid-cols-[1fr_1fr_80px_32px] gap-2 mb-2 items-center"
                    >
                      <div className="flex items-center gap-1 min-w-0">
                        <span className="text-sm font-mono truncate">
                          {p.key}
                        </span>
                        {p.required && (
                          <span className="text-destructive text-xs shrink-0">
                            *
                          </span>
                        )}
                      </div>
                      <Input
                        value={paramValues[p.key] ?? ""}
                        placeholder={p.default_value ?? `Enter ${p.key}`}
                        className="h-8 text-sm font-mono"
                        onChange={(e) =>
                          setParamValues((v) => ({
                            ...v,
                            [p.key]: e.target.value,
                          }))
                        }
                      />
                      <span className="text-xs text-muted-foreground font-mono bg-muted rounded px-2 py-1 text-center truncate">
                        {p.position}
                      </span>
                      <button
                        className="p-1 rounded hover:bg-destructive/10 text-muted-foreground hover:text-destructive transition-colors"
                        onClick={() => setConfirmDelParam(p.id)}
                      >
                        <Trash2 className="w-3.5 h-3.5" />
                      </button>
                    </div>
                  ))}
                  <button
                    className="mt-1 flex items-center gap-1.5 text-xs text-muted-foreground hover:text-foreground transition-colors"
                    onClick={() => setParamModal(true)}
                  >
                    <Plus className="w-3.5 h-3.5" /> Add Parameter
                  </button>

                  {/* Query template */}
                  <div className="mt-4 pt-4 border-t border-border space-y-1">
                    <div className="flex items-center justify-between">
                      <span className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
                        Query Template
                        <span className="ml-1 font-normal normal-case">
                          (JSON with {"{{key}}"} placeholders)
                        </span>
                      </span>
                      {templateSaving && (
                        <span className="text-xs text-muted-foreground">
                          Saving…
                        </span>
                      )}
                    </div>
                    {templateErr && (
                      <p className="text-xs text-destructive flex items-center gap-1">
                        <AlertCircle className="w-3.5 h-3.5 shrink-0" />
                        {templateErr}
                      </p>
                    )}
                    <textarea
                      className="w-full border border-input bg-background rounded-md px-3 py-2 text-sm font-mono h-24 resize-none ring-offset-background focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
                      value={queryDraft}
                      placeholder='{"base": "{{from}}", "symbols": "{{to}}"}'
                      onChange={(e) => setQueryDraft(e.target.value)}
                      onBlur={() => saveTemplate("query", queryDraft)}
                    />
                  </div>
                </div>
              )}

              {/* Auth tab */}
              {activeTab === "auth" && (
                <div className="p-4 space-y-3">
                  <div className="flex items-center gap-4">
                    <span className="text-sm font-medium w-28 shrink-0">
                      Auth Type
                    </span>
                    <select
                      className="border border-input bg-background rounded-md px-3 py-1.5 text-sm focus:outline-none focus:ring-2 focus:ring-ring"
                      value={selectedIntegration?.auth_type ?? "none"}
                      onChange={(e) => {
                        if (!selectedIntegration) return;
                        updateIntegration(selectedIntegration.id, {
                          ...selectedIntegration,
                          auth_type: e.target.value,
                        });
                      }}
                    >
                      <option value="none">No Auth</option>
                      <option value="bearer">Bearer Token</option>
                      <option value="api_key">API Key</option>
                    </select>
                  </div>
                  {selectedIntegration?.auth_type &&
                    selectedIntegration.auth_type !== "none" && (
                      <div className="flex items-center gap-4">
                        <span className="text-sm font-medium w-28 shrink-0">
                          Token / Key
                        </span>
                        <Input
                          className="h-8 text-sm font-mono max-w-xs"
                          value={selectedIntegration.auth_value ?? ""}
                          placeholder="your-secret-value"
                          onChange={(e) => {
                            if (!selectedIntegration) return;
                            updateIntegration(selectedIntegration.id, {
                              ...selectedIntegration,
                              auth_value: e.target.value,
                            });
                          }}
                        />
                      </div>
                    )}
                  {selectedIntegration?.auth_type === "api_key" && (
                    <>
                      <div className="flex items-center gap-4">
                        <span className="text-sm font-medium w-28 shrink-0">
                          Key Name
                        </span>
                        <Input
                          className="h-8 text-sm font-mono max-w-xs"
                          value={selectedIntegration.auth_param_name ?? ""}
                          placeholder="X-Api-Key"
                          onChange={(e) => {
                            if (!selectedIntegration) return;
                            updateIntegration(selectedIntegration.id, {
                              ...selectedIntegration,
                              auth_param_name: e.target.value,
                            });
                          }}
                        />
                      </div>
                      <div className="flex items-center gap-4">
                        <span className="text-sm font-medium w-28 shrink-0">
                          Add To
                        </span>
                        <select
                          className="border border-input bg-background rounded-md px-3 py-1.5 text-sm focus:outline-none focus:ring-2 focus:ring-ring"
                          value={selectedIntegration.auth_position ?? "header"}
                          onChange={(e) => {
                            if (!selectedIntegration) return;
                            updateIntegration(selectedIntegration.id, {
                              ...selectedIntegration,
                              auth_position: e.target.value,
                            });
                          }}
                        >
                          <option value="header">Header</option>
                          <option value="query">Query Param</option>
                        </select>
                      </div>
                    </>
                  )}
                  {(!selectedIntegration?.auth_type ||
                    selectedIntegration.auth_type === "none") && (
                    <p className="text-sm text-muted-foreground">
                      This request does not use any auth.
                    </p>
                  )}
                </div>
              )}

              {/* Headers tab */}
              {activeTab === "headers" && (
                <div className="p-4 space-y-3">
                  {/* Existing headers */}
                  {headers.length > 0 && (
                    <div className="space-y-1">
                      <div className="grid grid-cols-[1fr_1fr_32px] gap-2 mb-1">
                        <span className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
                          Key
                        </span>
                        <span className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
                          Value
                        </span>
                        <span />
                      </div>
                      {headers.map((h) => (
                        <div
                          key={h.id}
                          className="grid grid-cols-[1fr_1fr_32px] gap-2 items-center"
                        >
                          <span className="text-sm font-mono truncate">
                            {h.key}
                          </span>
                          <span className="text-sm font-mono truncate text-muted-foreground">
                            {h.value}
                          </span>
                          <button
                            className="p-1 rounded hover:bg-destructive/10 text-muted-foreground hover:text-destructive transition-colors"
                            onClick={() => setConfirmDelHeader(h.id)}
                          >
                            <Trash2 className="w-3.5 h-3.5" />
                          </button>
                        </div>
                      ))}
                    </div>
                  )}
                  {/* Add new header row */}
                  <div className="grid grid-cols-[1fr_1fr_auto] gap-2 items-end">
                    <div className="space-y-1">
                      <label className="text-xs text-muted-foreground">
                        Key
                      </label>
                      <Input
                        className="h-8 text-sm font-mono"
                        value={newHeaderKey}
                        placeholder="X-Custom-Header"
                        onChange={(e) => setNewHeaderKey(e.target.value)}
                      />
                    </div>
                    <div className="space-y-1">
                      <label className="text-xs text-muted-foreground">
                        Value
                      </label>
                      <Input
                        className="h-8 text-sm font-mono"
                        value={newHeaderValue}
                        placeholder="header-value"
                        onChange={(e) => setNewHeaderValue(e.target.value)}
                      />
                    </div>
                    <Button
                      size="sm"
                      disabled={
                        !newHeaderKey.trim() ||
                        !newHeaderValue.trim() ||
                        headerSaving ||
                        !selectedIntegration
                      }
                      onClick={async () => {
                        if (
                          !selectedIntegration ||
                          !newHeaderKey.trim() ||
                          !newHeaderValue.trim()
                        )
                          return;
                        setHeaderSaving(true);
                        try {
                          await createHeader({
                            integration_id: selectedIntegration.id,
                            key: newHeaderKey.trim(),
                            value: newHeaderValue.trim(),
                          });
                          setNewHeaderKey("");
                          setNewHeaderValue("");
                        } finally {
                          setHeaderSaving(false);
                        }
                      }}
                    >
                      {headerSaving ? (
                        <Loader className="w-3.5 h-3.5 animate-spin" />
                      ) : (
                        <Plus className="w-3.5 h-3.5" />
                      )}
                    </Button>
                  </div>
                  {headers.length === 0 && !newHeaderKey && (
                    <p className="text-xs text-muted-foreground">
                      No static headers. Add key-value pairs above.
                    </p>
                  )}
                </div>
              )}

              {/* Body tab */}
              {activeTab === "body" && (
                <div className="p-4 space-y-2">
                  <div className="flex items-center justify-between">
                    <span className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
                      Body Template
                      <span className="ml-1 font-normal normal-case">
                        (JSON with {"{{key}}"} placeholders)
                      </span>
                    </span>
                    {templateSaving && (
                      <span className="text-xs text-muted-foreground">
                        Saving…
                      </span>
                    )}
                  </div>
                  {templateErr && (
                    <p className="text-xs text-destructive flex items-center gap-1">
                      <AlertCircle className="w-3.5 h-3.5 shrink-0" />
                      {templateErr}
                    </p>
                  )}
                  <textarea
                    className="w-full border border-input bg-background rounded-md px-3 py-2 text-sm font-mono h-36 resize-none ring-offset-background focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
                    value={bodyDraft}
                    placeholder='{"key": "{{value}}"}'
                    onChange={(e) => setBodyDraft(e.target.value)}
                    onBlur={() => saveTemplate("body", bodyDraft)}
                  />
                </div>
              )}
            </div>

            {/* Response pane */}
            <div className="flex-1 border-t border-border flex flex-col min-h-0 bg-card">
              {/* Response toolbar */}
              <div className="flex items-center justify-between px-4 py-2 border-b border-border shrink-0">
                <div className="flex items-center gap-3">
                  <span className="text-xs font-semibold uppercase tracking-widest text-muted-foreground">
                    Response
                  </span>
                  {lastResult && (
                    <>
                      <StatusBadge status={lastResult.status} />
                      {elapsedMs !== null && (
                        <span className="text-xs text-muted-foreground">
                          {elapsedMs} ms
                        </span>
                      )}
                    </>
                  )}
                </div>
                {lastResult && (
                  <div className="flex items-center gap-0">
                    {(["pretty", "raw", "headers"] as ResponseTab[]).map(
                      (t) => (
                        <button
                          key={t}
                          onClick={() => setResponseTab(t)}
                          className={`px-3 py-1 text-xs capitalize rounded transition-colors ${
                            responseTab === t
                              ? "bg-muted text-foreground font-medium"
                              : "text-muted-foreground hover:text-foreground"
                          }`}
                        >
                          {t}
                        </button>
                      ),
                    )}
                  </div>
                )}
              </div>

              {/* Response content */}
              <div className="flex-1 overflow-auto">
                {error && (
                  <div className="flex items-center gap-2 m-4 p-3 rounded bg-destructive/10 text-destructive text-sm">
                    <AlertCircle className="w-4 h-4 shrink-0" /> {error}
                  </div>
                )}
                {executing && (
                  <div className="flex items-center justify-center h-full gap-2 text-muted-foreground">
                    <Loader className="w-5 h-5 animate-spin" />
                    <span className="text-sm">Sending request…</span>
                  </div>
                )}
                {!executing && !lastResult && !error && (
                  <div className="flex items-center justify-center h-full text-muted-foreground text-sm gap-2">
                    Hit
                    <kbd className="px-2 py-0.5 text-xs border border-border rounded bg-muted font-mono">
                      Send
                    </kbd>
                    to get a response
                  </div>
                )}
                {!executing && lastResult && (
                  <>
                    {responseTab === "pretty" && (
                      <pre className="p-4 text-xs font-mono whitespace-pre-wrap break-all text-foreground leading-relaxed">
                        {prettyBody}
                      </pre>
                    )}
                    {responseTab === "raw" && (
                      <pre className="p-4 text-xs font-mono whitespace-pre-wrap break-all text-muted-foreground">
                        {typeof lastResult.body === "string"
                          ? lastResult.body
                          : JSON.stringify(lastResult.body)}
                      </pre>
                    )}
                    {responseTab === "headers" && (
                      <div className="p-4">
                        <div className="grid grid-cols-2 gap-x-6 gap-y-1.5">
                          {Object.entries(lastResult.headers ?? {}).map(
                            ([k, v]) => (
                              <React.Fragment key={k}>
                                <span className="text-xs font-mono font-semibold text-foreground break-all">
                                  {k}
                                </span>
                                <span className="text-xs font-mono text-muted-foreground break-all">
                                  {v}
                                </span>
                              </React.Fragment>
                            ),
                          )}
                        </div>
                      </div>
                    )}
                  </>
                )}
              </div>
            </div>
          </>
        )}
      </div>

      {/* ══ MODALS ══ */}

      {/* Integration modal */}
      <Modal
        isOpen={integrationModal}
        onClose={() => setIntegrationModal(false)}
        title={editingIntegration ? "Edit Integration" : "New Integration"}
        size="md"
      >
        <div className="space-y-3">
          {integrationErr && (
            <p className="text-destructive text-sm flex items-center gap-2">
              <AlertCircle className="w-4 h-4 shrink-0" />
              {integrationErr}
            </p>
          )}
          <div className="space-y-1">
            <label className="text-sm font-medium">Name *</label>
            <Input
              value={integrationForm.name}
              onChange={(e) =>
                setIntegrationForm((f) => ({ ...f, name: e.target.value }))
              }
              placeholder="e.g. Frankfurter"
            />
          </div>
          <div className="space-y-1">
            <label className="text-sm font-medium">Base URL *</label>
            <Input
              value={integrationForm.base_url}
              onChange={(e) =>
                setIntegrationForm((f) => ({ ...f, base_url: e.target.value }))
              }
              placeholder="https://api.example.com"
            />
          </div>
          <div className="space-y-1">
            <label className="text-sm font-medium">Auth Type</label>
            <select
              className="w-full border border-input bg-background rounded-md px-3 py-2 text-sm ring-offset-background focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
              value={integrationForm.auth_type}
              onChange={(e) =>
                setIntegrationForm((f) => ({ ...f, auth_type: e.target.value }))
              }
            >
              <option value="none">No Auth</option>
              <option value="bearer">Bearer Token</option>
              <option value="api_key">API Key</option>
            </select>
          </div>
          {integrationForm.auth_type !== "none" && (
            <div className="space-y-1">
              <label className="text-sm font-medium">Auth Value</label>
              <Input
                value={integrationForm.auth_value}
                onChange={(e) =>
                  setIntegrationForm((f) => ({
                    ...f,
                    auth_value: e.target.value,
                  }))
                }
                placeholder="your-token-or-key"
              />
            </div>
          )}
          {integrationForm.auth_type === "api_key" && (
            <div className="grid grid-cols-2 gap-3">
              <div className="space-y-1">
                <label className="text-sm font-medium">Key Name</label>
                <Input
                  value={integrationForm.auth_param_name}
                  onChange={(e) =>
                    setIntegrationForm((f) => ({
                      ...f,
                      auth_param_name: e.target.value,
                    }))
                  }
                  placeholder="X-Api-Key"
                />
              </div>
              <div className="space-y-1">
                <label className="text-sm font-medium">Add To</label>
                <select
                  className="w-full border border-input bg-background rounded-md px-3 py-2 text-sm ring-offset-background focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
                  value={integrationForm.auth_position}
                  onChange={(e) =>
                    setIntegrationForm((f) => ({
                      ...f,
                      auth_position: e.target.value,
                    }))
                  }
                >
                  <option value="header">Header</option>
                  <option value="query">Query Param</option>
                </select>
              </div>
            </div>
          )}
          <div className="flex justify-end gap-2 pt-2">
            <Button
              variant="outline"
              onClick={() => setIntegrationModal(false)}
            >
              Cancel
            </Button>
            <Button onClick={submitIntegration} disabled={integrationSaving}>
              {integrationSaving ? "Saving…" : "Save"}
            </Button>
          </div>
        </div>
      </Modal>

      {/* Endpoint modal */}
      <Modal
        isOpen={endpointModal}
        onClose={() => setEndpointModal(false)}
        title={editingEndpoint ? "Edit Request" : "New Request"}
        size="md"
      >
        <div className="space-y-3">
          {endpointErr && (
            <p className="text-destructive text-sm flex items-center gap-2">
              <AlertCircle className="w-4 h-4 shrink-0" />
              {endpointErr}
            </p>
          )}
          <div className="space-y-1">
            <label className="text-sm font-medium">Name *</label>
            <Input
              value={endpointForm.name}
              onChange={(e) =>
                setEndpointForm((f) => ({ ...f, name: e.target.value }))
              }
              placeholder="e.g. Get Exchange Rate"
            />
          </div>
          <div className="flex gap-2">
            <div className="w-28 shrink-0 space-y-1">
              <label className="text-sm font-medium">Method</label>
              <select
                className="w-full border border-input bg-background rounded-md px-3 py-2 text-sm ring-offset-background focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
                value={endpointForm.method}
                onChange={(e) =>
                  setEndpointForm((f) => ({ ...f, method: e.target.value }))
                }
              >
                {METHODS.map((m) => (
                  <option key={m}>{m}</option>
                ))}
              </select>
            </div>
            <div className="flex-1 space-y-1">
              <label className="text-sm font-medium">Path *</label>
              <Input
                value={endpointForm.path}
                onChange={(e) =>
                  setEndpointForm((f) => ({ ...f, path: e.target.value }))
                }
                placeholder="/latest"
              />
            </div>
          </div>
          <div className="space-y-1">
            <label className="text-sm font-medium">
              Query Template
              <span className="ml-1 text-xs font-normal text-muted-foreground">
                (JSON with {"{{key}}"} placeholders)
              </span>
            </label>
            <textarea
              className="w-full border border-input bg-background rounded-md px-3 py-2 text-sm font-mono h-20 resize-none ring-offset-background focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
              value={endpointForm.query_template}
              onChange={(e) =>
                setEndpointForm((f) => ({
                  ...f,
                  query_template: e.target.value,
                }))
              }
              placeholder={'{"base": "{{from}}", "symbols": "{{to}}"}'}
            />
          </div>
          <div className="space-y-1">
            <label className="text-sm font-medium">
              Body Template
              <span className="ml-1 text-xs font-normal text-muted-foreground">
                (for POST/PUT)
              </span>
            </label>
            <textarea
              className="w-full border border-input bg-background rounded-md px-3 py-2 text-sm font-mono h-20 resize-none ring-offset-background focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
              value={endpointForm.body_template}
              onChange={(e) =>
                setEndpointForm((f) => ({
                  ...f,
                  body_template: e.target.value,
                }))
              }
              placeholder="{}"
            />
          </div>
          <div className="flex justify-end gap-2 pt-2">
            <Button variant="outline" onClick={() => setEndpointModal(false)}>
              Cancel
            </Button>
            <Button onClick={submitEndpoint} disabled={endpointSaving}>
              {endpointSaving ? "Saving…" : "Save"}
            </Button>
          </div>
        </div>
      </Modal>

      {/* Param modal */}
      <Modal
        isOpen={paramModal}
        onClose={() => setParamModal(false)}
        title="Add Parameter"
        size="sm"
      >
        <div className="space-y-3">
          <div className="space-y-1">
            <label className="text-sm font-medium">Key *</label>
            <Input
              value={paramForm.key}
              onChange={(e) =>
                setParamForm((f) => ({ ...f, key: e.target.value }))
              }
              placeholder="from"
            />
          </div>
          <div className="space-y-1">
            <label className="text-sm font-medium">Label</label>
            <Input
              value={paramForm.label}
              onChange={(e) =>
                setParamForm((f) => ({ ...f, label: e.target.value }))
              }
              placeholder="Base currency"
            />
          </div>
          <div className="grid grid-cols-2 gap-3">
            <div className="space-y-1">
              <label className="text-sm font-medium">Type</label>
              <select
                className="w-full border border-input bg-background rounded-md px-3 py-2 text-sm ring-offset-background focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
                value={paramForm.type}
                onChange={(e) =>
                  setParamForm((f) => ({ ...f, type: e.target.value }))
                }
              >
                <option value="string">string</option>
                <option value="number">number</option>
                <option value="boolean">boolean</option>
              </select>
            </div>
            <div className="space-y-1">
              <label className="text-sm font-medium">Position</label>
              <select
                className="w-full border border-input bg-background rounded-md px-3 py-2 text-sm ring-offset-background focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
                value={paramForm.position}
                onChange={(e) =>
                  setParamForm((f) => ({ ...f, position: e.target.value }))
                }
              >
                <option value="query">query</option>
                <option value="body">body</option>
                <option value="header">header</option>
                <option value="path">path</option>
              </select>
            </div>
          </div>
          <div className="space-y-1">
            <label className="text-sm font-medium">Default Value</label>
            <Input
              value={paramForm.default_value}
              onChange={(e) =>
                setParamForm((f) => ({ ...f, default_value: e.target.value }))
              }
            />
          </div>
          <label className="flex items-center gap-2 text-sm cursor-pointer">
            <input
              type="checkbox"
              checked={paramForm.required}
              onChange={(e) =>
                setParamForm((f) => ({ ...f, required: e.target.checked }))
              }
              className="rounded"
            />
            Required
          </label>
          <div className="flex justify-end gap-2 pt-2">
            <Button variant="outline" onClick={() => setParamModal(false)}>
              Cancel
            </Button>
            <Button onClick={submitParam} disabled={paramSaving}>
              {paramSaving ? "Saving…" : "Add"}
            </Button>
          </div>
        </div>
      </Modal>

      {/* Confirm dialogs */}
      <ConfirmDialog
        isOpen={!!confirmDelInt}
        title="Delete Integration"
        description="Delete this integration and all its requests? Cannot be undone."
        onConfirm={async () => {
          if (confirmDelInt) await deleteIntegration(confirmDelInt);
          setConfirmDelInt(null);
        }}
        onClose={() => setConfirmDelInt(null)}
      />
      <ConfirmDialog
        isOpen={!!confirmDelEp}
        title="Delete Request"
        description="Delete this request and its parameters?"
        onConfirm={async () => {
          if (confirmDelEp) await deleteEndpoint(confirmDelEp);
          setConfirmDelEp(null);
        }}
        onClose={() => setConfirmDelEp(null)}
      />
      <ConfirmDialog
        isOpen={!!confirmDelParam}
        title="Delete Parameter"
        description="Remove this parameter?"
        onConfirm={async () => {
          if (confirmDelParam) await deleteParam(confirmDelParam);
          setConfirmDelParam(null);
        }}
        onClose={() => setConfirmDelParam(null)}
      />
      <ConfirmDialog
        isOpen={!!confirmDelHeader}
        title="Delete Header"
        description="Remove this static header?"
        onConfirm={async () => {
          if (confirmDelHeader) await deleteHeader(confirmDelHeader);
          setConfirmDelHeader(null);
        }}
        onClose={() => setConfirmDelHeader(null)}
      />
    </div>
  );
}
