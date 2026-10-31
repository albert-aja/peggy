import {
  Menu,
  X,
  List,
  LogOut,
  Globe,
  Database,
  FileText,
  Settings,
  GraduationCap,
  Users as UsersIcon,
  Archive,
  FileSearch,
  FolderKanban,
  Radio,
  ChevronDown,
  Circle,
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
  LayoutDashboard,
  Search,
  Wallet,
  LucideIcon,
} from "lucide-react";
import { useState, useMemo } from "react";
import { useTranslation } from "react-i18next";
import { cn } from "../lib/utils";
import type { Admin } from "../stores/authStore";
import { ThemeToggle } from "./ThemeToggle";

interface NavItem {
  id?: string;
  label?: string;
  labelKey?: string;
  href?: string;
  icon?: LucideIcon;
  items?: NavItem[];
}

const groupedNav: { titleKey: string; items: NavItem[] }[] = [
  {
    titleKey: "sidebar.groups.overview",
    items: [
      {
        id: "dashboard",
        label: "Dashboard",
        labelKey: "dashboard.title",
        href: "#/",
        icon: LayoutDashboard,
      },
    ],
  },
  {
    titleKey: "sidebar.groups.configuration",
    items: [
      {
        id: "master-data",
        labelKey: "sidebar.item.masterData",
        icon: Database,
        items: [
          {
            id: "categories",
            labelKey: "menu.categories",
            href: "#/masterdata/categories",
            icon: Circle,
          },
          {
            id: "subcategories",
            labelKey: "menu.subcategories",
            href: "#/masterdata/subcategories",
            icon: Circle,
          },
          {
            id: "institutions",
            labelKey: "menu.institutions",
            href: "#/masterdata/institutions",
            icon: Circle,
          },
          {
            id: "masterdata-requests",
            labelKey: "menu.masterDataRequests",
            href: "#/masterdata/requests",
            icon: Circle,
          },
          {
            id: "masterdata-version-history",
            label: "Version History",
            href: "#/masterdata/version-history",
            icon: Circle,
          },
          {
            id: "currencies",
            labelKey: "menu.currencies",
            href: "#/masterdata/currencies",
            icon: Circle,
          },
          {
            id: "countries",
            labelKey: "menu.countries",
            href: "#/masterdata/countries",
            icon: Circle,
          },
          {
            id: "pocket-types",
            labelKey: "menu.pocketTypes",
            href: "#/masterdata/pocket-types",
            icon: Circle,
          },
          {
            id: "merchant-data",
            labelKey: "menu.merchants",
            icon: Circle,
            items: [
              {
                id: "merchants",
                labelKey: "menu.merchants",
                href: "#/masterdata/merchants",
                icon: Circle,
              },
              {
                id: "merchant-tags",
                labelKey: "menu.merchantTags",
                href: "#/masterdata/merchant-tags",
                icon: Circle,
              },
            ],
          },
        ],
      },
      {
        id: "enum",
        labelKey: "sidebar.item.enum",
        icon: FileText,
        items: [
          {
            id: "transaction-enums",
            labelKey: "menu.transaction",
            icon: Circle,
            items: [
              {
                id: "transaction-types",
                labelKey: "menu.transactionTypes",
                href: "#/enums/transaction-types",
                icon: Circle,
              },
              {
                id: "transaction-statuses",
                labelKey: "menu.transactionStatuses",
                href: "#/enums/transaction-statuses",
                icon: Circle,
              },
            ],
          },
          {
            id: "recurrence-types",
            labelKey: "menu.recurrenceTypes",
            href: "#/enums/recurrence-types",
            icon: Circle,
          },
          {
            id: "institution-types",
            labelKey: "menu.institutionTypes",
            href: "#/enums/institution-types",
            icon: Circle,
          },
          {
            id: "notification-types",
            labelKey: "menu.notificationTypes",
            href: "#/enums/notification-types",
            icon: Circle,
          },
          {
            id: "category-types",
            labelKey: "menu.categoryTypes",
            href: "#/enums/category-types",
            icon: Circle,
          },
          {
            id: "recurring-statuses",
            labelKey: "menu.recurringStatuses",
            href: "#/enums/recurring-statuses",
            icon: Circle,
          },
          {
            id: "notification-statuses",
            labelKey: "menu.notificationStatuses",
            href: "#/enums/notification-statuses",
            icon: Circle,
          },
          {
            id: "enum-group",
            labelKey: "menu.enumGroup",
            href: "#/enums/enum-group",
            icon: Circle,
          },
        ],
      },
    ],
  },
  {
    titleKey: "sidebar.groups.externalApi",
    items: [
      {
        id: "api-playground",
        labelKey: "sidebar.item.apiPlayground",
        href: "#/integrations/playground",
        icon: Globe,
      },
    ],
  },
  {
    titleKey: "sidebar.groups.translation",
    items: [
      {
        id: "translation",
        labelKey: "nav.translation",
        href: "#/translation",
        icon: List,
      },
    ],
  },
  {
    titleKey: "sidebar.groups.rulesConfig",
    items: [
      {
        id: "classification-rules",
        labelKey: "nav.classificationRules",
        href: "#/classification-rules",
        icon: List,
      },
    ],
  },
  {
    titleKey: "sidebar.groups.systemConfig",
    items: [
      {
        id: "education",
        labelKey: "menu.education",
        href: "#/education",
        icon: GraduationCap,
      },
      {
        id: "users",
        labelKey: "menu.users",
        href: "#/users",
        icon: UsersIcon,
      },
      {
        id: "pocket-moderation",
        labelKey: "menu.pocketModeration",
        href: "#/pocket-moderation",
        icon: FolderKanban,
      },
      {
        id: "system-notifications",
        labelKey: "menu.systemBroadcasts",
        href: "#/system-notifications",
        icon: Radio,
      },
      {
        id: "settings",
        labelKey: "nav.settings",
        href: "#/settings",
        icon: Settings,
      },
      {
        id: "rbac-matrix",
        label: "RBAC Permissions Matrix",
        href: "#/rbac-matrix",
        icon: KeyRound,
      },
      {
        id: "ephemeral-grants",
        label: "Ephemeral Grants & TTL",
        href: "#/ephemeral-grants",
        icon: Timer,
      },
    ],
  },
  {
    titleKey: "sidebar.groups.systemTools",
    items: [
      {
        id: "import-export",
        labelKey: "nav.importExport",
        href: "#/import-export",
        icon: Archive,
      },
      { id: "logs", labelKey: "nav.logs", href: "#/logs", icon: FileSearch },
      {
        id: "historical-balances",
        label: "Historical Balances",
        href: "#/historical-balances",
        icon: Database,
      },
      {
        id: "redis-cache",
        label: "Redis Cache Inspector",
        href: "#/redis-cache",
        icon: Server,
      },
      {
        id: "websocket-telemetry",
        label: "WebSocket Telemetry",
        href: "#/websocket-telemetry",
        icon: Activity,
      },
      {
        id: "scheduled-jobs",
        label: "Scheduled Jobs Console",
        href: "#/scheduled-jobs",
        icon: Clock,
      },
      {
        id: "mock-banking-simulator",
        label: "Mock Banking Simulator",
        href: "#/mock-banking-simulator",
        icon: QrCode,
      },
      {
        id: "sla-probes",
        label: "Synthetic SLA & Latency Probes",
        href: "#/sla-probes",
        icon: Gauge,
      },
      {
        id: "data-quality",
        label: "Data Quality Center",
        href: "#/data-quality",
        icon: ShieldCheck,
      },
      {
        id: "fraud-review",
        label: "Behavioral Fraud Review",
        href: "#/fraud-review",
        icon: ShieldAlert,
      },
      {
        id: "feature-flags",
        label: "Feature Flags & Remote Config",
        href: "#/feature-flags",
        icon: Sliders,
      },
      {
        id: "module-registry",
        label: "Module & Extension Center",
        href: "#/module-registry",
        icon: Package,
      },
    ],
  },
];

