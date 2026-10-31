import { EducationManagement } from "./pages/education/EducationManagement";
import { Users } from "./pages/Users";
import { PocketModeration } from "./pages/PocketModeration";
import { SystemNotifications } from "./pages/SystemNotifications";
import { useState, useEffect } from "react";
import { Sidebar } from "./components/Sidebar";
import { Dashboard } from "./pages/Dashboard";
import { Categories } from "./pages/masterdata/Categories";
import { PocketTypes } from "./pages/masterdata/PocketTypes";
import { Institutions } from "./pages/masterdata/Institutions";
import { MasterDataRequests } from "./pages/masterdata/MasterDataRequests";
import { MasterDataVersionHistory } from "./pages/masterdata/MasterDataVersionHistory";
import { Currencies } from "./pages/masterdata/Currencies";
import { Countries } from "./pages/masterdata/Countries";
import { TransactionType } from "./pages/enums/TransactionType";
import { RecurrenceType } from "./pages/enums/RecurrenceType";
import { InstitutionTypes } from "./pages/enums/InstitutionTypes";
import { NotificationTypes } from "./pages/enums/NotificationTypes";
import { CategoryTypes } from "./pages/enums/CategoryTypes";
import { TransactionStatus } from "./pages/enums/TransactionStatus";
import { RecurringStatus } from "./pages/enums/RecurringStatus";
import { NotificationStatus } from "./pages/enums/NotificationStatus";
import { EnumGroupPage } from "./pages/enums/EnumGroup";
import { Translations } from "./pages/Translations";
import { Subcategories } from "./pages/masterdata/Subcategories";
import { TransactionSchema } from "./pages/TransactionSchema";
import { MetadataSchema } from "./pages/MetadataSchema";
import { Tags } from "./pages/masterdata/Tags";
import { Merchants } from "./pages/masterdata/Merchants";
import { MerchantTags } from "./pages/masterdata/MerchantTags";
import { ClassificationRules } from "./pages/ClassificationRules";
import { Settings } from "./pages/Settings";
import { ImportExport } from "./pages/ImportExport";
import { Logs } from "./pages/Logs";
import { HistoricalBalanceMonitor } from "./pages/HistoricalBalanceMonitor";
import { RedisCacheInspector } from "./pages/RedisCacheInspector";
import { WebSocketTelemetry } from "./pages/WebSocketTelemetry";
import { ScheduledJobsConsole } from "./pages/ScheduledJobsConsole";
import { MockBankingSimulator } from "./pages/MockBankingSimulator";
import { SlaProbeMonitor } from "./pages/SlaProbeMonitor";
import { DataQualityCenter } from "./pages/DataQualityCenter";
import { BehavioralFraudReviewCenter } from "./pages/BehavioralFraudReviewCenter";
import { RbacMatrix } from "./pages/RbacMatrix";
import { EphemeralGrants } from "./pages/EphemeralGrants";
import { FeatureFlagsHub } from "./pages/FeatureFlagsHub";
import { ModuleRegistryHub } from "./pages/ModuleRegistryHub";
import { Login } from "./pages/Login";
import { ApiPlayground } from "./pages/integrations/ApiPlayground";
import { useAuthStore } from "./stores/authStore";
import { useThemeStore } from "./stores/themeStore";
import { useMaintenanceStore } from "./stores/maintenanceStore";
import { ToastProvider } from "./components/Toast";
import { TopBar } from "./components/TopBar";
import { CommandPalette } from "./components/CommandPalette";
import { AlertTriangle, Power } from "lucide-react";
import { useUnsavedChangesStore } from "./stores/unsavedChangesStore";
import "./App.css";

