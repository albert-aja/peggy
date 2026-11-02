import { Search, X } from 'lucide-react'
import { Input } from './Input'

interface SearchBarProps {
  value: string
  onChange: (value: string) => void
  placeholder?: string
  className?: string
}

export function SearchBar({ value, onChange, placeholder = 'Search...', className = '' }: SearchBarProps) {
  return (
    <div className="relative flex items-center w-full">
      <Search className="absolute left-3 text-muted-foreground/70 pointer-events-none" size={15} />
      <Input
        type="text"
        value={value}
        onChange={(e) => onChange(e.target.value)}
        onKeyDown={(e) => {
          if (e.key === 'Escape' && value) {
            e.stopPropagation()
            onChange('')
          }
        }}
        placeholder={placeholder}
        className={`pl-9 pr-8 bg-card/60 hover:bg-card focus:bg-background ${className}`}
      />
      {value && (
        <button
          type="button"
          onClick={() => onChange('')}
          className="absolute right-2.5 p-0.5 rounded-md text-muted-foreground/60 hover:text-foreground hover:bg-muted/80 transition-colors cursor-pointer"
          title="Clear search (Esc)"
        >
          <X size={14} />
        </button>
      )}
    </div>
  )
}
