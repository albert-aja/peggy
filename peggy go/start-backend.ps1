$env:SUPABASE_JWT_SECRET = $env:SUPABASE_JWT_SECRET
Write-Host "Starting backend (simple) on :8080..."
cd $PSScriptRoot
go run ./backend/cmd/simple