# Supabase Migration Guide

## Overview
Peggy has been successfully migrated from Firebase to **Supabase** for the database, authentication, and realtime features.

## What Changed

### Dependencies
- **Removed:** `firebase_core`, `firebase_auth`, `google_sign_in`, `cloud_firestore`
- **Added:** `supabase_flutter: ^2.0.0`

### Services
- **New:** `SupabaseAuthService` - Replaces Firebase Auth
- **New:** `SupabaseDatabaseService` - Replaces Firestore
- **Kept:** Biometric and PIN authentication (local, still works)

### Database
- **PostgreSQL** replaces Firestore
- **Realtime subscriptions** for live updates
- **Row-level security (RLS)** for data protection

## Step 1: Create Supabase Project

1. Go to [supabase.com](https://supabase.com)
2. Sign up or log in
3. Click **"New Project"**
4. Enter project details:
   - **Name:** `peggy` (or your choice)
   - **Password:** Create a strong password
   - **Region:** Choose closest to your location
5. Click **"Create new project"** and wait for initialization (~2 minutes)

## Step 2: Get Your Credentials

Once your project is ready:

1. Go to **Settings** → **API**
2. Copy these values:
   - **Project URL** → `YOUR_SUPABASE_URL`
   - **Anon Key** (under "Project API keys") → `YOUR_SUPABASE_ANON_KEY`

Example:
```
supabaseUrl = 'https://your-project.supabase.co'
supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...'
```

## Step 3: Update Configuration

Edit `lib/supabase_options.dart`:

```dart
const String supabaseUrl = 'https://your-project.supabase.co';
const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...';
```

## Step 4: Create Database Schema

Go to **SQL Editor** in Supabase Console and run this SQL:

```sql
-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Users table
CREATE TABLE public.users (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  email TEXT UNIQUE NOT NULL,
  display_name TEXT NOT NULL,
  photo_url TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  CONSTRAINT users_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE
);

-- Transactions table
CREATE TABLE public.transactions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  amount DECIMAL(15, 2) NOT NULL,
  type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
  category TEXT NOT NULL,
  date TIMESTAMP WITH TIME ZONE NOT NULL,
  description TEXT,
  pocket_id UUID,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  INDEX idx_user_id (user_id),
  INDEX idx_date (date),
  INDEX idx_category (category),
  INDEX idx_type (type)
);

-- Pockets table
CREATE TABLE public.pockets (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  target_amount DECIMAL(15, 2) DEFAULT 0,
  description TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  INDEX idx_user_id (user_id)
);

-- Goals & Wishlist table
CREATE TABLE public.goals (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description TEXT,
  target_amount DECIMAL(15, 2) NOT NULL DEFAULT 0,
  allocated_amount DECIMAL(15, 2) NOT NULL DEFAULT 0,
  product_url TEXT,
  image_url TEXT,
  target_date DATE,
  priority VARCHAR(20) NOT NULL DEFAULT 'medium' CHECK (priority IN ('low', 'medium', 'high', 'urgent')),
  status VARCHAR(20) NOT NULL DEFAULT 'wishlist' CHECK (status IN ('wishlist', 'in_progress', 'reached', 'purchased', 'abandoned')),
  pocket_id UUID REFERENCES public.pockets(id) ON DELETE SET NULL,
  currency VARCHAR(10) DEFAULT 'IDR',
  category VARCHAR(50) DEFAULT 'general',
  notes TEXT,
  purchased_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  INDEX idx_user_id (user_id),
  INDEX idx_status (status)
);

-- Enable Row Level Security
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pockets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.goals ENABLE ROW LEVEL SECURITY;

-- RLS Policies for users table
CREATE POLICY "Users can view their own data"
  ON public.users FOR SELECT
  USING (auth.uid() = id);

CREATE POLICY "Users can update their own data"
  ON public.users FOR UPDATE
  USING (auth.uid() = id);

CREATE POLICY "Users can insert their own data"
  ON public.users FOR INSERT
  WITH CHECK (auth.uid() = id);

-- RLS Policies for transactions table
CREATE POLICY "Users can view their own transactions"
  ON public.transactions FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own transactions"
  ON public.transactions FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own transactions"
  ON public.transactions FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own transactions"
  ON public.transactions FOR DELETE
  USING (auth.uid() = user_id);

-- RLS Policies for pockets table
CREATE POLICY "Users can view their own pockets"
  ON public.pockets FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own pockets"
  ON public.pockets FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own pockets"
  ON public.pockets FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own pockets"
  ON public.pockets FOR DELETE
  USING (auth.uid() = user_id);

-- RLS Policies for goals table
CREATE POLICY "Users can view their own goals"
  ON public.goals FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own goals"
  ON public.goals FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own goals"
  ON public.goals FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own goals"
  ON public.goals FOR DELETE
  USING (auth.uid() = user_id);

-- Function to create user profile on signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.users (id, email, display_name)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'display_name', NEW.email)
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to auto-create user profile on signup
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
```

## Step 5: Enable Auth Methods

In Supabase Console:
1. Go to **Authentication** → **Providers**
2. Enable **Email**:
   - Toggle "Email" to ON
   - Set "Confirm email" to OFF (for development)

## Step 6: Run Flutter App

```bash
flutter pub get
flutter run
```

The app will now use Supabase for:
- ✅ User authentication (email/password)
- ✅ Transaction storage (PostgreSQL)
- ✅ Real-time subscriptions
- ✅ Secure data access (RLS)

## Migration Checklist

- [x] Add `supabase_flutter` dependency
- [x] Create `SupabaseAuthService`
- [x] Create `SupabaseDatabaseService`
- [x] Update `main.dart` to initialize Supabase
- [x] Create database schema in Supabase
- [ ] Fill credentials in `lib/supabase_options.dart` (USER ACTION)
- [ ] Test authentication flow
- [ ] Test transaction creation/retrieval
- [ ] Test real-time updates

## API Reference

### SupabaseAuthService

```dart
// Sign up
await supabaseAuth.signUpWithEmail(
  email: 'user@example.com',
  password: 'password123',
  displayName: 'John Doe',
);

// Sign in
await supabaseAuth.signInWithEmail(
  email: 'user@example.com',
  password: 'password123',
);

// Sign out
await supabaseAuth.signOut();

// Get current user
final user = supabaseAuth.currentUser;
final userId = supabaseAuth.currentUserId;

// Listen to auth changes
supabaseAuth.authStateChanges.listen((event) {
  print('Auth state changed: ${event.session}');
});
```

### SupabaseDatabaseService

```dart
// Create transaction
final txId = await db.createTransaction(
  title: 'Lunch',
  amount: 50000,
  type: 'expense',
  category: 'food',
  date: DateTime.now(),
  description: 'Lunch at cafe',
);

// Get transactions
final transactions = await db.getTransactions();

// Listen to real-time updates
db.getTransactionsStream().listen((transactions) {
  print('Transactions updated: $transactions');
});

// Delete transaction
await db.deleteTransaction(txId);
```

## Troubleshooting

| Issue | Solution |
|-------|----------|
| "Table does not exist" | Run SQL schema creation (Step 4) |
| "Unauthorized" | Check RLS policies are enabled |
| "Invalid credentials" | Verify `supabase_options.dart` values |
| "Connection timeout" | Check internet connection and Supabase status |
| Auth not persisting | Supabase Flutter handles this automatically |

## Free Tier Limits

Supabase free tier includes:
- **Database:** 500MB storage
- **Auth:** Unlimited users
- **API:** 50,000 requests/day
- **Real-time:** 2,000 concurrent connections

See [supabase pricing](https://supabase.com/pricing) for upgrades.

## Next Steps

1. **Test the app** - Verify login, transaction creation works
2. **Migrate existing data** - If you have Firebase data to migrate
3. **Setup backups** - Enable automated backups in Supabase settings
4. **Monitor usage** - Check Database tab for performance

## Resources

- [Supabase Docs](https://supabase.com/docs)
- [PostgreSQL Tutorial](https://www.postgresql.org/docs/current/tutorial.html)
- [Row Level Security Guide](https://supabase.com/docs/guides/auth/row-level-security)
- [Realtime Subscriptions](https://supabase.com/docs/guides/realtime)

## Support

If you encounter issues:
1. Check [Supabase Status](https://status.supabase.com)
2. Review logs in Supabase Console → **Logs**
3. Test API in **API Docs** tab in Supabase Console
