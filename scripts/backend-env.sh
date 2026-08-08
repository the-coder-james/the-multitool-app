# Sourced, not executed: resolves SUPABASE_URL / SUPABASE_ANON_KEY for builds.
# Precedence: explicit env vars > .env.prod > local stack via the Mac's LAN IP.
# Expects cwd = repo root.

if [ -z "${SUPABASE_URL:-}" ] && [ -f .env.prod ]; then
  set -a
  . ./.env.prod
  set +a
fi

if [ -z "${SUPABASE_URL:-}" ]; then
  SUPABASE_URL="http://$(ipconfig getifaddr en0):54351"
  SUPABASE_ANON_KEY="${SUPABASE_ANON_KEY:-sb_publishable_ACJWlzQHlZjBrEguHvfOxg_3BJgxAaH}"
  echo "backend: local stack via LAN IP ($SUPABASE_URL) — .env.prod not filled in"
else
  : "${SUPABASE_ANON_KEY:?SUPABASE_ANON_KEY not set — fill it in .env.prod}"
  echo "backend: $SUPABASE_URL"
fi