interface NavItemComponentProps {
  item: NavItem;
  active: string;
  setActive: (href: string) => void;
  setOpen: (open: boolean) => void;
  openItems: Record<string, boolean>;
  toggleItem: (id: string) => void;
  depth?: number;
}

function NavItemComponent({
  item,
  active,
  setActive,
  setOpen,
  openItems,
  toggleItem,
  depth = 0,
}: NavItemComponentProps) {
  const { t } = useTranslation();
  const Icon = item.icon;
  const hasChildren = !!item.items?.length;
  const itemLabel = item.label ?? (item.labelKey ? t(item.labelKey) : "");

  if (hasChildren) {
    const isItemOpen = !!openItems[item.id!];
    return (
      <div className="space-y-0.5">
        <button
          type="button"
          onClick={() => toggleItem(item.id!)}
          className="flex items-center gap-2.5 w-full px-2.5 py-1.5 rounded-lg text-xs font-medium text-muted-foreground hover:text-foreground hover:bg-muted/50 transition-colors justify-between cursor-pointer"
        >
          <span className="flex items-center gap-2.5 min-w-0">
            {Icon && (
              <Icon
                size={depth === 0 ? 15 : 6}
                className={depth === 0 ? "shrink-0 text-muted-foreground/80" : "shrink-0 opacity-40"}
              />
            )}
            <span className="truncate">{itemLabel}</span>
          </span>
          <ChevronDown
            size={13}
            className={cn(
              "text-muted-foreground/60 transition-transform shrink-0",
              isItemOpen ? "rotate-180" : "",
            )}
          />
        </button>
        {isItemOpen && (
          <div className="space-y-0.5 pl-3 border-l border-border/40 ml-4 my-0.5">
            {item.items!.map((sub) => (
              <NavItemComponent
                key={sub.id ?? sub.href}
                item={sub}
                active={active}
                setActive={setActive}
                setOpen={setOpen}
                openItems={openItems}
                toggleItem={toggleItem}
                depth={depth + 1}
              />
            ))}
          </div>
        )}
      </div>
    );
  }

  const isActive = active === item.href;
  return (
    <a
      href={item.href}
      onClick={() => {
        setActive(item.href || "#/");
        setOpen(false);
      }}
      className={cn(
        "flex items-center gap-2.5 px-2.5 py-1.5 rounded-lg text-xs font-medium transition-all duration-150 cursor-pointer",
        isActive
          ? "bg-primary/10 text-primary font-semibold shadow-2xs dark:bg-primary/15"
          : "text-muted-foreground hover:text-foreground hover:bg-muted/50",
      )}
    >
      {Icon && (
        <Icon
          size={depth === 0 ? 15 : 6}
          className={cn(
            "shrink-0",
            isActive
              ? "text-primary"
              : depth === 0
              ? "text-muted-foreground/80"
              : "opacity-40",
          )}
        />
      )}
      <span className="truncate">{itemLabel}</span>
      {isActive && (
        <span className="ml-auto w-1.5 h-1.5 rounded-full bg-primary shrink-0" />
      )}
    </a>
  );
}

