# Supabase Migration Guide — MU Online Hub

This guide walks you through migrating from Lovable's Supabase project to your own.

---

## Prerequisites

- A [Supabase](https://supabase.com) account (free tier works)
- [Supabase CLI](https://supabase.com/docs/guides/cli) installed (`npm i -g supabase`)
- Access to your Stripe & PayPal dashboards (to re-generate keys)
- ~30 minutes

---

## Step 1: Create a New Supabase Project

1. Go to [supabase.com/dashboard](https://supabase.com/dashboard)
2. Click **"New Project"**
3. Fill in:
   - **Organization**: Your org (or create one)
   - **Project name**: `mu-online-hub` (or whatever you prefer)
   - **Database password**: Choose a strong password (save it!)
   - **Region**: Closest to your users
4. Click **"Create new project"**
5. Wait ~2 minutes for it to spin up

Once ready, grab these from **Settings → API**:
- **Project URL** (e.g., `https://xxxxxxxx.supabase.co`)
- **Anon/public key** (starts with `eyJ...`)
- **Service role key** (starts with `eyJ...` — keep secret!)

---

## Step 2: Run the Full Database Migration

1. In your Supabase dashboard, go to **SQL Editor** (left sidebar)
2. Click **"New query"**
3. Open the file `supabase/FULL_MIGRATION.sql` from this repo
4. **Copy the entire contents** and paste it into the SQL Editor
5. Click **"Run"** (or press Ctrl+Enter)

This will create:
- All 32 tables
- All enums and types
- All RLS policies (~70+)
- All database functions and triggers
- Storage buckets (banners, server-banners, ad-banners)
- Seed data (pricing packages)
- The `close_raffles` and `expire_listings` cron jobs

> **Tip**: If you get errors about duplicate objects, that's fine — the migration handles IF NOT EXISTS where possible.

---

## Step 3: Enable Required Extensions

In the SQL Editor, run:

```sql
CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA pg_catalog;
CREATE EXTENSION IF NOT EXISTS pg_net WITH SCHEMA extensions;
```

Or enable them via **Database → Extensions** in the dashboard.

---

## Step 4: Enable Realtime

Go to **Database → Replication** (or **Edge Functions → Realtime**):

Enable realtime on these tables:
- `messages`
- `notifications`
- `server_votes`
- `support_conversations`
- `support_messages`
- `raffles`
- `raffle_entries`

---

## Step 5: Deploy Edge Functions

In your terminal:

```bash
# Link to your new project
supabase link --project-ref YOUR_PROJECT_REF

# Deploy all functions
supabase functions deploy
```

Or deploy individually:
```bash
supabase functions deploy activate-draft
supabase functions deploy create-checkout
supabase functions deploy create-slot-checkout
supabase functions deploy create-listing-checkout
supabase functions deploy create-connect-account
supabase functions deploy create-connect-login
supabase functions deploy get-connect-status
supabase functions deploy create-setup-intent
supabase functions deploy create-paypal-order
supabase functions deploy capture-paypal-order
supabase functions deploy stripe-webhook
supabase functions deploy paypal-webhook
supabase functions deploy send-email
supabase functions deploy track-click
supabase functions deploy expire-listings
supabase functions deploy close-raffles
supabase functions deploy test-paypal-config
```

---

## Step 6: Configure Edge Function Secrets

```bash
supabase secrets set \
  STRIPE_SECRET_KEY=sk_live_... \
  STRIPE_WEBHOOK_SECRET=whsec_... \
  STRIPE_PUBLISHABLE_KEY=pk_live_... \
  PAYPAL_CLIENT_ID=... \
  PAYPAL_CLIENT_SECRET=... \
  PAYPAL_MODE=live \
  SENDGRID_API_KEY=... \
  SITE_URL=https://your-domain.com
```

Or set them via **Edge Functions → Secrets** in the dashboard.

### Required Secrets:
| Secret | Where to Get It |
|--------|----------------|
| `STRIPE_SECRET_KEY` | Stripe Dashboard → Developers → API Keys |
| `STRIPE_WEBHOOK_SECRET` | Stripe Dashboard → Developers → Webhooks → your endpoint |
| `STRIPE_PUBLISHABLE_KEY` | Stripe Dashboard → Developers → API Keys |
| `PAYPAL_CLIENT_ID` | PayPal Developer Dashboard → Apps |
| `PAYPAL_CLIENT_SECRET` | PayPal Developer Dashboard → Apps |
| `PAYPAL_MODE` | `sandbox` for testing, `live` for production |
| `SENDGRID_API_KEY` | SendGrid Dashboard → API Keys |
| `SITE_URL` | Your Vercel deployment URL |

---

## Step 7: Configure Auth

Go to **Authentication → Providers**:

1. **Email** is enabled by default
2. Set **Site URL** to your Vercel deployment (e.g., `https://your-app.vercel.app`)
3. Go to **Authentication → Email Templates** and configure:
   - Confirm signup
   - Magic Link
   - Change Email Address
   - Reset Password

### Redirect URLs
Go to **Authentication → URL Configuration**:
- **Site URL**: `https://your-app.vercel.app`
- **Redirect URLs**: Add:
  - `https://your-app.vercel.app/**`
  - `https://your-app.vercel.app/reset-password`

---

## Step 8: Set Up Stripe Connect

1. Go to [Stripe Dashboard → Connect Settings](https://dashboard.stripe.com/connect/settings)
2. Make sure Connect is enabled
3. Set your **platform profile** info
4. Configure **branded notifications** (optional)
5. Update the `create-connect-account` edge function if needed

---

## Step 9: Set Up PayPal

1. Go to [PayPal Developer Dashboard](https://developer.paypal.com/dashboard/)
2. Create an app (or use existing)
3. Get **Client ID** and **Secret**
4. Set up webhooks:
   - Endpoint: `https://YOUR_PROJECT_REF.supabase.co/functions/v1/paypal-webhook`
   - Events: `CHECKOUT.ORDER.APPROVED`, `PAYMENT.CAPTURE.COMPLETED`

---

## Step 10: Update Your Frontend

Update your `.env` file:

```env
VITE_SUPABASE_PROJECT_ID="YOUR_NEW_PROJECT_REF"
VITE_SUPABASE_URL="https://YOUR_NEW_PROJECT_REF.supabase.co"
VITE_SUPABASE_PUBLISHABLE_KEY="YOUR_NEW_ANON_KEY"
```

Update `supabase/config.toml`:

```toml
project_id = "YOUR_NEW_PROJECT_REF"
```

Then commit and push:

```bash
git add .env supabase/config.toml
git commit -m "Migrate to new Supabase project"
git push origin main
```

Vercel will auto-deploy with the new backend.

---

## Step 11: Verify Everything Works

1. **Visit your Vercel URL** — homepage should load
2. **Sign up** with a test account
3. **Create a server listing** — test the full seller flow
4. **Test payments** — use Stripe test mode first
5. **Test support chat** — send a message, check admin panel
6. **Test raffles** — create a raffle with a short end time

---

## Step 12: Re-Stripe Onboarding (For Existing Sellers)

If you had sellers using Stripe Connect on the old project, they'll need to reconnect:

1. Each seller visits `/seller-onboarding`
2. Clicks "Connect with Stripe"
3. Completes onboarding with your new Stripe Connect account

> **Note**: Stripe Connect accounts are per-platform. Your new Supabase = new platform = sellers re-onboard.

---

## Troubleshooting

### "relation does not exist" error
The migration didn't run fully. Check the SQL Editor output for errors and re-run.

### Edge functions returning 401
Check that JWT verification is disabled in `config.toml` for public endpoints (webhooks).

### Images not uploading
Check storage bucket policies in **Storage → Buckets**. Each bucket should have:
- Public read access
- Authenticated write access (or user-specific with `auth.uid() = bucketid`)

### Realtime not working
Make sure you enabled replication on the required tables (Step 4).

### Raffles not auto-closing
The `pg_cron` extension must be enabled and the cron job must be scheduled. Run:
```sql
SELECT cron.schedule('close-raffles-every-minute', '* * * * *', $$
  SELECT net.http_post(
    url := current_setting('app.settings.supabase_url') || '/functions/v1/close-raffles',
    headers := jsonb_build_object(
      'Authorization', 'Bearer ' || current_setting('app.settings.service_role_key'),
      'Content-Type', 'application/json'
    )
  );
$$);
```

---

## What You Now Own

| Component | Location |
|-----------|----------|
| **Frontend** | Vercel (auto-deploys from GitHub) |
| **Database** | Your new Supabase project |
| **Edge Functions** | Your new Supabase project |
| **Storage** | Your new Supabase project |
| **Auth** | Your new Supabase project |
| **Payments** | Your Stripe & PayPal dashboards |

You're now **100% independent** from Lovable's infrastructure. The only thing Lovable provided was the initial code generation — all of which is in your GitHub repo.
