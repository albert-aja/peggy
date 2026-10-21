import React from 'react'
import './index.css'
import './lib/i18n'
import App from './App'
import { QueryProvider } from './providers/QueryProvider'
import ReactDOM from 'react-dom/client'

ReactDOM.createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    <QueryProvider>
      <App />
    </QueryProvider>
  </React.StrictMode>,
)
