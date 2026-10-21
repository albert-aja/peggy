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
import { Login } from "./pages/Login";
import { ApiPlayground } from "./pages/integrations/ApiPlayground";
import { useAuthStore } from "./stores/authStore";
import { useThemeStore } from "./stores/themeStore";
import { ToastProvider } from "./components/Toast";
import "./App.css";

function App() {
  const [route, setRoute] = useState<string>(window.location.hash || "#/");
  const { token, admin, loading, init, signOut } = useAuthStore();
  const { init: initTheme } = useThemeStore();

  useEffect(() => {
    initTheme();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  useEffect(() => {
    init();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  useEffect(() => {
    const handleHashChange = () => {
      setRoute(window.location.hash || "#/");
    };

    window.addEventListener("hashchange", handleHashChange);
    return () => window.removeEventListener("hashchange", handleHashChange);
  }, []);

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
    switch (route) {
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
      case "#/":
      default:
        return <Dashboard />;
    }
  };

  return (
    <ToastProvider>
      <div className="flex h-screen bg-background">
        <Sidebar onSignOut={signOut} admin={admin} />

        <main className="flex-1 overflow-auto lg:ml-64">
          <div className="p-8">{renderPage()}</div>
        </main>
      </div>
    </ToastProvider>
  );
}

export default App;
