import { useState, useEffect } from 'react'
import axios from 'axios'
import './App.css'

function App() {
  const [message, setMessage] = useState('')
  const [apiResponse, setApiResponse] = useState('')
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState('')

  // Fetch data from backend on component mount
  useEffect(() => {
    fetchHello()
  }, [])

  const fetchHello = async () => {
    try {
      setLoading(true)
      setError('')
      const response = await axios.get('/api/hello')
      setApiResponse(response.data.message)
    } catch (err) {
      setError('Failed to fetch from backend: ' + err.message)
    } finally {
      setLoading(false)
    }
  }

  const handleEcho = async () => {
    if (!message.trim()) {
      setError('Please enter a message')
      return
    }

    try {
      setLoading(true)
      setError('')
      const response = await axios.post('/api/echo', { message })
      setApiResponse(`Echo: ${response.data.echo}`)
      setMessage('')
    } catch (err) {
      setError('Failed to send message: ' + err.message)
    } finally {
      setLoading(false)
    }
  }

  const handleKeyPress = (e) => {
    if (e.key === 'Enter') {
      handleEcho()
    }
  }

  return (
    <div className="container">
      <h1>🚀 Peggy - Go + React + Vite</h1>
      
      <div className="card">
        <h2>Backend Connection Test</h2>
        <button onClick={fetchHello} disabled={loading}>
          {loading ? 'Loading...' : 'Say Hello'}
        </button>
        
        <div className="input-group">
          <input
            type="text"
            value={message}
            onChange={(e) => setMessage(e.target.value)}
            onKeyPress={handleKeyPress}
            placeholder="Type a message to echo"
            disabled={loading}
          />
          <button onClick={handleEcho} disabled={loading || !message.trim()}>
            {loading ? 'Sending...' : 'Send'}
          </button>
        </div>

        {apiResponse && (
          <div className="response">
            <strong>Response:</strong> {apiResponse}
          </div>
        )}

        {error && (
          <div className="error">
            <strong>Error:</strong> {error}
          </div>
        )}
      </div>

      <div className="info">
        <h3>Setup Complete! 🎉</h3>
        <p>✅ Go backend running on <code>http://localhost:8080</code></p>
        <p>✅ React frontend running on <code>http://localhost:5173</code></p>
        <p>✅ Vite dev server with proxy to backend</p>
      </div>
    </div>
  )
}

export default App