function App() {
  const [route, setRoute] = useState<string>(window.location.hash || "#/");
  const [isCommandPaletteOpen, setIsCommandPaletteOpen] = useState(false);
  const { token, admin, loading, init, signOut } = useAuthStore();
  const { init: initTheme } = useThemeStore();
  const {
    state: maintenanceState,
    toggle: toggleMaintenance,
    fetchStatus: fetchMaintenanceStatus,
  } = useMaintenanceStore();

  useEffect(() => {
    initTheme();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  useEffect(() => {
    init();
    fetchMaintenanceStatus();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  useEffect(() => {
    const handleGlobalKeyDown = (e: globalThis.KeyboardEvent) => {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "k") {
        e.preventDefault();
        setIsCommandPaletteOpen((prev) => !prev);
      }
    };
    window.addEventListener("keydown", handleGlobalKeyDown);
    return () => window.removeEventListener("keydown", handleGlobalKeyDown);
  }, []);

  useEffect(() => {
    const handleHashChange = () => {
      const isDirty = useUnsavedChangesStore.getState().isAnyDirty;
      const targetHash = window.location.hash || "#/";
      if (isDirty && targetHash !== route) {
        const confirmLeave = window.confirm(
          "You have uncommitted changes in an active form. Are you sure you want to discard your edits and navigate away?"
        );
        if (!confirmLeave) {
          window.location.hash = route;
          return;
        }
        useUnsavedChangesStore.getState().resetAll();
      }
      setRoute(targetHash);
    };

    window.addEventListener("hashchange", handleHashChange);
    return () => window.removeEventListener("hashchange", handleHashChange);
  }, [route]);

  if (loading) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-background">
        <p className="text-muted-foreground text-sm">Loading…</p>
      </div>
    );
  }

  if (!token) {
    return <Login />;
  }

  const renderPage = () => {
    const routePath = (route.split("?")[0] || "#/").toLowerCase();
    switch (routePath) {
      case "#/transaction-schema":
        return <TransactionSchema />;
      case "#/metadata-schema":
        return <MetadataSchema />;
      case "#/tags":
        return <Tags />;
      case "#/classification-rules":
        return <ClassificationRules />;
      case "#/settings":
        return <Settings />;
      case "#/import-export":
        return <ImportExport />;
      case "#/education":
      case "#/education/paths":
        return <EducationManagement />;
      case "#/users":
        return <Users />;
      case "#/pockets":
      case "#/pocket-moderation":
        return <PocketModeration />;
      case "#/system-notifications":
      case "#/broadcasts":
        return <SystemNotifications />;
      case "#/logs":
        return <Logs />;
      case "#/categories":
      case "#/masterdata/categories":
        return <Categories />;
      case "#/pocket-types":
      case "#/masterdata/pocket-type":
      case "#/masterdata/pocket-types":
        return <PocketTypes />;
      case "#/institutions":
      case "#/masterdata/institutions":
        return <Institutions />;
      case "#/requests":
      case "#/masterdata/requests":
        return <MasterDataRequests />;
      case "#/masterdata/version-history":
        return <MasterDataVersionHistory />;
      case "#/currencies":
      case "#/masterdata/currencies":
        return <Currencies />;
      case "#/masterdata/countries":
        return <Countries />;
      case "#/subcategories":
      case "#/masterdata/subcategories":
        return <Subcategories />;
      case "#/masterdata/merchants":
        return <Merchants />;
      case "#/masterdata/merchant-tags":
        return <MerchantTags />;
      case "#/enums/transaction-type":
        return <TransactionType />;
      case "#/enums/recurrence-type":
        return <RecurrenceType />;
      case "#/institution-types":
      case "#/enums/institution-type":
        return <InstitutionTypes />;
      case "#/enums/notification-type":
        return <NotificationTypes />;
      case "#/enums/category-type":
        return <CategoryTypes />;
      case "#/enums/transaction-status":
        return <TransactionStatus />;
      case "#/enums/recurring-status":
        return <RecurringStatus />;
      case "#/enums/notification-status":
        return <NotificationStatus />;
      case "#/enums/enum-group":
        return <EnumGroupPage />;
      case "#/translation":
        return <Translations />;
      case "#/integrations/playground":
        return <ApiPlayground />;
      case "#/historical-balances":
      case "#/system-tools/historical-balances":
        return <HistoricalBalanceMonitor />;
      case "#/redis-cache":
      case "#/system-tools/redis-cache":
        return <RedisCacheInspector />;
      case "#/websocket-telemetry":
      case "#/system-tools/websocket-telemetry":
        return <WebSocketTelemetry />;
      case "#/scheduled-jobs":
      case "#/system-tools/scheduled-jobs":
        return <ScheduledJobsConsole />;
      case "#/mock-banking-simulator":
      case "#/system-tools/mock-banking-simulator":
        return <MockBankingSimulator />;
      case "#/sla-probes":
      case "#/system-tools/sla-probes":
        return <SlaProbeMonitor />;
      case "#/data-quality":
      case "#/system-tools/data-quality":
        return <DataQualityCenter />;
      case "#/fraud-review":
      case "#/system-tools/fraud-review":
      case "#/security/fraud-review":
        return <BehavioralFraudReviewCenter />;
      case "#/rbac-matrix":
      case "#/security/rbac-matrix":
        return <RbacMatrix />;
      case "#/ephemeral-grants":
      case "#/security/ephemeral-grants":
      case "#/rbac/ephemeral-grants":
        return <EphemeralGrants />;
      case "#/feature-flags":
      case "#/system-tools/feature-flags":
        return <FeatureFlagsHub />;
      case "#/module-registry":
      case "#/system-tools/module-registry":
        return <ModuleRegistryHub />;
      case "#/":
      default:
        return <Dashboard />;
    }
  };

  return (
    <ToastProvider>
      <div className="flex h-screen bg-background">
        <Sidebar onSignOut={signOut} admin={admin} />

        <main className="flex-1 overflow-auto lg:ml-64 flex flex-col bg-background">
          <TopBar
            admin={admin}
            onSignOut={signOut}
            route={route}
            onOpenCommandPalette={() => setIsCommandPaletteOpen(true)}
          />
          {maintenanceState.enabled && (
            <div className="bg-destructive/15 text-destructive border-b border-destructive/30 px-6 py-2.5 backdrop-blur-xs flex items-center justify-between text-xs font-medium shadow-xs shrink-0">
              <div className="flex items-center gap-2.5">
                <AlertTriangle className="h-4 w-4 text-amber-500 shrink-0 animate-bounce" />
                <span>
                  <strong>Global Maintenance Mode Active:</strong> Mobile gateway is returning HTTP 503 to consumer traffic ({maintenanceState.title}).
                </span>
              </div>
              <button
                type="button"
                onClick={() => toggleMaintenance(false)}
                className="inline-flex items-center gap-1.5 px-3 py-1 rounded-lg bg-destructive text-destructive-foreground hover:bg-destructive/90 text-xs font-semibold transition-all shadow-xs cursor-pointer"
              >
                <Power className="h-3.5 w-3.5" />
                Disable Maintenance (1-Tap)
              </button>
            </div>
          )}
          <div className="p-6 lg:p-8 max-w-7xl mx-auto w-full flex-1">
            {renderPage()}
          </div>
        </main>
        <CommandPalette
          isOpen={isCommandPaletteOpen}
          onClose={() => setIsCommandPaletteOpen(false)}
          onNavigate={(target) => {
            window.location.hash = target;
          }}
        />
      </div>
    </ToastProvider>
  );
}

export default App;
