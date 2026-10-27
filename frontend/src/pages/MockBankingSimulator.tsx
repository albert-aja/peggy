import { useEffect, useState, useMemo, useCallback } from "react";
import {
  QrCode,
  Send,
  Smartphone,
  History,
  RefreshCw,
  CheckCircle2,
  AlertCircle,
  Copy,
  Check,
  Sparkles,
  Sliders,
  DollarSign,
  Building2,
  Zap,
  ArrowRight,
  ShieldCheck,
  Radio,
  FileCode2,
  Layers,
  Repeat,
  Trash2,
  Store,
  MapPin,
  FileText,
  CreditCard,
} from "lucide-react";
import { Button } from "../components/Button";
import {
  Card,
  CardHeader,
  CardTitle,
  CardContent,
  CardDescription,
} from "../components/Card";
import { CopyButton, CopyableId } from "../components/CopyButton";
import { useToast } from "../components/Toast";
import { apiFetch } from "../lib/apiClient";
import { cn } from "../lib/utils";

export interface SimulatedBankEvent {
  id: string;
  eventType: string;
  bankCode: string;
  accountNumber: string;
  amount: number;
  merchantOrParty: string;
  referenceNumber: string;
  formattedNotification: string;
  status: string;
  responseCode: number;
  latencyMs: number;
  payload: Record<string, any>;
  timestamp: string;
}

export interface QrisGenerateResponse {
  rawQris: string;
  merchantName: string;
  merchantCity: string;
  acquirerCode: string;
  nmid: string;
  amount: number;
  dynamic: boolean;
  pointOfInitiation: string;
  crc16: string;
  tlvTags: Record<string, string>;
}

export interface SimulatorTemplate {
  title: string;
  type: string;
  bank: string;
  bankCode?: string;
  amount: number;
  merchant: string;
  account: string;
  sampleNotification: string;
}

const SUPPORTED_BANKS = [
  { code: "BCA", name: "Bank Central Asia", color: "bg-blue-600 text-white" },
  { code: "MANDIRI", name: "Bank Mandiri", color: "bg-amber-600 text-white" },
  { code: "BRI", name: "Bank Rakyat Indonesia", color: "bg-blue-700 text-white" },
  { code: "BNI", name: "Bank Negara Indonesia", color: "bg-emerald-600 text-white" },
  { code: "GOPAY", name: "GoPay Indonesia", color: "bg-sky-500 text-white" },
  { code: "OVO", name: "OVO Digital", color: "bg-purple-600 text-white" },
  { code: "DANA", name: "DANA Wallet", color: "bg-blue-500 text-white" },
];

