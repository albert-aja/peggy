import { useState, type FormEvent } from "react";
import { useTranslation } from "react-i18next";
import { useAuthStore } from "../stores/authStore";
import { Input } from "../components/Input";
import { Button } from "../components/Button";
import { AlertCircle, Eye, EyeOff, Sun, Moon } from "lucide-react";
import logo from "../assets/logo/logo.png";
import { useThemeStore } from "../stores/themeStore";

export function Login() {
  const { t, i18n } = useTranslation();
  const signIn = useAuthStore((s) => s.signIn);
  const { theme, toggle: toggleTheme } = useThemeStore();

  const [username, setUsername] = useState("");
  const [password, setPassword] = useState("");
  const [showPassword, setShowPassword] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");

  const handleSubmit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setLoading(true);
    setError("");
    try {
      await signIn(username, password);
    } catch (err) {
      setError((err as Error)?.message ?? String(err) ?? t("login.failed"));
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen flex flex-col p-6">
      <div className="flex justify-end items-center gap-3">
        <select
          defaultValue={localStorage.getItem("language") ?? "en"}
          onChange={(e) => {
            const next = e.target.value;
            i18n.changeLanguage(next);
            localStorage.setItem("language", next);
          }}
          className="px-2 py-1 rounded-md border border-border bg-background text-muted-foreground text-sm"
        >
          <option value="en">English</option>
          <option value="id">Bahasa Indonesia</option>
        </select>

        <button
          type="button"
          onClick={() => toggleTheme()}
          className="p-2 rounded-md text-muted-foreground hover:bg-accent hover:text-accent-foreground transition-colors"
          aria-label="Toggle theme"
        >
          {theme === "dark" ? <Sun size={16} /> : <Moon size={16} />}
        </button>
      </div>

      <div className="w-full max-w-3xl mx-auto flex flex-col items-center gap-6 mt-12">
        <div className="flex flex-col items-center gap-3">
          <div className="flex items-center gap-6 justify-center">
            <div
              className="h-24 w-24"
              style={{
                WebkitMaskImage: `url(${logo})`,
                WebkitMaskSize: "contain",
                WebkitMaskRepeat: "no-repeat",
                WebkitMaskPosition: "center",
                maskImage: `url(${logo})`,
                maskSize: "contain",
                maskRepeat: "no-repeat",
                maskPosition: "center",
                backgroundColor: "hsl(var(--accent))",
              }}
              aria-hidden
            />
            <h1
              className="text-4xl font-semibold tracking-tight font-baloo leading-none"
              style={{ color: "hsl(var(--accent))" }}
            >
              Peggy
            </h1>
          </div>
          <p className="text-muted-foreground mt-1 text-sm">
            {t("login.subtitle")}
          </p>
        </div>

        <div className="flex-1 flex items-center justify-center w-full">
          <form
            onSubmit={handleSubmit}
            className="w-full max-w-sm space-y-4 bg-card border rounded-xl p-6 shadow-sm"
          >
            {error && (
              <div className="flex gap-2 items-start p-3 bg-destructive/10 border border-destructive rounded-md">
                <AlertCircle
                  size={16}
                  className="text-destructive flex-shrink-0 mt-0.5"
                />
                <p className="text-sm text-destructive">{error}</p>
              </div>
            )}

            <div className="space-y-1.5">
              <label className="text-sm font-medium">{t("login.username")}</label>
              <Input
                type="text"
                autoComplete="username"
                placeholder="admin"
                value={username}
                onChange={(e) => setUsername(e.target.value)}
                required
              />
            </div>

            <div className="space-y-1.5">
              <label className="text-sm font-medium">{t("login.password")}</label>
              <div className="relative">
                <Input
                  type={showPassword ? "text" : "password"}
                  autoComplete="current-password"
                  placeholder="••••••••"
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  required
                  className="pr-10"
                />
                <button
                  type="button"
                  onClick={() => setShowPassword((v) => !v)}
                  className="absolute right-3 top-1/2 -translate-y-1/2 text-muted-foreground hover:text-foreground"
                  tabIndex={-1}
                >
                  {showPassword ? <EyeOff size={16} /> : <Eye size={16} />}
                </button>
              </div>
            </div>

            <Button type="submit" variant="brand" className="w-full" disabled={loading}>
              {loading ? t("login.signingIn") : t("login.signIn")}
            </Button>
          </form>
        </div>
      </div>
    </div>
  );
}

export default Login;
