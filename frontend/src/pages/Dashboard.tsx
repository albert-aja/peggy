import { useApiStore } from '../stores/apiStore'
import { Button } from '../components/Button'
import { Card, CardHeader, CardTitle, CardContent, CardDescription } from '../components/Card'
import {
  BarChart,
  Bar,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  ResponsiveContainer,
} from 'recharts'
import { useEffect, useState, type ChangeEvent, type KeyboardEvent } from 'react'
import { useTranslation } from 'react-i18next'
import {
  Wallet,
  ArrowUpRight,
  Database,
  ShieldCheck,
  Server,
  Activity,
  Layers,
  Sparkles,
  ArrowRight,
  Send,
  CheckCircle2,
  AlertCircle,
} from 'lucide-react'

interface ActivityPoint {
  month: string
  mutations: number
  reconciled: number
}

const activityData: ActivityPoint[] = [
  { month: 'May', mutations: 1420, reconciled: 1418 },
  { month: 'Jun', mutations: 1850, reconciled: 1845 },
  { month: 'Jul', mutations: 2240, reconciled: 2238 },
  { month: 'Aug', mutations: 2980, reconciled: 2975 },
  { month: 'Sep', mutations: 3620, reconciled: 3618 },
  { month: 'Oct', mutations: 4410, reconciled: 4408 },
]

