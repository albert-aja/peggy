import { useTranslation } from "react-i18next";
import { useThemeStore } from "../stores/themeStore";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "../components/Card";
import { Globe, Sun, Moon, CheckCircle2, ShieldCheck, Laptop } from "lucide-react";

export function Settings() {
  const { t, i18n } = useTranslation();
  const { theme, toggle: toggleTheme } = useThemeStore();

  const currentLang = i18n.language || "en";

  const handleLanguageChange = (lang: string) => {
    i18n.changeLanguage(lang);
    localStorage.setItem("language", lang);
  };

  return (
    <div className="space-y-6 max-w-4xl">
      <div>
        <h1 className="text-3xl font-bold tracking-tight">{t("settings.title")}</h1>
        <p className="text-muted-foreground mt-2">{t("settings.subtitle")}</p>
      </div>

      {/* Language Preferences Card */}
      <Card>
        <CardHeader>
          <div className="flex items-center gap-2">
            <Globe className="h-5 w-5 text-primary" />
            <CardTitle>{t("settings.language")}</CardTitle>
          </div>
          <CardDescription>{t("settings.languageDescription")}</CardDescription>
        </CardHeader>
        <CardContent>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            {/* English Option */}
            <button
              type="button"
              onClick={() => handleLanguageChange("en")}
              className={`flex items-center justify-between p-4 rounded-lg border text-left transition-all ${
                currentLang === "en"
                  ? "border-primary bg-primary/10 shadow-sm"
                  : "border-border hover:bg-accent/50"
              }`}
            >
              <div className="flex items-center gap-3">
                <span className="text-2xl" role="img" aria-label="English">🇬🇧</span>
                <div>
                  <div className="font-semibold text-foreground">English</div>
                  <div className="text-xs text-muted-foreground">Default International English</div>
                </div>
              </div>
              {currentLang === "en" && (
                <CheckCircle2 className="h-5 w-5 text-primary" />
              )}
            </button>

            {/* Bahasa Indonesia Option */}
            <button
              type="button"
              onClick={() => handleLanguageChange("id")}
              className={`flex items-center justify-between p-4 rounded-lg border text-left transition-all ${
                currentLang === "id"
                  ? "border-primary bg-primary/10 shadow-sm"
                  : "border-border hover:bg-accent/50"
              }`}
            >
              <div className="flex items-center gap-3">
                <span className="text-2xl" role="img" aria-label="Bahasa Indonesia">🇮🇩</span>
                <div>
                  <div className="font-semibold text-foreground">Bahasa Indonesia</div>
                  <div className="text-xs text-muted-foreground">Bahasa resmi Indonesia</div>
                </div>
              </div>
              {currentLang === "id" && (
                <CheckCircle2 className="h-5 w-5 text-primary" />
              )}
            </button>
          </div>
        </CardContent>
      </Card>

      {/* Appearance Card */}
      <Card>
        <CardHeader>
          <div className="flex items-center gap-2">
            <Laptop className="h-5 w-5 text-primary" />
            <CardTitle>{t("settings.theme")}</CardTitle>
          </div>
          <CardDescription>{t("settings.themeDescription")}</CardDescription>
        </CardHeader>
        <CardContent>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <button
              type="button"
              onClick={() => {
                if (theme === "dark") toggleTheme();
              }}
              className={`flex items-center justify-between p-4 rounded-lg border text-left transition-all ${
                theme === "light"
                  ? "border-primary bg-primary/10 shadow-sm"
                  : "border-border hover:bg-accent/50"
              }`}
            >
              <div className="flex items-center gap-3">
                <Sun className="h-5 w-5 text-amber-500" />
                <div>
                  <div className="font-semibold text-foreground">{t("settings.light")}</div>
                  <div className="text-xs text-muted-foreground">Clean, high contrast daylight theme</div>
                </div>
              </div>
              {theme === "light" && <CheckCircle2 className="h-5 w-5 text-primary" />}
            </button>

            <button
              type="button"
              onClick={() => {
                if (theme === "light") toggleTheme();
              }}
              className={`flex items-center justify-between p-4 rounded-lg border text-left transition-all ${
                theme === "dark"
                  ? "border-primary bg-primary/10 shadow-sm"
                  : "border-border hover:bg-accent/50"
              }`}
            >
              <div className="flex items-center gap-3">
                <Moon className="h-5 w-5 text-indigo-400" />
                <div>
                  <div className="font-semibold text-foreground">{t("settings.dark")}</div>
                  <div className="text-xs text-muted-foreground">Sleek, low-light night theme</div>
                </div>
              </div>
              {theme === "dark" && <CheckCircle2 className="h-5 w-5 text-primary" />}
            </button>
          </div>
        </CardContent>
      </Card>

      {/* System Status & Dual Language Info */}
      <Card>
        <CardHeader>
          <div className="flex items-center gap-2">
            <ShieldCheck className="h-5 w-5 text-green-500" />
            <CardTitle>{t("settings.systemInfo")}</CardTitle>
          </div>
        </CardHeader>
        <CardContent className="space-y-3">
          <div className="flex items-center justify-between text-sm py-2 border-b border-border">
            <span className="text-muted-foreground">{t("settings.activeLanguage")}</span>
            <span className="font-mono font-medium px-2 py-0.5 rounded bg-muted">
              {currentLang.toUpperCase()} ({currentLang === "en" ? "English" : "Bahasa Indonesia"})
            </span>
          </div>
          <div className="flex items-center justify-between text-sm py-2 border-b border-border">
            <span className="text-muted-foreground">{t("settings.version")}</span>
            <span className="font-mono text-muted-foreground">v1.0.0</span>
          </div>
          <p className="text-xs text-green-600 dark:text-green-400 flex items-center gap-1.5 pt-1">
            <CheckCircle2 size={14} />
            {t("settings.dualLanguageReady")}
          </p>
        </CardContent>
      </Card>
    </div>
  );
}

export default Settings;