export function MockBankingSimulator() {
  const toast = useToast();
  const [activeTab, setActiveTab] = useState<"qris" | "webhook" | "audit">("qris");
  const [history, setHistory] = useState<SimulatedBankEvent[]>([]);
  const [templates, setTemplates] = useState<SimulatorTemplate[]>([]);
  const [loading, setLoading] = useState(false);
  const [emitting, setEmitting] = useState(false);
  const [copied, setCopied] = useState<string | null>(null);
  const [selectedBankFilter, setSelectedBankFilter] = useState("ALL");
  const [selectedEvent, setSelectedEvent] = useState<SimulatedBankEvent | null>(null);

  // QRIS State
  const [qrisMerchant, setQrisMerchant] = useState("INDOMARET SUDIRMAN");
  const [qrisCity, setQrisCity] = useState("JAKARTA");
  const [qrisAcquirer, setQrisAcquirer] = useState("BCA");
  const [qrisNmid, setQrisNmid] = useState("ID1020039201940");
  const [qrisAmount, setQrisAmount] = useState<number | "">(45000);
  const [qrisDynamic, setQrisDynamic] = useState(true);
  const [qrisBillNo, setQrisBillNo] = useState("INV-2026-9921");
  const [generatedQris, setGeneratedQris] = useState<QrisGenerateResponse | null>(null);

  // Webhook State
  const [webhookBank, setWebhookBank] = useState("BCA");
  const [webhookType, setWebhookType] = useState("TRANSFER_IN");
  const [webhookAmount, setWebhookAmount] = useState<number | "">(15000000);
  const [webhookMerchant, setWebhookMerchant] = useState("PT TECH INDONESIA");
  const [webhookAccount, setWebhookAccount] = useState("1234567890");
  const [webhookRef, setWebhookRef] = useState(`REF-${Date.now().toString().slice(-6)}`);
  const [webhookChannel, setWebhookChannel] = useState("PUSH_NOTIFICATION");

  const copyToClipboard = (text: string, key: string) => {
    navigator.clipboard.writeText(text);
    setCopied(key);
    toast.success("Copied payload to clipboard!");
    setTimeout(() => setCopied(null), 2000);
  };

  const fetchHistory = useCallback(async () => {
    try {
      setLoading(true);
      const res = (await apiFetch(
        `/api/simulator/bank/history?bankCode=${selectedBankFilter}`
      )) as SimulatedBankEvent[];
      setHistory(Array.isArray(res) ? res : []);
    } catch (e: any) {
      // Fallback local dummy if endpoint warming up
      console.warn("Failed to fetch history:", e);
    } finally {
      setLoading(false);
    }
  }, [selectedBankFilter]);

  const fetchTemplates = useCallback(async () => {
    try {
      const res = (await apiFetch("/api/simulator/bank/templates")) as SimulatorTemplate[];
      if (Array.isArray(res)) setTemplates(res);
    } catch (e) {
      console.warn("Failed to fetch templates:", e);
    }
  }, []);

  const handleGenerateQris = useCallback(async () => {
    try {
      setLoading(true);
      const payload = {
        merchantName: qrisMerchant,
        merchantCity: qrisCity,
        acquirerCode: qrisAcquirer,
        nmid: qrisNmid,
        amount: qrisAmount === "" ? null : qrisAmount,
        dynamic: qrisDynamic,
        billNumber: qrisBillNo,
      };
      const res = (await apiFetch("/api/simulator/bank/qris/generate", {
        method: "POST",
        body: payload,
      })) as QrisGenerateResponse;
      setGeneratedQris(res);
      toast.success(`EMVCo QRIS generated (CRC16: ${res.crc16})`);
    } catch (e: any) {
      toast.error(e.message || "Failed to generate QRIS");
    } finally {
      setLoading(false);
    }
  }, [qrisMerchant, qrisCity, qrisAcquirer, qrisNmid, qrisAmount, qrisDynamic, qrisBillNo, toast]);

  const handleSimulateQrisPayment = async () => {
    try {
      setEmitting(true);
      const payload = {
        merchantName: qrisMerchant,
        merchantCity: qrisCity,
        acquirerCode: qrisAcquirer,
        nmid: qrisNmid,
        amount: qrisAmount === "" ? 50000 : qrisAmount,
        dynamic: qrisDynamic,
        billNumber: qrisBillNo,
      };
      const res = (await apiFetch("/api/simulator/bank/qris/simulate-payment", {
        method: "POST",
        body: payload,
      })) as SimulatedBankEvent;
      toast.success(`QRIS payment simulated (${res.latencyMs}ms)`);
      fetchHistory();
    } catch (e: any) {
      toast.error(e.message || "Payment simulation failed");
    } finally {
      setEmitting(false);
    }
  };

  const handleEmitWebhook = async () => {
    try {
      setEmitting(true);
      const payload = {
        bankCode: webhookBank,
        transactionType: webhookType,
        amount: webhookAmount === "" ? 0 : webhookAmount,
        merchantOrParty: webhookMerchant,
        accountNumber: webhookAccount,
        referenceNumber: webhookRef,
        channel: webhookChannel,
      };
      const res = (await apiFetch("/api/simulator/bank/webhook/emit", {
        method: "POST",
        body: payload,
      })) as SimulatedBankEvent;
      toast.success(`${webhookBank} ${webhookType} delivered via ${webhookChannel}`);
      setWebhookRef(`REF-${Date.now().toString().slice(-6)}`);
      fetchHistory();
    } catch (e: any) {
      toast.error(e.message || "Webhook emission failed");
    } finally {
      setEmitting(false);
    }
  };

  const handleApplyTemplate = (tmpl: SimulatorTemplate) => {
    const bank = tmpl.bankCode || tmpl.bank;
    setWebhookBank(bank);
    setWebhookType(tmpl.type);
    setWebhookAmount(tmpl.amount);
    setWebhookMerchant(tmpl.merchant);
    setWebhookAccount(tmpl.account);
    setWebhookRef(`TPL-${Date.now().toString().slice(-5)}`);
    toast.info(`Loaded preset "${tmpl.title}"`);
    setActiveTab("webhook");
  };

  const handleClearHistory = async () => {
    try {
      await apiFetch("/api/simulator/bank/history", { method: "DELETE" });
      setHistory([]);
      toast.success("Audit history reset.");
    } catch (e: any) {
      toast.error(e.message || "Failed to clear history");
    }
  };

  useEffect(() => {
    fetchHistory();
    fetchTemplates();
    handleGenerateQris();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const simulatedPushNotification = useMemo(() => {
    const amtStr = Number(webhookAmount || 0).toLocaleString("id-ID");
    const now = new Date().toLocaleTimeString("id-ID", { hour: "2-digit", minute: "2-digit" });
    switch (webhookBank) {
      case "BCA":
        return `m-BCA: ${now} TRSF E-BANKING ${
          webhookType === "TRANSFER_IN" ? "CR" : "DB"
        } Rp ${amtStr},00 ${
          webhookType === "TRANSFER_IN" ? "DARI" : "KE"
        } ${webhookMerchant} KE REK ${webhookAccount}`;
      case "MANDIRI":
        return `Livin': Transaksi ${webhookType} Rp ${amtStr} di ${webhookMerchant} sukses. Ref: ${webhookRef}`;
      case "BRI":
        return `BRImo: Transaksi ${webhookType} senilai Rp ${amtStr} ke ${webhookMerchant} sukses diproses. Reff: ${webhookRef}`;
      case "GOPAY":
        return `GoPay: Pembayaran Rp ${amtStr} ke ${webhookMerchant} berhasil. Terima kasih!`;
      case "OVO":
        return `OVO: Transaksi sebesar Rp ${amtStr} ke ${webhookMerchant} berhasil pada ${now}.`;
      case "DANA":
        return `DANA: Transaksi ${webhookType} senilai Rp ${amtStr} di ${webhookMerchant} berhasil dibayar.`;
      default:
        return `${webhookBank}: Transaksi Rp ${amtStr} ke ${webhookMerchant} berhasil. Ref: ${webhookRef}`;
    }
  }, [webhookBank, webhookType, webhookAmount, webhookMerchant, webhookAccount, webhookRef]);

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col md:flex-row md:items-center md:justify-between gap-4">
        <div>
          <div className="flex items-center gap-2">
            <h1 className="text-2xl font-bold tracking-tight text-foreground">
              Mock Banking Simulator
            </h1>
            <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-medium bg-emerald-500/10 text-emerald-500 border border-emerald-500/20">
              <span className="w-1.5 h-1.5 rounded-full bg-emerald-500 animate-pulse" />
              Sandbox Real-Time Mode
            </span>
          </div>
          <p className="text-sm text-muted-foreground mt-1">
            Emit simulated banking push notifications, SMS webhooks, and EMVCo QRIS transactions to test mobile app behavior in real time.
          </p>
        </div>

        <div className="flex items-center gap-2">
          <Button
            variant="outline"
            size="sm"
            onClick={fetchHistory}
            disabled={loading}
            className="gap-2"
          >
            <RefreshCw className={cn("w-4 h-4", loading && "animate-spin")} />
            Refresh
          </Button>
          <Button
            variant="outline"
            size="sm"
            onClick={handleClearHistory}
            className="gap-2 text-destructive hover:bg-destructive/10"
          >
            <Trash2 className="w-4 h-4" />
            Clear Log
          </Button>
        </div>
      </div>

      {/* Preset Scenarios Strip */}
      {templates.length > 0 && (
        <Card className="border-dashed bg-muted/30">
          <CardContent className="p-4">
            <div className="flex items-center gap-2 mb-2 text-xs font-semibold uppercase tracking-wider text-muted-foreground">
              <Sparkles className="w-3.5 h-3.5 text-amber-500" />
              Quick Sandbox Scenarios
            </div>
            <div className="flex flex-wrap gap-2">
              {templates.map((tmpl, idx) => (
                <button
                  key={idx}
                  onClick={() => handleApplyTemplate(tmpl)}
                  className="flex items-center gap-2 px-3 py-1.5 rounded-md text-xs font-medium bg-background border hover:border-primary hover:bg-accent transition-all text-left shadow-xs"
                >
                  <span className="font-semibold text-primary">[{tmpl.bankCode || tmpl.bank}]</span>
                  <span className="text-foreground">{tmpl.title}</span>
                  <span className="text-muted-foreground">
                    Rp {Number(tmpl.amount).toLocaleString("id-ID")}
                  </span>
                </button>
              ))}
            </div>
          </CardContent>
        </Card>
      )}

      {/* Navigation Tabs */}
      <div className="flex items-center gap-2 border-b">
        <button
          onClick={() => setActiveTab("qris")}
          className={cn(
            "flex items-center gap-2 px-4 py-2.5 text-sm font-medium border-b-2 transition-colors",
            activeTab === "qris"
              ? "border-primary text-primary"
              : "border-transparent text-muted-foreground hover:text-foreground"
          )}
        >
          <QrCode className="w-4 h-4" />
          QRIS EMVCo Sandbox
        </button>
        <button
          onClick={() => setActiveTab("webhook")}
          className={cn(
            "flex items-center gap-2 px-4 py-2.5 text-sm font-medium border-b-2 transition-colors",
            activeTab === "webhook"
              ? "border-primary text-primary"
              : "border-transparent text-muted-foreground hover:text-foreground"
          )}
        >
          <Send className="w-4 h-4" />
          Push & Webhook Emitter
        </button>
        <button
          onClick={() => setActiveTab("audit")}
          className={cn(
            "flex items-center gap-2 px-4 py-2.5 text-sm font-medium border-b-2 transition-colors",
            activeTab === "audit"
              ? "border-primary text-primary"
              : "border-transparent text-muted-foreground hover:text-foreground"
          )}
        >
          <History className="w-4 h-4" />
          Event History & Audit
          <span className="ml-1.5 px-2 py-0.5 text-xs rounded-full bg-muted text-foreground font-semibold">
            {history.length}
          </span>
        </button>
      </div>

      {/* TAB 1: QRIS EMVCo Sandbox */}
      {activeTab === "qris" && (
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
          {/* QRIS Form */}
          <div className="lg:col-span-6 space-y-4">
            <Card>
              <CardHeader>
                <CardTitle className="text-base flex items-center gap-2">
                  <Store className="w-4 h-4 text-primary" />
                  Merchant & Transaction Configuration
                </CardTitle>
                <CardDescription>
                  Configure merchant credentials according to ASPI QRIS 2.0 specifications.
                </CardDescription>
              </CardHeader>
              <CardContent className="space-y-4">
                <div className="grid grid-cols-2 gap-3">
                  <div className="space-y-1.5">
                    <label className="text-xs font-semibold text-muted-foreground">
                      Merchant Name (Tag 59)
                    </label>
                    <input
                      type="text"
                      value={qrisMerchant}
                      onChange={(e) => setQrisMerchant(e.target.value)}
                      className="w-full px-3 py-2 text-sm rounded-md border bg-background"
                      placeholder="e.g. STARBUCKS RESERVE"
                    />
                  </div>
                  <div className="space-y-1.5">
                    <label className="text-xs font-semibold text-muted-foreground">
                      City (Tag 60)
                    </label>
                    <input
                      type="text"
                      value={qrisCity}
                      onChange={(e) => setQrisCity(e.target.value)}
                      className="w-full px-3 py-2 text-sm rounded-md border bg-background"
                      placeholder="e.g. JAKARTA"
                    />
                  </div>
                </div>

                <div className="grid grid-cols-2 gap-3">
                  <div className="space-y-1.5">
                    <label className="text-xs font-semibold text-muted-foreground">
                      Acquirer Bank
                    </label>
                    <select
                      value={qrisAcquirer}
                      onChange={(e) => setQrisAcquirer(e.target.value)}
                      className="w-full px-3 py-2 text-sm rounded-md border bg-background"
                    >
                      {SUPPORTED_BANKS.map((b) => (
                        <option key={b.code} value={b.code}>
                          {b.code} ({b.name})
                        </option>
                      ))}
                    </select>
                  </div>
                  <div className="space-y-1.5">
                    <label className="text-xs font-semibold text-muted-foreground">
                      NMID National ID (Tag 26)
                    </label>
                    <input
                      type="text"
                      value={qrisNmid}
                      onChange={(e) => setQrisNmid(e.target.value)}
                      className="w-full px-3 py-2 text-sm rounded-md border bg-background font-mono text-xs"
                      placeholder="ID1020039201940"
                    />
                  </div>
                </div>

                <div className="grid grid-cols-2 gap-3">
                  <div className="space-y-1.5">
                    <label className="text-xs font-semibold text-muted-foreground">
                      Amount (IDR - Tag 54)
                    </label>
                    <input
                      type="number"
                      value={qrisAmount}
                      onChange={(e) =>
                        setQrisAmount(e.target.value === "" ? "" : Number(e.target.value))
                      }
                      className="w-full px-3 py-2 text-sm rounded-md border bg-background"
                      placeholder="45000"
                    />
                  </div>
                  <div className="space-y-1.5">
                    <label className="text-xs font-semibold text-muted-foreground">
                      Invoice / Bill # (Tag 62)
                    </label>
                    <input
                      type="text"
                      value={qrisBillNo}
                      onChange={(e) => setQrisBillNo(e.target.value)}
                      className="w-full px-3 py-2 text-sm rounded-md border bg-background font-mono text-xs"
                      placeholder="INV-9921"
                    />
                  </div>
                </div>

                <div className="flex items-center justify-between p-3 rounded-lg border bg-muted/20">
                  <div className="space-y-0.5">
                    <span className="text-sm font-medium text-foreground">
                      Point of Initiation (Tag 01)
                    </span>
                    <p className="text-xs text-muted-foreground">
                      {qrisDynamic ? "Dynamic QR (Amount fixed by POS)" : "Static QR (Customer inputs amount)"}
                    </p>
                  </div>
                  <button
                    type="button"
                    onClick={() => setQrisDynamic(!qrisDynamic)}
                    className={cn(
                      "px-3 py-1 text-xs font-semibold rounded-full border transition-all",
                      qrisDynamic
                        ? "bg-primary text-primary-foreground border-primary"
                        : "bg-muted text-muted-foreground"
                    )}
                  >
                    {qrisDynamic ? "12 - Dynamic" : "11 - Static"}
                  </button>
                </div>

                <div className="flex items-center gap-3 pt-2">
                  <Button
                    onClick={handleGenerateQris}
                    disabled={loading}
                    className="flex-1 gap-2"
                  >
                    <RefreshCw className={cn("w-4 h-4", loading && "animate-spin")} />
                    Re-Generate EMVCo QRIS
                  </Button>
                  <Button
                    onClick={handleSimulateQrisPayment}
                    disabled={emitting}
                    variant="default"
                    className="flex-1 gap-2 bg-emerald-600 hover:bg-emerald-700 text-white"
                  >
                    <Zap className={cn("w-4 h-4", emitting && "animate-spin")} />
                    Simulate Scan & Pay
                  </Button>
                </div>
              </CardContent>
            </Card>

            {/* Raw EMVCo String */}
            {generatedQris && (
              <Card>
                <CardHeader className="py-3">
                  <div className="flex items-center justify-between">
                    <CardTitle className="text-xs font-mono font-semibold text-muted-foreground uppercase">
                      Raw EMVCo ASPI QRIS String
                    </CardTitle>
                    <Button
                      variant="ghost"
                      size="sm"
                      onClick={() => copyToClipboard(generatedQris.rawQris, "qris-raw")}
                      className="h-7 text-xs gap-1.5"
                    >
                      {copied === "qris-raw" ? (
                        <Check className="w-3.5 h-3.5 text-emerald-500" />
                      ) : (
                        <Copy className="w-3.5 h-3.5" />
                      )}
                      Copy Raw
                    </Button>
                  </div>
                </CardHeader>
                <CardContent className="pt-0">
                  <pre className="p-3 bg-muted/60 rounded-md font-mono text-xs break-all whitespace-pre-wrap select-all border text-foreground/90 max-h-36 overflow-y-auto">
                    {generatedQris.rawQris}
                  </pre>
                </CardContent>
              </Card>
            )}
          </div>

          {/* QR Code Graphic & TLV Inspector */}
          <div className="lg:col-span-6 space-y-4">
            <Card>
              <CardHeader>
                <CardTitle className="text-base flex items-center justify-between">
                  <span className="flex items-center gap-2">
                    <QrCode className="w-4 h-4 text-primary" />
                    Standard QRIS Display
                  </span>
                  {generatedQris && (
                    <span className="font-mono text-xs px-2 py-0.5 rounded bg-muted text-muted-foreground">
                      CRC16: <strong className="text-emerald-500">{generatedQris.crc16}</strong>
                    </span>
                  )}
                </CardTitle>
              </CardHeader>
              <CardContent className="flex flex-col items-center">
                {generatedQris ? (
                  <div className="p-4 bg-white rounded-xl shadow-md border flex flex-col items-center text-center">
                    <div className="text-xs font-bold tracking-widest text-red-600 mb-1">
                      QRIS PEMBAYARAN
                    </div>
                    <div className="text-[11px] font-semibold text-slate-700">
                      {generatedQris.merchantName}
                    </div>
                    <div className="text-[10px] text-slate-500 mb-2 flex items-center justify-center gap-1">
                      <span>NMID: {generatedQris.nmid}</span>
                      <CopyButton value={generatedQris.nmid} label="NMID" />
                    </div>

                    <div className="relative p-2 bg-white rounded-lg border border-slate-200">
                      <img
                        src={`https://api.qrserver.com/v1/create-qr-code/?size=220x220&data=${encodeURIComponent(
                          generatedQris.rawQris
                        )}`}
                        alt="QRIS Code"
                        className="w-48 h-48 object-contain"
                        onError={(e) => {
                          // Offline fallback SVG placeholder
                          (e.target as any).style.display = "none";
                        }}
                      />
                      <div className="absolute inset-0 flex items-center justify-center pointer-events-none">
                        <div className="w-8 h-8 rounded-full bg-white shadow flex items-center justify-center border text-[9px] font-bold text-red-600">
                          ID
                        </div>
                      </div>
                    </div>

                    <div className="mt-2 text-xs font-medium text-slate-800">
                      {generatedQris.amount ? (
                        <>Rp {Number(generatedQris.amount).toLocaleString("id-ID")}</>
                      ) : (
                        <span className="text-slate-400">Nominal Bebas (Static)</span>
                      )}
                    </div>
                    <div className="text-[9px] text-slate-400 mt-1">
                      DICETAK OLEH {generatedQris.acquirerCode} • ASPI STANDAR EMVCO
                    </div>
                  </div>
                ) : (
                  <div className="py-12 text-muted-foreground text-sm">Generating QRIS…</div>
                )}

                {/* EMVCo TLV Inspector Table */}
                {generatedQris && generatedQris.tlvTags && (
                  <div className="w-full mt-4">
                    <div className="text-xs font-semibold text-muted-foreground mb-2 flex items-center gap-1.5">
                      <Layers className="w-3.5 h-3.5" />
                      EMVCo Tag Breakdown (TLV Inspector)
                    </div>
                    <div className="rounded-lg border overflow-hidden text-xs">
                      <table className="w-full">
                        <thead className="bg-muted/50 border-b">
                          <tr>
                            <th className="p-2 text-left font-medium">Tag</th>
                            <th className="p-2 text-left font-medium">Len</th>
                            <th className="p-2 text-left font-medium">Value</th>
                            <th className="p-2 text-left font-medium">Description</th>
                          </tr>
                        </thead>
                        <tbody className="divide-y font-mono">
                          {Object.entries(generatedQris.tlvTags).map(([tag, val]) => (
                            <tr key={tag} className="hover:bg-muted/20">
                              <td className="p-2 font-bold text-primary">{tag}</td>
                              <td className="p-2 text-muted-foreground">
                                {String(val).length.toString().padStart(2, "0")}
                              </td>
                              <td className="p-2 truncate max-w-[140px] text-foreground">{val}</td>
                              <td className="p-2 font-sans text-muted-foreground text-[11px]">
                                {tag === "00" && "Payload Format Indicator"}
                                {tag === "01" && (val === "12" ? "Dynamic POI" : "Static POI")}
                                {tag === "26" && "Merchant Account Info (NMID)"}
                                {tag === "52" && "Merchant Category Code"}
                                {tag === "53" && "Currency (360=IDR)"}
                                {tag === "54" && "Transaction Amount"}
                                {tag === "58" && "Country Code (ID)"}
                                {tag === "59" && "Merchant Name"}
                                {tag === "60" && "Merchant City"}
                                {tag === "61" && "Postal Code"}
                                {tag === "62" && "Additional Bill #"}
                                {tag === "63" && "CRC16 Checksum"}
                              </td>
                            </tr>
                          ))}
                        </tbody>
                      </table>
                    </div>
                  </div>
                )}
              </CardContent>
            </Card>
          </div>
        </div>
      )}

      {/* TAB 2: Push & Webhook Emitter */}
      {activeTab === "webhook" && (
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
          {/* Emitter Form */}
          <div className="lg:col-span-7 space-y-4">
            <Card>
              <CardHeader>
                <CardTitle className="text-base flex items-center gap-2">
                  <Send className="w-4 h-4 text-primary" />
                  Bank Webhook & Notification Parameters
                </CardTitle>
                <CardDescription>
                  Simulate raw inbound push notifications and SMS banking triggers delivered to the Peggy transaction parser.
                </CardDescription>
              </CardHeader>
              <CardContent className="space-y-4">
                <div className="grid grid-cols-2 gap-3">
                  <div className="space-y-1.5">
                    <label className="text-xs font-semibold text-muted-foreground">
                      Bank Institution
                    </label>
                    <select
                      value={webhookBank}
                      onChange={(e) => setWebhookBank(e.target.value)}
                      className="w-full px-3 py-2 text-sm rounded-md border bg-background font-medium"
                    >
                      {SUPPORTED_BANKS.map((b) => (
                        <option key={b.code} value={b.code}>
                          {b.code} - {b.name}
                        </option>
                      ))}
                    </select>
                  </div>

                  <div className="space-y-1.5">
                    <label className="text-xs font-semibold text-muted-foreground">
                      Transaction Type
                    </label>
                    <select
                      value={webhookType}
                      onChange={(e) => setWebhookType(e.target.value)}
                      className="w-full px-3 py-2 text-sm rounded-md border bg-background"
                    >
                      <option value="TRANSFER_IN">TRANSFER_IN (Incoming Credit)</option>
                      <option value="TRANSFER_OUT">TRANSFER_OUT (Outgoing Debit)</option>
                      <option value="QRIS_PAYMENT">QRIS_PAYMENT (Merchant Purchase)</option>
                      <option value="BILL_PAYMENT">BILL_PAYMENT (Auto-Debit / Utilities)</option>
                      <option value="TOPUP">TOPUP (E-Wallet Top Up)</option>
                    </select>
                  </div>
                </div>

                <div className="grid grid-cols-2 gap-3">
                  <div className="space-y-1.5">
                    <label className="text-xs font-semibold text-muted-foreground">
                      Amount (IDR)
                    </label>
                    <input
                      type="number"
                      value={webhookAmount}
                      onChange={(e) =>
                        setWebhookAmount(e.target.value === "" ? "" : Number(e.target.value))
                      }
                      className="w-full px-3 py-2 text-sm rounded-md border bg-background"
                      placeholder="15000000"
                    />
                  </div>

                  <div className="space-y-1.5">
                    <label className="text-xs font-semibold text-muted-foreground">
                      Merchant or Beneficiary
                    </label>
                    <input
                      type="text"
                      value={webhookMerchant}
                      onChange={(e) => setWebhookMerchant(e.target.value)}
                      className="w-full px-3 py-2 text-sm rounded-md border bg-background"
                      placeholder="PT TECH INDONESIA"
                    />
                  </div>
                </div>

                <div className="grid grid-cols-2 gap-3">
                  <div className="space-y-1.5">
                    <label className="text-xs font-semibold text-muted-foreground">
                      Account / Virtual Account #
                    </label>
                    <input
                      type="text"
                      value={webhookAccount}
                      onChange={(e) => setWebhookAccount(e.target.value)}
                      className="w-full px-3 py-2 text-sm rounded-md border bg-background font-mono text-xs"
                      placeholder="1234567890"
                    />
                  </div>

                  <div className="space-y-1.5">
                    <label className="text-xs font-semibold text-muted-foreground">
                      Reference Number
                    </label>
                    <input
                      type="text"
                      value={webhookRef}
                      onChange={(e) => setWebhookRef(e.target.value)}
                      className="w-full px-3 py-2 text-sm rounded-md border bg-background font-mono text-xs"
                      placeholder="REF-981240"
                    />
                  </div>
                </div>

                <div className="space-y-1.5">
                  <label className="text-xs font-semibold text-muted-foreground">
                    Delivery Channel
                  </label>
                  <div className="grid grid-cols-3 gap-2">
                    {["PUSH_NOTIFICATION", "SMS", "WEBHOOK"].map((ch) => (
                      <button
                        key={ch}
                        type="button"
                        onClick={() => setWebhookChannel(ch)}
                        className={cn(
                          "px-3 py-2 rounded-md text-xs font-semibold border transition-all text-center",
                          webhookChannel === ch
                            ? "bg-primary text-primary-foreground border-primary shadow-xs"
                            : "bg-background text-muted-foreground hover:bg-accent"
                        )}
                      >
                        {ch.replace("_", " ")}
                      </button>
                    ))}
                  </div>
                </div>

                <div className="pt-2">
                  <Button
                    onClick={handleEmitWebhook}
                    disabled={emitting}
                    className="w-full gap-2 bg-primary text-primary-foreground"
                  >
                    <Send className={cn("w-4 h-4", emitting && "animate-spin")} />
                    Emit Simulated Webhook Event
                  </Button>
                </div>
              </CardContent>
            </Card>
          </div>

          {/* Smartphone Push Notification Preview */}
          <div className="lg:col-span-5 space-y-4">
            <Card className="overflow-hidden">
              <CardHeader className="bg-muted/40 border-b py-3">
                <CardTitle className="text-xs font-semibold uppercase tracking-wider text-muted-foreground flex items-center gap-2">
                  <Smartphone className="w-4 h-4 text-primary" />
                  Live Smartphone Notification Preview
                </CardTitle>
              </CardHeader>
              <CardContent className="p-6 flex flex-col items-center">
                {/* Smartphone Device Shell */}
                <div className="w-full max-w-[320px] rounded-[36px] bg-slate-900 p-3 shadow-2xl border-4 border-slate-700">
                  {/* Dynamic Island / Speaker */}
                  <div className="w-24 h-4 bg-black rounded-full mx-auto mb-4 flex items-center justify-center">
                    <div className="w-2.5 h-2.5 rounded-full bg-slate-800" />
                  </div>

                  {/* Lock Screen Time */}
                  <div className="text-center mb-6">
                    <div className="text-3xl font-light text-white tracking-tight">
                      {new Date().toLocaleTimeString("id-ID", { hour: "2-digit", minute: "2-digit" })}
                    </div>
                    <div className="text-[11px] text-slate-400">
                      {new Date().toLocaleDateString("id-ID", {
                        weekday: "long",
                        day: "numeric",
                        month: "short",
                      })}
                    </div>
                  </div>

                  {/* Simulated Push Notification Card */}
                  <div className="bg-white/10 backdrop-blur-md rounded-2xl p-3 border border-white/15 text-white shadow-lg space-y-1.5 transition-all animate-in fade-in slide-in-from-top-2">
                    <div className="flex items-center justify-between text-[11px]">
                      <div className="flex items-center gap-1.5">
                        <span className="w-4 h-4 rounded bg-primary text-[9px] font-bold flex items-center justify-center text-primary-foreground">
                          {webhookBank.slice(0, 1)}
                        </span>
                        <span className="font-semibold">{webhookBank} Mobile</span>
                      </div>
                      <span className="text-[10px] text-white/60">Now</span>
                    </div>

                    <div className="text-xs font-semibold text-white/95">
                      {webhookType.replace("_", " ")}
                    </div>

                    <p className="text-[11px] text-white/80 leading-relaxed font-sans">
                      {simulatedPushNotification}
                    </p>
                  </div>

                  {/* Bottom bar indicator */}
                  <div className="w-28 h-1 bg-white/40 rounded-full mx-auto mt-8 mb-1" />
                </div>

                <div className="mt-4 text-center">
                  <span className="text-xs text-muted-foreground flex items-center justify-center gap-1.5">
                    <Radio className="w-3.5 h-3.5 text-emerald-500 animate-pulse" />
                    Peggy Notification Listener listens to system broadcasts
                  </span>
                </div>
              </CardContent>
            </Card>
          </div>
        </div>
      )}

      {/* TAB 3: Event History & Audit */}
      {activeTab === "audit" && (
        <Card>
          <CardHeader>
            <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
              <div>
                <CardTitle className="text-base flex items-center gap-2">
                  <History className="w-4 h-4 text-primary" />
                  Simulated Bank Event Stream
                </CardTitle>
                <CardDescription>
                  In-memory audit log of emitted webhooks and QRIS payments.
                </CardDescription>
              </div>

              <div className="flex items-center gap-2">
                <span className="text-xs text-muted-foreground font-medium">Filter Bank:</span>
                <select
                  value={selectedBankFilter}
                  onChange={(e) => setSelectedBankFilter(e.target.value)}
                  className="px-2.5 py-1 text-xs rounded-md border bg-background"
                >
                  <option value="ALL">All Banks</option>
                  {SUPPORTED_BANKS.map((b) => (
                    <option key={b.code} value={b.code}>
                      {b.code}
                    </option>
                  ))}
                </select>
              </div>
            </div>
          </CardHeader>
          <CardContent>
            {history.length === 0 ? (
              <div className="py-12 text-center text-muted-foreground text-sm">
                No simulated events emitted yet. Use the QRIS or Webhook tab to trigger events.
              </div>
            ) : (
              <div className="rounded-lg border overflow-hidden">
                <table className="w-full text-xs">
                  <thead className="bg-muted/50 border-b font-medium text-muted-foreground">
                    <tr>
                      <th className="p-3 text-left">Status</th>
                      <th className="p-3 text-left">Event ID / Bank</th>
                      <th className="p-3 text-left">Type</th>
                      <th className="p-3 text-left">Amount</th>
                      <th className="p-3 text-left">Merchant / Counterparty</th>
                      <th className="p-3 text-left">Notification Snippet</th>
                      <th className="p-3 text-left">Latency</th>
                      <th className="p-3 text-right">Action</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y">
                    {history.map((evt) => (
                      <tr key={evt.id} className="hover:bg-muted/20">
                        <td className="p-3">
                          <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded text-[10px] font-semibold bg-emerald-500/10 text-emerald-600 border border-emerald-500/20">
                            <CheckCircle2 className="w-3 h-3" />
                            {evt.responseCode} {evt.status}
                          </span>
                        </td>
                        <td className="p-3 font-mono">
                          <div className="font-semibold text-foreground">{evt.bankCode}</div>
                          <div className="text-[10px] text-muted-foreground">{evt.id}</div>
                        </td>
                        <td className="p-3 font-semibold text-foreground">
                          {evt.eventType}
                        </td>
                        <td className="p-3 font-mono font-medium">
                          Rp {Number(evt.amount || 0).toLocaleString("id-ID")}
                        </td>
                        <td className="p-3 text-foreground font-medium truncate max-w-[120px]">
                          {evt.merchantOrParty || "-"}
                        </td>
                        <td className="p-3 text-muted-foreground truncate max-w-[200px]" title={evt.formattedNotification}>
                          {evt.formattedNotification}
                        </td>
                        <td className="p-3 font-mono text-muted-foreground">
                          {evt.latencyMs}ms
                        </td>
                        <td className="p-3 text-right">
                          <Button
                            variant="ghost"
                            size="sm"
                            onClick={() => setSelectedEvent(evt)}
                            className="h-7 text-xs"
                          >
                            Inspect
                          </Button>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </CardContent>
        </Card>
      )}

      {/* Inspector Modal */}
      {selectedEvent && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="bg-background rounded-xl border max-w-lg w-full p-6 space-y-4 shadow-xl">
            <div className="flex items-center justify-between">
              <h3 className="font-bold text-base flex items-center gap-2">
                <FileCode2 className="w-4 h-4 text-primary" />
                Event Payload Inspector
              </h3>
              <Button
                variant="ghost"
                size="sm"
                onClick={() => setSelectedEvent(null)}
                className="h-7 w-7 p-0"
              >
                ✕
              </Button>
            </div>

            <div className="space-y-2 text-xs">
              <div className="flex justify-between py-1 border-b">
                <span className="text-muted-foreground">Event ID:</span>
                <CopyableId value={selectedEvent.id} label="event ID" className="font-semibold text-foreground" />
              </div>
              <div className="flex justify-between py-1 border-b">
                <span className="text-muted-foreground">Bank & Type:</span>
                <span>{selectedEvent.bankCode} • {selectedEvent.eventType}</span>
              </div>
              <div className="flex justify-between py-1 border-b">
                <span className="text-muted-foreground">Notification Body:</span>
                <span className="font-medium text-right max-w-[280px]">
                  {selectedEvent.formattedNotification}
                </span>
              </div>
            </div>

            <div className="space-y-1">
              <span className="text-xs font-semibold text-muted-foreground">Full JSON Payload:</span>
              <pre className="p-3 bg-muted rounded-md text-[11px] font-mono overflow-x-auto max-h-48">
                {JSON.stringify(selectedEvent.payload, null, 2)}
              </pre>
            </div>

            <div className="flex justify-end gap-2 pt-2">
              <Button
                variant="outline"
                size="sm"
                onClick={() => copyToClipboard(JSON.stringify(selectedEvent.payload, null, 2), "modal-copy")}
              >
                Copy JSON
              </Button>
              <Button
                size="sm"
                onClick={() => setSelectedEvent(null)}
              >
                Close
              </Button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

export default MockBankingSimulator;
