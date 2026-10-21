import { useApiStore } from '../stores/apiStore'
import { Button } from '../components/Button'
import { Card, CardHeader, CardTitle, CardContent, CardDescription } from '../components/Card'
import { BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, Legend, ResponsiveContainer } from 'recharts'
import { useEffect, useState, type ChangeEvent, type KeyboardEvent } from 'react'
import { useTranslation } from 'react-i18next'

interface ChartDataPoint {
  name: string
  value: number
}

const chartData: ChartDataPoint[] = [
  { name: 'Jan', value: 400 },
  { name: 'Feb', value: 300 },
  { name: 'Mar', value: 200 },
  { name: 'Apr', value: 278 },
  { name: 'May', value: 190 },
  { name: 'Jun', value: 229 },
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

  return (
    <div className="space-y-8">
      {/* Header */}
      <div>
        <h1 className="text-3xl font-bold tracking-tight">{t('dashboard.title')}</h1>
        <p className="text-muted-foreground mt-2">{t('dashboard.subtitle')}</p>
      </div>

      {/* Stats Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">
        {[1, 2, 3, 4].map((i) => (
          <Card key={i}>
            <CardHeader className="pb-2">
              <CardTitle className="text-sm font-medium">{t('dashboard.metric', { n: i })}</CardTitle>
            </CardHeader>
            <CardContent>
              <div className="text-2xl font-bold">$1,234</div>
              <p className="text-xs text-muted-foreground">{t('dashboard.fromLastMonth')}</p>
            </CardContent>
          </Card>
        ))}
      </div>

      {/* Charts and API Test */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-8">
        {/* Chart */}
        <Card>
          <CardHeader>
            <CardTitle>{t('dashboard.monthlyActivity')}</CardTitle>
            <CardDescription>{t('dashboard.activitySubtitle')}</CardDescription>
          </CardHeader>
          <CardContent className="pl-2">
            <ResponsiveContainer width="100%" height={300}>
              <BarChart data={chartData}>
                <CartesianGrid strokeDasharray="3 3" />
                <XAxis dataKey="name" />
                <YAxis />
                <Tooltip />
                <Legend />
                <Bar dataKey="value" fill="#1f2937" />
              </BarChart>
            </ResponsiveContainer>
          </CardContent>
        </Card>

        {/* API Test */}
        <Card>
          <CardHeader>
            <CardTitle>{t('dashboard.backendConnection')}</CardTitle>
            <CardDescription>{t('dashboard.backendSubtitle')}</CardDescription>
          </CardHeader>
          <CardContent className="space-y-4">
            {Boolean(data) && (
              <div className="p-3 bg-accent/10 rounded-md border border-accent">
                <p className="text-sm">
                <strong>{t('dashboard.response')}:</strong> {JSON.stringify((data as Record<string, unknown>)?.message || (data as Record<string, unknown>)?.echo || data)}
                </p>
              </div>
            )}

            {error && (
              <div className="p-3 bg-destructive/10 rounded-md border border-destructive">
                <p className="text-sm text-destructive">
                  <strong>{t('dashboard.error')}:</strong> {error}
                </p>
              </div>
            )}

            <div className="space-y-3">
              <div className="flex gap-2">
                <input
                  type="text"
                  value={message}
                  onChange={(e: ChangeEvent<HTMLInputElement>) => setMessage(e.target.value)}
                  onKeyDown={(e: KeyboardEvent<HTMLInputElement>) => e.key === 'Enter' && handleEcho()}
                  placeholder={t('dashboard.messagePlaceholder')}
                  className="flex-1 px-3 py-2 border border-input rounded-md bg-background focus:outline-none focus:ring-2 focus:ring-ring"
                />
                <Button onClick={handleEcho} disabled={loading || !message.trim()}>
                  {loading ? t('dashboard.sending') : t('dashboard.send')}
                </Button>
              </div>
              <Button
                variant="outline"
                onClick={() => clearData()}
                className="w-full"
              >
                {t('dashboard.clear')}
              </Button>
            </div>
          </CardContent>
        </Card>
      </div>
    </div>
  )
}
