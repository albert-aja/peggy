# Frontend Technology Stack

## Dependencies Overview

### Core
- **React 18** - UI library
- **Vite** - Build tool and dev server
- **React DOM** - React DOM rendering

### Styling & UI Components
- **Tailwind CSS** - Utility-first CSS framework
- **Lucide React** - Icon library
- **shadcn/ui** - Pre-built component system (custom implementation)
- **clsx** - Conditional className utility
- **tailwind-merge** - Merge Tailwind classes

### State Management & Data Fetching
- **Zustand** - Lightweight state management
- **@tanstack/react-query** - Data fetching and caching
- **Axios** - HTTP client

### Development Tools
- **ESLint** - Code linting
- **PostCSS** - CSS transformation
- **Autoprefixer** - Add vendor prefixes

## Project Structure

```
frontend/
├── src/
│   ├── components/         # Reusable UI components
│   │   ├── Button.jsx
│   │   ├── Card.jsx
│   │   ├── Sidebar.jsx
│   │   └── Input.jsx
│   ├── pages/              # Page components
│   │   └── Dashboard.jsx
│   ├── stores/             # Zustand stores
│   │   └── apiStore.js
│   ├── hooks/              # Custom React hooks
│   ├── lib/                # Utility functions
│   │   └── utils.js
│   ├── providers/          # Context providers
│   │   └── QueryProvider.jsx
│   ├── App.jsx
│   ├── main.jsx
│   └── index.css
├── package.json
├── vite.config.js
├── tailwind.config.js
├── postcss.config.js
└── index.html
```

## Getting Started

1. Install dependencies:
   ```bash
   npm install
   ```

2. Create environment file:
   ```bash
   cp .env.example .env.local
   ```

3. Start dev server:
   ```bash
   npm run dev
   ```

4. Build for production:
   ```bash
   npm run build
   ```

## Available Scripts

- `npm run dev` - Start development server (port 5173)
- `npm run build` - Create production build
- `npm run preview` - Preview production build
- `npm run lint` - Run ESLint

## Dashboard Layout

The app uses a custom dashboard system with:
- **Responsive Sidebar** - Mobile-friendly navigation (hidden on mobile by default)
- **Main Content Area** - Scrollable dashboard content
- **Cards & Metrics** - Organized data display
- **Interactive Charts** - Recharts for data visualization
- **API Integration** - Backend communication with error handling

## State Management Pattern

- **Zustand Store** - Centralized API state (`useApiStore`)
- **React Query** - Server state and caching
- **Component State** - Local UI state with `useState`

## Styling Approach

- Tailwind CSS for all styling
- Custom CSS variables for theming (light/dark mode ready)
- shadcn/ui-inspired component structure
- Responsive design with mobile-first approach