interface SidebarProps {
  onSignOut: () => void;
  admin: Admin | null;
}

export function Sidebar({ onSignOut, admin }: SidebarProps) {
  const { t, i18n } = useTranslation();
  const [open, setOpen] = useState(true);
  const [active, setActive] = useState(window.location.hash || "#/");
  const [openItems, setOpenItems] = useState<Record<string, boolean>>({
    "master-data": true,
  });
  const [filterText, setFilterText] = useState("");

  const toggleLanguage = () => {
    const next = i18n.language === "en" ? "id" : "en";
    i18n.changeLanguage(next);
    localStorage.setItem("language", next);
  };

  const toggleItem = (id: string) => {
    setOpenItems((prev) => ({ ...prev, [id]: !prev[id] }));
  };

  // Flattened search for filter
  const allLeafItems = useMemo(() => {
    const leaves: { group: string; item: NavItem }[] = [];
    const extract = (groupTitle: string, items: NavItem[]) => {
      for (const item of items) {
        if (item.items && item.items.length) {
          extract(groupTitle, item.items);
        } else if (item.href) {
          leaves.push({ group: groupTitle, item });
        }
      }
    };
    for (const g of groupedNav) {
      extract(t(g.titleKey), g.items);
    }
    return leaves;
  }, [t]);

  const filteredLeaves = useMemo(() => {
    if (!filterText.trim()) return null;
    const lower = filterText.toLowerCase().trim();
    return allLeafItems.filter((entry) => {
      const label = entry.item.label ?? (entry.item.labelKey ? t(entry.item.labelKey) : "");
      return label.toLowerCase().includes(lower) || entry.group.toLowerCase().includes(lower);
    });
  }, [allLeafItems, filterText, t]);

  return (
    <>
      {/* Mobile Toggle Button */}
      <button
        onClick={() => setOpen(!open)}
        className="fixed top-3 left-3 z-50 lg:hidden p-2 rounded-lg bg-card border border-border/70 shadow-xs cursor-pointer text-foreground"
        aria-label="Toggle navigation menu"
      >
        {open ? <X size={18} /> : <Menu size={18} />}
      </button>

      {/* Sidebar Container */}
      <aside
        className={cn(
          "fixed left-0 top-0 h-full w-64 bg-card/95 backdrop-blur-md border-r border-border/60 transition-transform duration-200 lg:translate-x-0 flex flex-col z-40 select-none shadow-xs",
          open ? "translate-x-0" : "-translate-x-full",
        )}
      >
        {/* Brand Header */}
        <div className="px-5 py-4 border-b border-border/50 flex items-center justify-between">
          <div className="flex items-center gap-3">
            <div className="flex h-8 w-8 items-center justify-center rounded-xl bg-gradient-to-br from-primary to-cyan-500 text-white shadow-xs">
              <Wallet size={16} />
            </div>
            <div>
              <div className="flex items-center gap-1.5 leading-none">
                <span className="font-bold tracking-tight text-base text-foreground font-baloo">
                  Peggy
                </span>
                <span className="px-1.5 py-0.5 rounded text-[9px] font-mono font-bold bg-primary/10 text-primary border border-primary/20 leading-none">
                  ADMIN
                </span>
              </div>
              <p className="text-[10px] text-muted-foreground mt-0.5 font-medium">
                Money Management Hub
              </p>
            </div>
          </div>
        </div>

        {/* Quick Menu Filter */}
        <div className="px-3 pt-3 pb-1">
          <div className="relative flex items-center">
            <Search size={13} className="absolute left-2.5 text-muted-foreground/60 pointer-events-none" />
            <input
              type="text"
              value={filterText}
              onChange={(e) => setFilterText(e.target.value)}
              placeholder="Quick filter menu..."
              className="w-full bg-muted/40 hover:bg-muted/60 focus:bg-background border border-border/60 rounded-lg pl-8 pr-7 py-1.5 text-xs text-foreground placeholder:text-muted-foreground/60 outline-none transition-colors"
            />
            {filterText && (
              <button
                type="button"
                onClick={() => setFilterText("")}
                className="absolute right-2 text-muted-foreground/60 hover:text-foreground p-0.5 rounded"
              >
                <X size={12} />
              </button>
            )}
          </div>
        </div>

        {/* Navigation List */}
        <nav className="space-y-4 px-3 py-2 flex-1 overflow-y-auto sidebar-scrollbar">
          {filteredLeaves ? (
            <div className="space-y-1">
              <div className="px-2 text-[10px] font-bold uppercase tracking-wider text-muted-foreground/70">
                Matches ({filteredLeaves.length})
              </div>
              {filteredLeaves.map(({ group, item }) => {
                const isActive = active === item.href;
                const Icon = item.icon || Circle;
                const label = item.label ?? (item.labelKey ? t(item.labelKey) : "");
                return (
                  <a
                    key={item.href}
                    href={item.href}
                    onClick={() => {
                      setActive(item.href || "#/");
                      setOpen(false);
                      setFilterText("");
                    }}
                    className={cn(
                      "flex items-center gap-2.5 px-2.5 py-1.5 rounded-lg text-xs font-medium transition-colors cursor-pointer",
                      isActive
                        ? "bg-primary/10 text-primary font-semibold shadow-2xs"
                        : "text-muted-foreground hover:text-foreground hover:bg-muted/50",
                    )}
                  >
                    <Icon size={14} className={isActive ? "text-primary" : "text-muted-foreground/80"} />
                    <div className="flex flex-col min-w-0">
                      <span className="truncate">{label}</span>
                      <span className="text-[9px] text-muted-foreground/60 truncate uppercase font-mono">
                        {group}
                      </span>
                    </div>
                  </a>
                );
              })}
            </div>
          ) : (
            groupedNav.map((group) => (
              <div key={group.titleKey} className="space-y-1">
                <div className="px-2.5 text-[10px] font-bold uppercase tracking-wider text-muted-foreground/60">
                  {t(group.titleKey)}
                </div>
                <div className="space-y-0.5">
                  {group.items.map((item) => (
                    <NavItemComponent
                      key={item.id ?? item.href}
                      item={item}
                      active={active}
                      setActive={setActive}
                      setOpen={setOpen}
                      openItems={openItems}
                      toggleItem={toggleItem}
                    />
                  ))}
                </div>
              </div>
            ))
          )}
        </nav>

        {/* Footer Settings & Account */}
        <div className="p-3 border-t border-border/50 space-y-2 bg-card/60">
          {/* Language Toggle Pill */}
          <button
            type="button"
            onClick={toggleLanguage}
            className="flex items-center gap-2.5 w-full px-2.5 py-1.5 rounded-lg text-xs font-medium text-muted-foreground hover:text-foreground hover:bg-muted/50 transition-colors cursor-pointer"
          >
            <Globe size={14} className="shrink-0" />
            <span className="truncate">
              {i18n.language === "en" ? "English" : "Bahasa Indonesia"}
            </span>
            <span className="ml-auto text-[10px] text-muted-foreground font-mono font-bold uppercase">
              {i18n.language === "en" ? "EN" : "ID"}
            </span>
          </button>

          {/* Theme Toggle Component */}
          <ThemeToggle variant="sidebar" />

          {/* User Profile Card */}
          {admin && (
            <div className="pt-2 border-t border-border/40 flex items-center justify-between px-1">
              <div className="flex items-center gap-2 min-w-0">
                <div className="flex h-6 w-6 items-center justify-center rounded-md bg-primary/10 text-primary text-[11px] font-bold shrink-0">
                  {admin.username ? admin.username.charAt(0).toUpperCase() : "A"}
                </div>
                <div className="flex flex-col min-w-0">
                  <span className="text-xs font-medium text-foreground truncate max-w-[110px]">
                    {admin.username}
                  </span>
                  <span className="text-[9px] text-muted-foreground font-mono uppercase">
                    Admin
                  </span>
                </div>
              </div>
              {onSignOut && (
                <button
                  type="button"
                  onClick={onSignOut}
                  className="p-1.5 rounded-md text-muted-foreground hover:text-destructive hover:bg-destructive/10 transition-colors cursor-pointer"
                  title={t("sidebar.signOut")}
                >
                  <LogOut size={14} />
                </button>
              )}
            </div>
          )}
        </div>
      </aside>

      {/* Mobile Overlay */}
      {open && (
        <div
          className="fixed inset-0 bg-black/50 backdrop-blur-xs z-30 lg:hidden"
          onClick={() => setOpen(false)}
        />
      )}
    </>
  );
}
