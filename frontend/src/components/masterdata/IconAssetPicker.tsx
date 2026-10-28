import { useEffect, useRef, useState } from "react";
import { useTranslation } from "react-i18next";
import { Button } from "../Button";
import { iconPreviewSource, loadIconAssets, readIconFile, sanitizeIcon, checkIconRendering, type IconAsset } from "../../lib/iconAssets";

interface Props { value: string; onChange: (value: string) => void; onBusyChange: (busy: boolean) => void }

export function IconAssetPicker({ value, onChange, onBusyChange }: Props) {
  const { t } = useTranslation();
  const [assets, setAssets] = useState<IconAsset[]>([]);
  const [query, setQuery] = useState("");
  const [draft, setDraft] = useState("");
  const [error, setError] = useState("");
  const [removed, setRemoved] = useState<string[]>([]);
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState(false);
  const operation = useRef(0);
  const mounted = useRef(true);
  const reportError = (reason: unknown) => setError(reason instanceof Error ? reason.message : String(reason));
  useEffect(() => onBusyChange(busy || draft.trim().length > 0), [busy, draft, onBusyChange]);

  const load = async () => {
    setLoading(true);
    setError("");
    try { setAssets(await loadIconAssets()); }
    catch (reason) { reportError(reason); }
    finally { setLoading(false); }
  };
  useEffect(() => {
    mounted.current = true;
    void load();
    return () => { mounted.current = false; operation.current++; };
  }, []);

  const apply = async (input: string) => {
    const current = ++operation.current;
    setBusy(true);
    setError("");
    setRemoved([]);
    try {
      const result = input.trim().startsWith("<") ? await sanitizeIcon(input) : null;
      const canonical = result?.svg ?? input;
      await checkIconRendering(canonical);
      if (mounted.current && current === operation.current) {
        onChange(canonical);
        setRemoved(result?.removed ?? []);
        setDraft("");
      }
    } catch (reason) {
      if (mounted.current && current === operation.current) reportError(reason);
    } finally {
      if (mounted.current && current === operation.current) {
        setBusy(false);
      }
    }
  };

  return <section className="space-y-3 rounded border border-border p-3" aria-label={t("iconAssets.title")}>
    <h3 className="text-sm font-semibold">{t("iconAssets.title")}</h3>
    <p className="text-xs text-muted-foreground">{t("iconAssets.help")}</p>
    <input aria-label={t("iconAssets.search")} placeholder={t("iconAssets.search")} value={query}
      onChange={event => setQuery(event.target.value)} className="w-full rounded border p-2 bg-background" />
    {loading && <p role="status">{t("common.loading")}</p>}
    <div className="grid grid-cols-4 gap-2">
      {assets.filter(asset => asset.name.includes(query.toLowerCase())).map(asset =>
        <button key={asset.id} type="button" disabled={busy} onClick={() => void apply(asset.svg)}
          aria-label={t("iconAssets.select", { name: asset.name })} className="rounded border p-2 text-xs">
          <img src={iconPreviewSource(asset.svg)} alt="" className="mx-auto h-6 w-6" />
          {asset.name}
        </button>)}
    </div>
    <label className="block text-sm">{t("iconAssets.upload")}
      <input type="file" accept=".svg,image/svg+xml,image/png,image/jpeg" disabled={busy}
        onChange={async event => {
          const file = event.target.files?.[0];
          event.target.value = "";
          if (!file) return;
          setBusy(true);
          try { await apply(await readIconFile(file)); }
          catch (reason) { reportError(reason); setBusy(false); }
        }} />
    </label>
    <textarea aria-label={t("iconAssets.markup")} value={draft} disabled={busy} onChange={event => setDraft(event.target.value)}
      maxLength={131072} className="h-24 w-full rounded border bg-background p-2 font-mono text-xs"
      placeholder={t("iconAssets.markup")} />
    <div className="flex gap-2">
      <Button type="button" disabled={busy || !draft.trim()} onClick={() => void apply(draft)}>{t("iconAssets.sanitize")}</Button>
      <Button type="button" variant="outline" disabled={busy || (!value && !draft)} onClick={() => { onChange(""); setDraft(""); setRemoved([]); setError(""); }}>{t("iconAssets.clear")}</Button>
    </div>
    {value && <img src={iconPreviewSource(value)} alt={t("iconAssets.preview")} className="h-12 w-12 rounded bg-white p-1" />}
    {busy && <p role="status">{t("iconAssets.validating")}</p>}
    {removed.length > 0 && <p role="status" className="text-xs">{t("iconAssets.removed", { items: removed.join(", ") })}</p>}
    {error && <div role="alert" className="text-sm text-destructive">
      {t(error, { defaultValue: error })} <Button type="button" variant="outline" onClick={() => void load()}>{t("iconAssets.retry")}</Button>
    </div>}
  </section>;
}
