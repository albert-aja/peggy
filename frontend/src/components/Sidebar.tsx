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
  Moon,
  Sun,
  ChevronDown,
  CircleSmall,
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
  LucideIcon,
} from "lucide-react";
import { useState } from "react";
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
            icon: CircleSmall,
          },
          {
            id: "subcategories",
            labelKey: "menu.subcategories",
            href: "#/masterdata/subcategories",
            icon: CircleSmall,
          },
          {
            id: "institutions",
            labelKey: "menu.institutions",
            href: "#/masterdata/institutions",
            icon: CircleSmall,
          },
          {
            id: "masterdata-requests",
            labelKey: "menu.masterDataRequests",
            href: "#/masterdata/requests",
            icon: CircleSmall,
          },
          {
            id: "masterdata-version-history",
            label: "Version History",
            href: "#/masterdata/version-history",
            icon: CircleSmall,
          },
          {
            id: "currencies",
            labelKey: "menu.currencies",
            href: "#/masterdata/currencies",
            icon: CircleSmall,
          },
          {
            id: "countries",
            labelKey: "menu.countries",
            href: "#/masterdata/countries",
            icon: CircleSmall,
          },
          {
            id: "pocket-types",
            labelKey: "menu.pocketTypes",
            href: "#/masterdata/pocket-types",
            icon: CircleSmall,
          },
          {
            id: "merchant-data",
            labelKey: "menu.merchants",
            icon: CircleSmall,
            items: [
              {
                id: "merchants",
                labelKey: "menu.merchants",
                href: "#/masterdata/merchants",
                icon: CircleSmall,
              },
              {
                id: "merchant-tags",
                labelKey: "menu.merchantTags",
                href: "#/masterdata/merchant-tags",
                icon: CircleSmall,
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
            icon: CircleSmall,
            items: [
              {
                id: "transaction-types",
                labelKey: "menu.transactionTypes",
                href: "#/enums/transaction-types",
                icon: CircleSmall,
              },
              {
                id: "transaction-statuses",
                labelKey: "menu.transactionStatuses",
                href: "#/enums/transaction-statuses",
                icon: CircleSmall,
              },
            ],
          },
          {
            id: "recurrence-types",
            labelKey: "menu.recurrenceTypes",
            href: "#/enums/recurrence-types",
            icon: CircleSmall,
          },
          {
            id: "institution-types",
            labelKey: "menu.institutionTypes",
            href: "#/enums/institution-types",
            icon: CircleSmall,
          },
          {
            id: "notification-types",
            labelKey: "menu.notificationTypes",
            href: "#/enums/notification-types",
            icon: CircleSmall,
          },
          {
            id: "category-types",
            labelKey: "menu.categoryTypes",
            href: "#/enums/category-types",
            icon: CircleSmall,
          },
          {
            id: "recurring-statuses",
            labelKey: "menu.recurringStatuses",
            href: "#/enums/recurring-statuses",
            icon: CircleSmall,
          },
          {
            id: "notification-statuses",
            labelKey: "menu.notificationStatuses",
            href: "#/enums/notification-statuses",
            icon: CircleSmall,
          },
          {
            id: "enum-group",
            labelKey: "menu.enumGroup",
            href: "#/enums/enum-group",
            icon: CircleSmall,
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
  const iconSize = depth === 0 ? 20 : 18;

  if (hasChildren) {
    const isItemOpen = !!openItems[item.id!];
    return (
      <div>
        <button
          onClick={() => toggleItem(item.id!)}
          className="flex items-center gap-3 w-full px-4 py-2 rounded-md text-sm text-foreground hover:bg-accent hover:text-accent-foreground transition-colors justify-between"
        >
          <span className="flex items-center gap-3">
            {Icon && <Icon size={iconSize} />}
            <span>{item.label ?? (item.labelKey ? t(item.labelKey) : "")}</span>
          </span>
          <ChevronDown
            size={14}
            className={cn(
              "transition-transform",
              isItemOpen ? "rotate-180" : "",
            )}
          />
        </button>
        <div className={cn(isItemOpen ? "space-y-1 pl-4" : "hidden")}>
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
        "flex items-center gap-3 px-4 py-2 rounded-md text-sm transition-colors",
        isActive
          ? "bg-primary text-primary-foreground"
          : "text-foreground hover:bg-accent hover:text-accent-foreground",
      )}
    >
      {Icon && <Icon size={iconSize} />}
      <span>{item.label ?? (item.labelKey ? t(item.labelKey) : "")}</span>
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
  const [active, setActive] = useState("#/");
  const [openItems, setOpenItems] = useState<Record<string, boolean>>({});

  const toggleLanguage = () => {
    const next = i18n.language === "en" ? "id" : "en";
    i18n.changeLanguage(next);
    localStorage.setItem("language", next);
  };

  const toggleItem = (id: string) => {
    setOpenItems((prev) => ({ ...prev, [id]: !prev[id] }));
  };

  return (
    <>
      {/* Mobile Toggle */}
      <button
        onClick={() => setOpen(!open)}
        className="fixed top-4 left-4 z-50 lg:hidden p-2 rounded-md bg-background border border-border"
      >
        {open ? <X size={20} /> : <Menu size={20} />}
      </button>

      {/* Sidebar */}
      <aside
        className={cn(
          "fixed left-0 top-0 h-full w-64 bg-card border-r border-border transition-transform duration-300 lg:translate-x-0 flex flex-col",
          open ? "translate-x-0" : "-translate-x-full",
        )}
      >
        <div className="p-6 border-b border-border">
          <h1 className="text-2xl font-bold">Peggy</h1>
          <p className="text-sm text-muted-foreground">
            {t("sidebar.adminPanel")}
          </p>
        </div>

        <nav className="space-y-4 px-4 py-4 flex-1 overflow-y-auto sidebar-scrollbar">
          {groupedNav.map((group) => (
            <div key={group.titleKey} className="space-y-2">
              <div className="px-4 text-xs font-semibold text-muted-foreground">
                {t(group.titleKey)}
              </div>
              <div className="space-y-1">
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
          ))}
        </nav>

        <div className="p-4 border-t border-border space-y-2">
          {/* Language Toggle */}
          <button
            onClick={toggleLanguage}
            className="flex items-center gap-3 w-full px-4 py-2 rounded-md text-sm text-foreground hover:bg-accent hover:text-accent-foreground transition-colors"
          >
            <Globe size={16} />
            <span>
              {i18n.language === "en" ? "English" : "Bahasa Indonesia"}
            </span>
            <span className="ml-auto text-xs text-muted-foreground font-mono">
              {i18n.language === "en" ? "EN" : "ID"}
            </span>
          </button>

          {/* Sleek Theme Toggle */}
          <ThemeToggle variant="sidebar" />

          {admin && (
            <p className="text-xs text-muted-foreground truncate px-1">
              {admin.username}
            </p>
          )}
          {onSignOut && (
            <button
              onClick={onSignOut}
              className="flex items-center gap-3 w-full px-4 py-2 rounded-md text-sm text-foreground hover:bg-accent hover:text-accent-foreground transition-colors"
            >
              <LogOut size={16} />
              {t("sidebar.signOut")}
            </button>
          )}
        </div>
      </aside>

      {/* Mobile Overlay */}
      {open && (
        <div
          className="fixed inset-0 bg-black/50 lg:hidden"
          onClick={() => setOpen(false)}
        />
      )}
    </>
  );
}