export function Dashboard() {
  const { t } = useTranslation()
  const { data, loading, error, fetchData, postData, clearData } = useApiStore()
  const [message, setMessage] = useState('')

  useEffect(() => {
    fetchData('/api/hello')
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  const handleEcho = async () => {
    if (message.trim()) {
      await postData('/api/echo', { message })
      setMessage('')
    }
  }

  const quickNav = [
    {
      title: 'Categories & Subcategories',
      desc: 'Master expense & income classification',
      href: '#/masterdata/categories',
      icon: Layers,
    },
    {
      title: 'Currencies & Live FX',
      desc: 'Foreign exchange rates & historical boards',
      href: '#/masterdata/currencies',
      icon: Database,
    },
    {
      title: 'Behavioral Fraud Review',
      desc: 'Advisory heuristics & spending anomaly queue',
      href: '#/fraud-review',
      icon: ShieldCheck,
    },
    {
      title: 'RBAC Authorization Matrix',
      desc: 'Granular role permissions & policy probe',
      href: '#/rbac-matrix',
      icon: Server,
    },
    {
      title: 'Redis Cache Visual Inspector',
      desc: 'Key patterns, TTL inspection & eviction metrics',
      href: '#/redis-cache',
      icon: Activity,
    },
    {
      title: 'Automated Scheduled Jobs',
      desc: 'Cron triggers, daily snapshots & telemetry',
      href: '#/scheduled-jobs',
      icon: Sparkles,
    },
  ]

  return (
    <div className="space-y-8 animate-in fade-in duration-200">
      {/* Modern Hero Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 pb-2 border-b border-border/50">
        <div>
          <div className="flex items-center gap-2">
            <h1 className="text-2xl font-bold tracking-tight text-foreground font-baloo">
              {t('dashboard.title', 'Peggy Operations Console')}
            </h1>
            <span className="px-2 py-0.5 rounded-full text-[10px] font-semibold bg-emerald-500/10 text-emerald-600 dark:text-emerald-400 border border-emerald-500/20">
              Operational
            </span>
          </div>
          <p className="text-xs text-muted-foreground mt-1">
            Personal & Collaborative Money Management Ecosystem — Internal Ledgers & Master Governance
          </p>
        </div>

        <div className="flex items-center gap-2">
          <div className="text-right hidden sm:block">
            <p className="text-xs font-medium text-foreground">
              {new Date().toLocaleDateString(undefined, { weekday: 'short', month: 'short', day: 'numeric', year: 'numeric' })}
            </p>
            <p className="text-[10px] font-mono text-muted-foreground">UTC-Aligned Invariant</p>
          </div>
        </div>
      </div>

      {/* Modern KPI Cards Grid */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        {/* KPI 1 */}
        <Card className="hover:border-primary/40">
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-xs font-semibold text-muted-foreground uppercase tracking-wider">
              Budget Envelopes
            </CardTitle>
            <div className="p-2 rounded-lg bg-primary/10 text-primary">
              <Wallet size={16} />
            </div>
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold tracking-tight text-foreground">2,840</div>
            <div className="flex items-center gap-1 text-xs text-emerald-600 dark:text-emerald-400 mt-1">
              <ArrowUpRight size={14} />
              <span className="font-medium">+14.2%</span>
              <span className="text-muted-foreground">active pockets</span>
            </div>
          </CardContent>
        </Card>

        {/* KPI 2 */}
        <Card className="hover:border-primary/40">
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-xs font-semibold text-muted-foreground uppercase tracking-wider">
              Sync Throughput
            </CardTitle>
            <div className="p-2 rounded-lg bg-emerald-500/10 text-emerald-600 dark:text-emerald-400">
              <CheckCircle2 size={16} />
            </div>
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold tracking-tight text-foreground">99.98%</div>
            <div className="flex items-center gap-1 text-xs text-muted-foreground mt-1">
              <span className="font-semibold text-foreground">18,420</span>
              <span>mutations reconciled</span>
            </div>
          </CardContent>
        </Card>

        {/* KPI 3 */}
        <Card className="hover:border-primary/40">
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-xs font-semibold text-muted-foreground uppercase tracking-wider">
              Master Catalog
            </CardTitle>
            <div className="p-2 rounded-lg bg-cyan-500/10 text-cyan-600 dark:text-cyan-400">
              <Database size={16} />
            </div>
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold tracking-tight text-foreground">148</div>
            <div className="flex items-center gap-1 text-xs text-muted-foreground mt-1">
              <span>Categories, Banks & FX</span>
            </div>
          </CardContent>
        </Card>

        {/* KPI 4 */}
        <Card className="hover:border-primary/40">
          <CardHeader className="flex flex-row items-center justify-between pb-2">
            <CardTitle className="text-xs font-semibold text-muted-foreground uppercase tracking-wider">
              Advisory Signals
            </CardTitle>
            <div className="p-2 rounded-lg bg-amber-500/10 text-amber-600 dark:text-amber-400">
              <ShieldCheck size={16} />
            </div>
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold tracking-tight text-foreground">0 Critical</div>
            <div className="flex items-center gap-1 text-xs text-muted-foreground mt-1">
              <span>Non-destructive heuristics</span>
            </div>
          </CardContent>
        </Card>
      </div>

      {/* Main Section: Analytics & Microservice Health */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
        {/* Ledger Mutation Activity Chart */}
        <Card className="lg:col-span-7 flex flex-col justify-between">
          <CardHeader>
            <div className="flex items-center justify-between">
              <div>
                <CardTitle className="text-base">Ledger Mutation Throughput</CardTitle>
                <CardDescription>
                  Offline-to-online transaction reconciliation volume (past 6 months)
                </CardDescription>
              </div>
              <span className="text-[11px] font-mono text-muted-foreground uppercase tracking-wider bg-muted/50 px-2 py-0.5 rounded">
                Mutations / Month
              </span>
            </div>
          </CardHeader>
          <CardContent className="pt-2">
            <div className="h-64 w-full">
              <ResponsiveContainer width="100%" height="100%">
                <BarChart data={activityData} margin={{ top: 10, right: 10, left: -20, bottom: 0 }}>
                  <CartesianGrid strokeDasharray="3 3" opacity={0.15} vertical={false} />
                  <XAxis
                    dataKey="month"
                    tickLine={false}
                    axisLine={false}
                    tick={{ fill: 'currentColor', opacity: 0.6, fontSize: 12 }}
                  />
                  <YAxis
                    tickLine={false}
                    axisLine={false}
                    tick={{ fill: 'currentColor', opacity: 0.6, fontSize: 11 }}
                  />
                  <Tooltip
                    cursor={{ opacity: 0.1 }}
                    contentStyle={{
                      backgroundColor: 'hsl(var(--card))',
                      borderColor: 'hsl(var(--border))',
                      borderRadius: '0.75rem',
                      boxShadow: '0 4px 12px rgba(0,0,0,0.1)',
                      fontSize: '12px',
                    }}
                  />
                  <Bar
                    dataKey="mutations"
                    name="Logged Mutations"
                    fill="hsl(var(--primary))"
                    radius={[6, 6, 0, 0]}
                  />
                </BarChart>
              </ResponsiveContainer>
            </div>
          </CardContent>
        </Card>

        {/* Microservices Operational Health & Gateway Test */}
        <Card className="lg:col-span-5 flex flex-col justify-between">
          <CardHeader>
            <div className="flex items-center justify-between">
              <div>
                <CardTitle className="text-base">Microservices Status</CardTitle>
                <CardDescription>Real-time topology & API connectivity probe</CardDescription>
              </div>
              <span className="flex h-2 w-2 relative">
                <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-emerald-400 opacity-75" />
                <span className="relative inline-flex rounded-full h-2 w-2 bg-emerald-500" />
              </span>
            </div>
          </CardHeader>
          <CardContent className="space-y-4">
            <div className="space-y-2.5">
              <div className="flex items-center justify-between p-2.5 rounded-lg border border-border/60 bg-muted/20 text-xs">
                <div className="flex items-center gap-2">
                  <div className="w-2 h-2 rounded-full bg-emerald-500" />
                  <span className="font-medium text-foreground">Spring Cloud Gateway</span>
                </div>
                <span className="font-mono text-muted-foreground text-[11px]">Port 8080 • Active</span>
              </div>

              <div className="flex items-center justify-between p-2.5 rounded-lg border border-border/60 bg-muted/20 text-xs">
                <div className="flex items-center gap-2">
                  <div className="w-2 h-2 rounded-full bg-emerald-500" />
                  <span className="font-medium text-foreground">Business Service Ledger</span>
                </div>
                <span className="font-mono text-muted-foreground text-[11px]">Port 8082 • Healthy</span>
              </div>

              <div className="flex items-center justify-between p-2.5 rounded-lg border border-border/60 bg-muted/20 text-xs">
                <div className="flex items-center gap-2">
                  <div className="w-2 h-2 rounded-full bg-emerald-500" />
                  <span className="font-medium text-foreground">Redis 7 Distributed Cache</span>
                </div>
                <span className="font-mono text-muted-foreground text-[11px]">SETNX Locks • OK</span>
              </div>

              <div className="flex items-center justify-between p-2.5 rounded-lg border border-border/60 bg-muted/20 text-xs">
                <div className="flex items-center gap-2">
                  <div className="w-2 h-2 rounded-full bg-emerald-500" />
                  <span className="font-medium text-foreground">PostgreSQL Master DB</span>
                </div>
                <span className="font-mono text-muted-foreground text-[11px]">Supabase • RLS Active</span>
              </div>
            </div>

            {/* Quick Gateway Diagnostic Ping */}
            <div className="pt-2 border-t border-border/50 space-y-2">
              <div className="flex gap-2">
                <input
                  type="text"
                  value={message}
                  onChange={(e: ChangeEvent<HTMLInputElement>) => setMessage(e.target.value)}
                  onKeyDown={(e: KeyboardEvent<HTMLInputElement>) => e.key === 'Enter' && handleEcho()}
                  placeholder="Send echo probe to Gateway..."
                  className="flex-1 px-3 py-1.5 text-xs border border-border/70 rounded-lg bg-background/80 placeholder:text-muted-foreground/60 focus:outline-none focus:ring-1 focus:ring-primary"
                />
                <Button size="sm" onClick={handleEcho} disabled={loading || !message.trim()} className="gap-1">
                  <Send size={12} />
                  <span>{loading ? 'Pinging...' : 'Ping'}</span>
                </Button>
              </div>

              {Boolean(data) && (
                <div className="p-2 rounded-lg bg-emerald-500/10 border border-emerald-500/20 text-xs text-foreground font-mono flex items-center justify-between">
                  <span className="truncate">Response: {JSON.stringify(data)}</span>
                  <button
                    type="button"
                    onClick={() => clearData()}
                    className="text-[10px] text-muted-foreground hover:text-foreground underline shrink-0 ml-2 cursor-pointer"
                  >
                    Clear
                  </button>
                </div>
              )}

              {error && (
                <div className="p-2 rounded-lg bg-destructive/10 border border-destructive/20 text-xs text-destructive flex items-center gap-1.5">
                  <AlertCircle size={13} className="shrink-0" />
                  <span className="truncate">{error}</span>
                </div>
              )}
            </div>
          </CardContent>
        </Card>
      </div>

      {/* Quick Access Launchpad */}
      <div className="space-y-3">
        <div className="flex items-center justify-between">
          <h2 className="text-sm font-semibold tracking-tight uppercase text-muted-foreground font-mono">
            Direct Management Launchpad
          </h2>
          <span className="text-xs text-muted-foreground">Jump into core configuration consoles</span>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-3.5">
          {quickNav.map((item) => {
            const Icon = item.icon
            return (
              <a
                key={item.href}
                href={item.href}
                className="group p-4 rounded-xl border border-border/60 bg-card hover:border-primary/50 hover:shadow-xs transition-all duration-150 flex items-start justify-between cursor-pointer"
              >
                <div className="space-y-1 min-w-0 pr-2">
                  <div className="flex items-center gap-2">
                    <div className="p-1.5 rounded-lg bg-primary/10 text-primary group-hover:bg-primary group-hover:text-primary-foreground transition-colors shrink-0">
                      <Icon size={15} />
                    </div>
                    <span className="text-xs font-semibold text-foreground group-hover:text-primary transition-colors truncate">
                      {item.title}
                    </span>
                  </div>
                  <p className="text-[11px] text-muted-foreground line-clamp-1">{item.desc}</p>
                </div>
                <ArrowRight
                  size={14}
                  className="text-muted-foreground/40 group-hover:text-primary group-hover:translate-x-0.5 transition-all shrink-0 mt-1"
                />
              </a>
            )
          })}
        </div>
      </div>
    </div>
  )
}
