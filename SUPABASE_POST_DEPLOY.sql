-- Run this in Supabase SQL Editor: https://supabase.com/dashboard/project/woqmtrzvwlcsynxuozgr/sql/new

-- 1. Allow anon role to execute is_admin() (fixes 401 for unauthenticated visitors)
GRANT EXECUTE ON FUNCTION public.is_admin() TO anon;
GRANT EXECUTE ON FUNCTION public.has_role(uuid, app_role) TO anon;

-- 2. Sync existing listings data (set is_published = true where is_active = true)
UPDATE listings SET is_published = true WHERE is_active = true;
