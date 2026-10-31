import { useState, useEffect, useRef, useMemo, type KeyboardEvent } from "react";
import {
  Search,
  Database,
  FileText,
  Settings,
  GraduationCap,
  Users as UsersIcon,
  Archive,
  FileSearch,
  FolderKanban,
  Radio,
  Server,
  Activity,
  Clock,
  QrCode,
  Gauge,
  ShieldCheck,
  ShieldAlert,
  KeyRound,
  Timer,
  Sliders,
  Package,
  Globe,
  Sun,
  Moon,
  Home,
  X,
  CornerDownLeft,
  LucideIcon,
} from "lucide-react";
import { useTranslation } from "react-i18next";
import { useThemeStore } from "../stores/themeStore";

interface CommandItem {
  id: string;
  title: string;
  category: string;
  href?: string;
  icon: LucideIcon;
  action?: () => void;
  keywords?: string[];
}

interface CommandPaletteProps {
  isOpen: boolean;
  onClose: () => void;
  onNavigate: (href: string) => void;
}

export function CommandPalette({ isOpen, onClose, onNavigate }: CommandPaletteProps) {
  const { t, i18n } = useTranslation();
  const { setTheme, theme } = useThemeStore();
  const [query, setQuery] = useState("");
  const [selectedIndex, setSelectedIndex] = useState(0);
  const inputRef = useRef<HTMLInputElement>(null);
  const listRef = useRef<HTMLDivElement>(null);

  const commandItems: CommandItem[] = useMemo(
    () => [
      {
        id: "nav-dashboard",
        title: "Dashboard Overview",
        category: "Navigation",
        href: "#/",
        icon: Home,
        keywords: ["home", "stats", "overview", "kpi"],
      },
      // Master Data
      {
        id: "nav-categories",
        title: "Categories",
        category: "Master Data",
        href: "#/masterdata/categories",
        icon: Database,
        keywords: ["expense", "income", "groups"],
      },
      {
        id: "nav-subcategories",
        title: "Subcategories",
        category: "Master Data",
        href: "#/masterdata/subcategories",
        icon: Database,
        keywords: ["child", "classification"],
      },
      {
        id: "nav-institutions",
        title: "Institutions & Banks",
        category: "Master Data",
        href: "#/masterdata/institutions",
        icon: Database,
        keywords: ["banks", "wallets", "financial providers"],
      },
      {
        id: "nav-requests",
        title: "Master Data Requests",
        category: "Master Data",
        href: "#/masterdata/requests",
        icon: Database,
        keywords: ["approvals", "pending", "user submissions"],
      },
      {
        id: "nav-version-history",
        title: "Master Data Version History",
        category: "Master Data",
        href: "#/masterdata/version-history",
        icon: Database,
        keywords: ["rollback", "audit", "snapshots"],
      },
      {
        id: "nav-currencies",
        title: "Currencies & FX Rates",
        category: "Master Data",
        href: "#/masterdata/currencies",
        icon: Database,
        keywords: ["fx", "exchange", "usd", "idr"],
      },
      {
        id: "nav-countries",
        title: "Countries & Jurisdictions",
        category: "Master Data",
        href: "#/masterdata/countries",
        icon: Database,
        keywords: ["regions", "iso", "locale"],
      },
      {
        id: "nav-pocket-types",
        title: "Pocket Types",
        category: "Master Data",
        href: "#/masterdata/pocket-types",
        icon: Database,
        keywords: ["envelopes", "savings", "daily", "budget"],
      },
      {
        id: "nav-merchants",
        title: "Verified Merchants",
        category: "Master Data",
        href: "#/masterdata/merchants",
        icon: Database,
        keywords: ["vendors", "stores", "outlets"],
      },
      {
        id: "nav-merchant-tags",
        title: "Merchant Tags",
        category: "Master Data",
        href: "#/masterdata/merchant-tags",
        icon: Database,
        keywords: ["tags", "labels"],
      },
      // Enums
      {
        id: "nav-enums-tx-type",
        title: "Transaction Types",
        category: "Dynamic Enums",
        href: "#/enums/transaction-types",
        icon: FileText,
      },
      {
        id: "nav-enums-tx-status",
        title: "Transaction Statuses",
        category: "Dynamic Enums",
        href: "#/enums/transaction-statuses",
        icon: FileText,
      },
      {
        id: "nav-enums-category-type",
        title: "Category Types",
        category: "Dynamic Enums",
        href: "#/enums/category-types",
        icon: FileText,
      },
      {
        id: "nav-enums-pocket-recurrence",
        title: "Recurrence Types",
        category: "Dynamic Enums",
        href: "#/enums/recurrence-types",
        icon: FileText,
      },
      {
        id: "nav-enums-group",
        title: "Classification Enum Groups",
        category: "Dynamic Enums",
        href: "#/enums/enum-group",
        icon: FileText,
      },
      // Observability & System Tools
      {
        id: "nav-historical-balances",
        title: "Historical Balance Monitor",
        category: "System Tools & Telemetry",
        href: "#/historical-balances",
        icon: Database,
        keywords: ["snapshots", "audit room", "ledger verification"],
      },
      {
        id: "nav-redis-cache",
        title: "Redis Cache Inspector",
        category: "System Tools & Telemetry",
        href: "#/redis-cache",
        icon: Server,
        keywords: ["keys", "ttl", "memory", "invalidation"],
      },
      {
        id: "nav-websocket-telemetry",
        title: "WebSocket Telemetry & Presence",
        category: "System Tools & Telemetry",
        href: "#/websocket-telemetry",
        icon: Activity,
        keywords: ["stomp", "realtime", "sockets"],
      },
      {
        id: "nav-scheduled-jobs",
        title: "Scheduled Jobs & Automations",
        category: "System Tools & Telemetry",
        href: "#/scheduled-jobs",
        icon: Clock,
        keywords: ["cron", "tasks", "digests", "snapshots"],
      },
      {
        id: "nav-mock-banking",
        title: "Mock Banking & QRIS 2.0 Simulator",
        category: "System Tools & Telemetry",
        href: "#/mock-banking-simulator",
        icon: QrCode,
        keywords: ["simulated clearing", "qris", "virtual payload"],
      },
      {
        id: "nav-sla-probes",
        title: "Synthetic SLA & Health Probes",
        category: "System Tools & Telemetry",
        href: "#/sla-probes",
        icon: Gauge,
        keywords: ["uptime", "latency percentiles", "p95", "p99"],
      },
      {
        id: "nav-data-quality",
        title: "Financial Data Quality Center",
        category: "System Tools & Telemetry",
        href: "#/data-quality",
        icon: ShieldCheck,
        keywords: ["integrity", "orphans", "discrepancies", "duplicates"],
      },
      {
        id: "nav-fraud-review",
        title: "Behavioral Fraud Review Center",
        category: "Governance & Security",
        href: "#/fraud-review",
        icon: ShieldAlert,
        keywords: ["advisory", "anomaly score", "odd hour", "velocity burst"],
      },
      {
        id: "nav-rbac",
        title: "RBAC Permissions Matrix",
        category: "Governance & Security",
        href: "#/rbac-matrix",
        icon: KeyRound,
        keywords: ["roles", "least privilege", "authorizations"],
      },
      {
        id: "nav-ephemeral-grants",
        title: "Ephemeral Grants & TTL Delegation",
        category: "Governance & Security",
        href: "#/ephemeral-grants",
        icon: Timer,
        keywords: ["temporary access", "time-bound", "elevations"],
      },
      {
        id: "nav-feature-flags",
        title: "Feature Flags & Remote Config",
        category: "Governance & Security",
        href: "#/feature-flags",
        icon: Sliders,
        keywords: ["kill switches", "rollouts", "hash bucketing"],
      },
      {
        id: "nav-module-registry",
        title: "Module Registry & Extension Center",
        category: "Governance & Security",
        href: "#/module-registry",
        icon: Package,
        keywords: ["dynamic assets", "feature packs", "on-demand"],
      },
      {
        id: "nav-api-playground",
        title: "Interactive API Playground",
        category: "System Tools & Telemetry",
        href: "#/integrations/playground",
        icon: Globe,
        keywords: ["rest", "endpoints", "test lab"],
      },
      {
        id: "nav-settings",
        title: "Console Settings & Appearance",
        category: "Configuration",
        href: "#/settings",
        icon: Settings,
        keywords: ["theme", "language", "preferences"],
      },
      // Quick Theme Actions
      {
        id: "act-theme-light",
        title: "Switch Theme: Clean Light",
        category: "Quick Actions",
        icon: Sun,
        action: () => setTheme("light"),
        keywords: ["appearance", "white", "day"],
      },
      {
        id: "act-theme-dark",
        title: "Switch Theme: Sleek Dark",
        category: "Quick Actions",
        icon: Moon,
        action: () => setTheme("dark"),
        keywords: ["appearance", "night", "dark mode"],
      },
      {
        id: "act-theme-midnight",
        title: "Switch Theme: Midnight NOC (OLED Black)",
        category: "Quick Actions",
        icon: Activity,
        action: () => setTheme("midnight"),
        keywords: ["appearance", "noc", "low-light"],
      },
      {
        id: "act-lang-toggle",
        title: `Switch Language: ${i18n.language === "en" ? "Bahasa Indonesia" : "English"}`,
        category: "Quick Actions",
        icon: Globe,
        action: () => {
          const next = i18n.language === "en" ? "id" : "en";
          i18n.changeLanguage(next);
          localStorage.setItem("language", next);
        },
        keywords: ["language", "locale", "terjemahan", "indonesia", "english"],
      },
    ],
    [i18n, setTheme]
  );

  const filteredItems = useMemo(() => {
    if (!query.trim()) return commandItems;
    const lower = query.toLowerCase().trim();
    return commandItems.filter(
      (item) =>
        item.title.toLowerCase().includes(lower) ||
        item.category.toLowerCase().includes(lower) ||
        item.keywords?.some((k) => k.toLowerCase().includes(lower))
    );
  }, [commandItems, query]);

  useEffect(() => {
    if (isOpen) {
      setQuery("");
      setSelectedIndex(0);
      setTimeout(() => inputRef.current?.focus(), 50);
    }
  }, [isOpen]);

  useEffect(() => {
    setSelectedIndex(0);
  }, [query]);

  // Scroll selected into view
  useEffect(() => {
    if (listRef.current) {
      const activeEl = listRef.current.children[selectedIndex] as HTMLElement;
      if (activeEl && typeof activeEl.scrollIntoView === "function") {
        activeEl.scrollIntoView({ block: "nearest" });
      }
    }
  }, [selectedIndex]);

  const handleSelect = (item: CommandItem) => {
    if (item.action) {
      item.action();
      onClose();
    } else if (item.href) {
      onNavigate(item.href);
      onClose();
    }
  };

  const handleKeyDown = (e: KeyboardEvent<HTMLInputElement>) => {
    if (e.key === "ArrowDown") {
      e.preventDefault();
      setSelectedIndex((prev) => (prev + 1) % filteredItems.length);
    } else if (e.key === "ArrowUp") {
      e.preventDefault();
      setSelectedIndex((prev) => (prev - 1 + filteredItems.length) % filteredItems.length);
    } else if (e.key === "Enter") {
      e.preventDefault();
      if (filteredItems[selectedIndex]) {
        handleSelect(filteredItems[selectedIndex]);
      }
    } else if (e.key === "Escape") {
      e.preventDefault();
      onClose();
    }
  };

  if (!isOpen) return null;

  return (
    <div className="fixed inset-0 z-50 flex items-start justify-center pt-16 sm:pt-24 p-4">
      {/* Backdrop */}
      <div
        className="fixed inset-0 bg-black/60 backdrop-blur-xs transition-opacity animate-in fade-in duration-150"
        onClick={onClose}
      />

      {/* Palette Container */}
      <div className="relative w-full max-w-xl rounded-2xl border border-border/70 bg-card text-card-foreground shadow-2xl overflow-hidden z-10 animate-in zoom-in-95 duration-150">
        {/* Search Input Bar */}
        <div className="flex items-center gap-3 px-4 py-3.5 border-b border-border/60 bg-card">
          <Search size={18} className="text-muted-foreground/70 shrink-0" />
          <input
            ref={inputRef}
            type="text"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            onKeyDown={handleKeyDown}
            placeholder="Search commands, master data, or tools... (↑↓ to navigate)"
            className="flex-1 bg-transparent text-sm text-foreground placeholder:text-muted-foreground/60 outline-none border-none"
          />
          {query && (
            <button
              type="button"
              onClick={() => setQuery("")}
              className="text-muted-foreground/60 hover:text-foreground p-1 rounded-md"
            >
              <X size={14} />
            </button>
          )}
          <kbd className="hidden sm:inline-flex items-center gap-0.5 px-2 py-0.5 text-[10px] font-mono text-muted-foreground/80 bg-muted/50 border border-border/60 rounded">
            ESC
          </kbd>
        </div>

        {/* Results List */}
        <div
          ref={listRef}
          className="max-h-[380px] overflow-y-auto p-2 sidebar-scrollbar divide-y divide-transparent"
        >
          {filteredItems.length === 0 ? (
            <div className="py-12 text-center text-sm text-muted-foreground">
              No results found for &ldquo;<span className="text-foreground font-medium">{query}</span>&rdquo;
            </div>
          ) : (
            filteredItems.map((item, index) => {
              const isSelected = index === selectedIndex;
              const Icon = item.icon;
              return (
                <div
                  key={item.id}
                  onClick={() => handleSelect(item)}
                  onMouseEnter={() => setSelectedIndex(index)}
                  className={`flex items-center justify-between px-3.5 py-2.5 rounded-xl cursor-pointer text-sm transition-all duration-100 ${
                    isSelected
                      ? "bg-primary text-primary-foreground font-medium shadow-xs"
                      : "text-foreground hover:bg-muted/40"
                  }`}
                >
                  <div className="flex items-center gap-3 min-w-0">
                    <div
                      className={`p-1.5 rounded-lg shrink-0 ${
                        isSelected
                          ? "bg-primary-foreground/20 text-primary-foreground"
                          : "bg-muted text-muted-foreground"
                      }`}
                    >
                      <Icon size={16} />
                    </div>
                    <div className="flex flex-col truncate">
                      <span className="truncate">{item.title}</span>
                      <span
                        className={`text-[10px] uppercase tracking-wider ${
                          isSelected ? "text-primary-foreground/80" : "text-muted-foreground/70"
                        }`}
                      >
                        {item.category}
                      </span>
                    </div>
                  </div>

                  <div className="flex items-center gap-2 shrink-0">
                    {isSelected && (
                      <span className="flex items-center gap-1 text-[11px] opacity-90 font-mono">
                        <span>Select</span>
                        <CornerDownLeft size={12} />
                      </span>
                    )}
                  </div>
                </div>
              );
            })
          )}
        </div>

        {/* Footer Shortcut Bar */}
        <div className="px-4 py-2 border-t border-border/60 bg-muted/20 text-[11px] text-muted-foreground flex items-center justify-between">
          <span>
            {filteredItems.length} {filteredItems.length === 1 ? "result" : "results"}
          </span>
          <div className="flex items-center gap-3">
            <span>↑↓ Navigate</span>
            <span>↵ Select</span>
            <span>Esc Close</span>
          </div>
        </div>
      </div>
    </div>
  );
}
