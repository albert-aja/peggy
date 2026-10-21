# Peggy - Full Stack (Go + React + Vite)

A complete full-stack project with a Go + Gin backend REST API and React + Vite frontend.

## Project Structure

```
Peggy/
├── backend/          # Go + Gin REST API
│   ├── main.go
│   ├── go.mod
│   └── README.md
├── frontend/         # React + Vite
│   ├── src/
│   ├── package.json
│   ├── vite.config.js
│   └── README.md
└── README.md
```

## Quick Start

### 1. Backend Setup

```bash
cd backend
go mod download
go run main.go
```

Backend runs on: **http://localhost:8080**

### 2. Frontend Setup

```bash
cd frontend
npm install
npm run dev
```

Frontend runs on: **http://localhost:5173**

## API Endpoints

- `GET /health` - Health check
- `GET /api/hello` - Returns greeting message
- `POST /api/echo` - Echoes back message

## Proxy Configuration

The Vite dev server automatically proxies `/api/*` requests to the Go backend. No additional CORS configuration needed in development.

## Production Build

### Backend
```bash
cd backend
go build -o peggy-backend main.go
./peggy-backend
```

### Frontend
```bash
cd frontend
npm run build
# Serve dist/ folder with your preferred web server
```

## Next Steps

1. **Expand your API**: Add more endpoints to `backend/main.go`
2. **Create React components**: Build reusable components in `frontend/src/`
3. **Add state management**: Consider Redux or Zustand for complex state
4. **Add database**: Integrate PostgreSQL, MongoDB, or SQLite to Go backend
5. **Authentication**: Add JWT tokens and session management
6. **Deployment**: Deploy to Docker, Kubernetes, or cloud platforms

## Development Tips

- **Hot Reload**: Both frontend (HMR) and backend (restart `go run`) support changes
- **Debugging**: Use VS Code debugger for both Go and JavaScript
- **Testing**: Go has `testing` package; React has Jest + React Testing Library
- **Formatting**: Use `gofmt` for Go, `prettier` for JavaScript (can be added to frontend)

## CORS

CORS is configured in `backend/main.go` corsMiddleware function. Update origin restrictions as needed for production.

---

Happy coding! 🚀
