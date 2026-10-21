# Peggy Frontend (React + Vite + Modern Stack)

A modern, feature-rich React frontend using Vite with Tailwind CSS, shadcn/ui components, and advanced state management.

## 🚀 Technology Stack

- **React 18** - UI library
- **Vite** - Lightning-fast build tool
- **Tailwind CSS** - Utility-first styling
- **shadcn/ui** - Reusable component system
- **Zustand** - Lightweight state management
- **React Query (@tanstack/react-query)** - Server state management
- **Recharts** - Beautiful charts and visualization
- **Axios** - HTTP client
- **Lucide React** - Modern icon library

## 📋 Prerequisites

- Node.js 16+ (v18+ recommended)
- npm or yarn

## 🔧 Setup

1. **Install dependencies:**
   ```bash
   npm install
   ```

2. **Create environment file:**
   ```bash
   cp .env.example .env.local
   ```

3. **Configure API endpoint** (if needed):
   ```
   VITE_API_BASE_URL=http://localhost:8080
   ```

## 🎮 Development

Start the development server with hot module replacement:

```bash
npm run dev
```

The app will be available at **http://localhost:5173** with automatic reload on code changes.

## 🏗️ Project Structure

```
src/
├── components/        # Reusable UI components
│   ├── Button.jsx    # Button component
│   ├── Card.jsx      # Card components (Header, Title, Content, etc.)
│   ├── Sidebar.jsx   # Responsive sidebar navigation
│   └── Input.jsx     # Input component
├── pages/            # Page-level components
│   └── Dashboard.jsx # Main dashboard
├── stores/           # Zustand state stores
│   └── apiStore.js   # API state management
├── hooks/            # Custom React hooks
├── lib/              # Utility functions
│   └── utils.js      # cn() utility for merging Tailwind classes
├── providers/        # Context providers
│   └── QueryProvider.jsx # React Query setup
├── App.jsx          # Root component
├── main.jsx         # React entry point
└── index.css        # Global Tailwind styles
```

## 🎨 Component System

The app uses custom shadcn/ui-inspired components built with Tailwind CSS:

- **Card** - Container with built-in styling (CardHeader, CardTitle, CardContent, etc.)
- **Button** - Customizable button with variants (default, secondary, ghost, outline)
- **Sidebar** - Responsive navigation sidebar
- **Input** - Styled form input

## 📊 Dashboard Features

- **Responsive Grid Layout** - Adapts to all screen sizes
- **Interactive Charts** - Using Recharts for data visualization
- **API Integration** - Test backend connection with live examples
- **State Management** - Zustand for UI state, React Query for server state
- **Error Handling** - Built-in error display and recovery

## 🔌 API Integration

### Backend Proxy

Vite is configured to proxy `/api/*` requests to the Go backend:

```javascript
// In vite.config.js
proxy: {
  '/api': {
    target: 'http://localhost:8080',
    changeOrigin: true,
  }
}
```

### Using the API Store

```javascript
import { useApiStore } from './stores/apiStore'

function MyComponent() {
  const { data, loading, error, fetchData } = useApiStore()
  
  const handleFetch = () => {
    fetchData('/api/hello')
  }
  
  return (
    // ...
  )
}
```

## 🏗️ Build

Create optimized production build:

```bash
npm run build
```

The build output will be in the `dist/` folder.

## 👀 Preview Production Build

```bash
npm run preview
```

## 📝 Scripts

| Script | Description |
|--------|-------------|
| `npm run dev` | Start development server |
| `npm run build` | Create production build |
| `npm run preview` | Preview production build |
| `npm run lint` | Run ESLint |

## 🎯 Styling

All styling uses **Tailwind CSS** with custom CSS variables for theming:

- Light mode by default
- Dark mode support (just add `.dark` class to document element)
- Custom color palette defined in `tailwind.config.js`
- Responsive breakpoints built-in

## 🔒 Environment Variables

Create `.env.local` based on `.env.example`:

```env
VITE_API_BASE_URL=http://localhost:8080
```

Variables must be prefixed with `VITE_` to be accessible in the client.

## 📚 Additional Resources

- [Vite Documentation](https://vitejs.dev/)
- [React Documentation](https://react.dev/)
- [Tailwind CSS Documentation](https://tailwindcss.com/)
- [Zustand Documentation](https://github.com/pmndrs/zustand)
- [React Query Documentation](https://tanstack.com/query/latest)
- [Recharts Documentation](https://recharts.org/)

## 📄 License

MIT
