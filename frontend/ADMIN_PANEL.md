# Admin Panel Documentation

## Overview

The admin panel provides a complete CRUD (Create, Read, Update, Delete) interface for managing Categories with real-time search, filtering, and sorting capabilities.

## Features

### 📊 Data Table
- **Sortable Columns** - Click column headers to sort by name or ID
- **Responsive Design** - Works seamlessly on mobile and desktop
- **Edit/Delete Actions** - Quick access to modify or remove entries
- **Pagination-ready** - Structure supports adding pagination easily

### 🔍 Search
- **Full-text Search** - Search across all fields (name, description, ID)
- **Real-time Results** - Updates as you type
- **Case-insensitive** - Find results regardless of letter case

### ➕ CRUD Operations
- **Create** - Add new categories with name and description
- **Read** - View all categories in a data table
- **Update** - Edit existing categories
- **Delete** - Remove categories with confirmation

### 🎨 UI Components

#### DataTable Component
```jsx
<DataTable
  columns={columns}
  data={displayData}
  onEdit={handleEdit}
  onDelete={handleDelete}
  sortConfig={sortConfig}
  onSort={setSortConfig}
  isLoading={loading}
/>
```

**Props:**
- `columns` - Column definitions with key, label, sortable, render
- `data` - Array of data to display
- `onEdit` - Callback when edit button clicked
- `onDelete` - Callback when delete button clicked
- `sortConfig` - Current sort configuration
- `onSort` - Callback to handle sorting
- `isLoading` - Show loading state

#### Modal Component
```jsx
<Modal
  isOpen={isModalOpen}
  onClose={() => setIsModalOpen(false)}
  title="Add New Category"
  size="md"
>
  {/* Form content */}
</Modal>
```

**Props:**
- `isOpen` - Show/hide modal
- `onClose` - Callback when closing
- `title` - Modal title
- `size` - Modal size (sm, md, lg, xl)

#### SearchBar Component
```jsx
<SearchBar
  value={searchQuery}
  onChange={setSearchQuery}
  placeholder="Search..."
/>
```

## State Management

### Zustand Store (categoryStore.js)

**Store Structure:**
```javascript
{
  categories: [],           // Array of categories
  loading: boolean,         // Loading state
  error: string,           // Error message
  sortConfig: {            // Sort configuration
    key: string,
    direction: 'asc' | 'desc'
  }
}
```

**Available Actions:**
- `fetchCategories()` - Fetch all categories from API
- `createCategory(category)` - Create new category
- `updateCategory(id, category)` - Update existing category
- `deleteCategory(id)` - Delete category
- `searchCategories(query)` - Filter categories by query
- `setSortConfig(key)` - Update sort configuration
- `getSortedCategories()` - Get categories sorted by config

## API Endpoints

### Backend API (Go)

All endpoints are prefixed with `/api/`

#### GET /categories
List all categories

**Response:**
```json
[
  {
    "id": 1,
    "name": "Electronics",
    "description": "Electronic devices"
  }
]
```

#### POST /categories
Create new category

**Request:**
```json
{
  "name": "Books",
  "description": "Physical and digital books"
}
```

**Response:** Returns created category with ID

#### GET /categories/:id
Get single category

#### PUT /categories/:id
Update category

#### DELETE /categories/:id
Delete category

## File Structure

```
src/
├── pages/
│   └── Categories.jsx          # Main admin page
├── components/
│   ├── DataTable.jsx           # Table component
│   ├── Modal.jsx               # Modal dialog
│   ├── SearchBar.jsx           # Search input
│   └── ...
├── stores/
│   └── categoryStore.js        # Zustand store
└── lib/
    └── utils.js                # Utilities (cn function)
```

## How to Use

### 1. Add to Navigation

The Categories link is already in the Sidebar. Click to navigate to `/categories`

### 2. View Categories

- Categories load automatically on page mount
- Scroll through the data table
- Click column headers to sort

### 3. Search Categories

- Type in the search bar to filter by name or description
- Results update in real-time

### 4. Create New Category

1. Click "Add Category" button
2. Fill in name and description
3. Click "Create" button
4. Category appears in table immediately

### 5. Edit Category

1. Click edit icon (pencil) in a row
2. Modal opens with pre-filled data
3. Update fields
4. Click "Update" button

### 6. Delete Category

1. Click delete icon (trash) in a row
2. Confirm deletion in dialog
3. Category is removed from table

## Customization

### Add New Columns

Edit the `columns` array in Categories.jsx:

```javascript
const columns = [
  {
    key: 'id',
    label: 'ID',
    sortable: true,
    render: (value) => <span>#{value}</span>,
  },
  // Add new column
  {
    key: 'status',
    label: 'Status',
    sortable: true,
  },
]
```

### Add Form Fields

Edit the form in the Modal:

```javascript
<div className="space-y-2">
  <label className="text-sm font-medium">New Field</label>
  <Input
    value={formData.newField}
    onChange={(e) => setFormData({ ...formData, newField: e.target.value })}
  />
</div>
```

### Customize Styling

All components use Tailwind CSS. Modify utility classes directly in components or update `tailwind.config.js` for global theme changes.

## Error Handling

- **API Errors** - Displayed in red alert box above table
- **Form Errors** - Shown in modal form
- **Loading States** - Show spinner while fetching
- **Validation** - Required fields marked with asterisk

## Performance Tips

- **Sorting** - Done on client-side (works for small datasets)
- **Searching** - Full-text search in memory
- **For large datasets**, consider:
  - Adding pagination
  - Server-side filtering
  - Virtual scrolling
  - Lazy loading

## Next Steps

To create similar admin pages for other entities:

1. Copy `categoryStore.js` and adapt for new entity
2. Copy `Categories.jsx` page component
3. Update API endpoints in store
4. Add navigation link to Sidebar
5. Add route handler in App.jsx

---

For more details on components, see component source files in `src/components/`
