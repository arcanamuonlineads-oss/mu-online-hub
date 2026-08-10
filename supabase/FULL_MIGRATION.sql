-- ============================================================================
-- MU NEXUS HUB - FULL CONSOLIDATED MIGRATION
-- Generated from 22 Supabase migrations (2026-01-05 through 2026-07-10)
-- Execute on a fresh Supabase project to create the complete schema.
-- ============================================================================


-- ============================================================================
-- MIGRATION 1: 20260105015721 - Initial Schema (Enums, Tables, RLS, Functions, Triggers)
-- ============================================================================

-- Create enum for user roles
CREATE TYPE public.app_role AS ENUM ('admin', 'moderator', 'user');

-- Create enum for ad types
CREATE TYPE public.ad_type AS ENUM ('marketplace', 'services');

-- Create enum for vip levels
CREATE TYPE public.vip_level AS ENUM ('none', 'gold', 'diamond');

-- Create user profiles table
CREATE TABLE public.profiles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT,
  display_name TEXT,
  avatar_url TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create user roles table (separate from profiles for security)
CREATE TABLE public.user_roles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role app_role NOT NULL DEFAULT 'user',
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(user_id, role)
);

-- Create servers table
CREATE TABLE public.servers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  season TEXT NOT NULL,
  part TEXT NOT NULL,
  exp_rate TEXT NOT NULL,
  features TEXT[] DEFAULT '{}',
  website TEXT NOT NULL,
  banner_url TEXT,
  is_premium BOOLEAN DEFAULT false,
  is_active BOOLEAN DEFAULT true,
  open_date DATE,
  expires_at TIMESTAMP WITH TIME ZONE,
  rotation_order INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create advertisements table
CREATE TABLE public.advertisements (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  ad_type ad_type NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  website TEXT NOT NULL,
  banner_url TEXT,
  vip_level vip_level DEFAULT 'none',
  is_active BOOLEAN DEFAULT true,
  rotation_order INTEGER DEFAULT 0,
  expires_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create premium text servers table
CREATE TABLE public.premium_text_servers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  exp_rate TEXT NOT NULL,
  version TEXT NOT NULL,
  website TEXT NOT NULL,
  open_date TEXT,
  is_active BOOLEAN DEFAULT true,
  rotation_order INTEGER DEFAULT 0,
  expires_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create partners table (admin only)
CREATE TABLE public.partners (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  info TEXT,
  website TEXT NOT NULL,
  image_url TEXT,
  is_active BOOLEAN DEFAULT true,
  display_order INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create arcana projects table (admin only)
CREATE TABLE public.arcana_projects (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  info TEXT,
  website TEXT NOT NULL,
  image_url TEXT,
  is_active BOOLEAN DEFAULT true,
  display_order INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create premium banners table (admin only)
CREATE TABLE public.premium_banners (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  website TEXT NOT NULL,
  image_url TEXT NOT NULL,
  is_active BOOLEAN DEFAULT true,
  display_order INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create rotating promos table
CREATE TABLE public.rotating_promos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  promo_type TEXT NOT NULL CHECK (promo_type IN ('discount', 'event')),
  text TEXT NOT NULL,
  highlight TEXT NOT NULL,
  link TEXT,
  is_active BOOLEAN DEFAULT true,
  expires_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS on all tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.servers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.advertisements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.premium_text_servers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.partners ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.arcana_projects ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.premium_banners ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rotating_promos ENABLE ROW LEVEL SECURITY;

-- Create security definer function to check roles (avoids infinite recursion)
CREATE OR REPLACE FUNCTION public.has_role(_user_id UUID, _role app_role)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.user_roles
    WHERE user_id = _user_id
      AND role = _role
  )
$$;

-- Create function to check if user is admin
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.user_roles
    WHERE user_id = auth.uid()
      AND role = 'admin'
  )
$$;

-- Profiles policies
CREATE POLICY "Profiles are viewable by everyone" ON public.profiles
  FOR SELECT USING (true);

CREATE POLICY "Users can update their own profile" ON public.profiles
  FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own profile" ON public.profiles
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- User roles policies (admin only for management)
CREATE POLICY "Users can view their own roles" ON public.user_roles
  FOR SELECT USING (auth.uid() = user_id OR public.is_admin());

CREATE POLICY "Only admins can manage roles" ON public.user_roles
  FOR ALL USING (public.is_admin());

-- Servers policies
CREATE POLICY "Active servers are viewable by everyone" ON public.servers
  FOR SELECT USING (is_active = true OR auth.uid() = user_id OR public.is_admin());

CREATE POLICY "Users can create their own servers" ON public.servers
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own servers" ON public.servers
  FOR UPDATE USING (auth.uid() = user_id OR public.is_admin());

CREATE POLICY "Users can delete their own servers" ON public.servers
  FOR DELETE USING (auth.uid() = user_id OR public.is_admin());

-- Advertisements policies
CREATE POLICY "Active ads are viewable by everyone" ON public.advertisements
  FOR SELECT USING (is_active = true OR auth.uid() = user_id OR public.is_admin());

CREATE POLICY "Users can create their own ads" ON public.advertisements
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own ads" ON public.advertisements
  FOR UPDATE USING (auth.uid() = user_id OR public.is_admin());

CREATE POLICY "Users can delete their own ads" ON public.advertisements
  FOR DELETE USING (auth.uid() = user_id OR public.is_admin());

-- Premium text servers policies
CREATE POLICY "Active premium text servers are viewable by everyone" ON public.premium_text_servers
  FOR SELECT USING (is_active = true OR auth.uid() = user_id OR public.is_admin());

CREATE POLICY "Users can create their own premium text servers" ON public.premium_text_servers
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own premium text servers" ON public.premium_text_servers
  FOR UPDATE USING (auth.uid() = user_id OR public.is_admin());

CREATE POLICY "Users can delete their own premium text servers" ON public.premium_text_servers
  FOR DELETE USING (auth.uid() = user_id OR public.is_admin());

-- Partners policies (admin only for management, public read for active)
CREATE POLICY "Active partners are viewable by everyone" ON public.partners
  FOR SELECT USING (is_active = true OR public.is_admin());

CREATE POLICY "Only admins can manage partners" ON public.partners
  FOR ALL USING (public.is_admin());

-- Arcana projects policies
CREATE POLICY "Active arcana projects are viewable by everyone" ON public.arcana_projects
  FOR SELECT USING (is_active = true OR public.is_admin());

CREATE POLICY "Only admins can manage arcana projects" ON public.arcana_projects
  FOR ALL USING (public.is_admin());

-- Premium banners policies
CREATE POLICY "Active premium banners are viewable by everyone" ON public.premium_banners
  FOR SELECT USING (is_active = true OR public.is_admin());

CREATE POLICY "Only admins can manage premium banners" ON public.premium_banners
  FOR ALL USING (public.is_admin());

-- Rotating promos policies
CREATE POLICY "Active promos are viewable by everyone" ON public.rotating_promos
  FOR SELECT USING (is_active = true OR public.is_admin());

CREATE POLICY "Only admins can manage promos" ON public.rotating_promos
  FOR ALL USING (public.is_admin());

-- Create function to handle new user signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Create profile
  INSERT INTO public.profiles (user_id, email, display_name)
  VALUES (NEW.id, NEW.email, COALESCE(NEW.raw_user_meta_data->>'display_name', split_part(NEW.email, '@', 1)));
  
  -- Assign default user role
  INSERT INTO public.user_roles (user_id, role)
  VALUES (NEW.id, 'user');
  
  RETURN NEW;
END;
$$;

-- Create trigger for new user signup
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- Create function to update timestamps
CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

-- Create triggers for timestamp updates
CREATE TRIGGER update_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_servers_updated_at
  BEFORE UPDATE ON public.servers
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_advertisements_updated_at
  BEFORE UPDATE ON public.advertisements
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_partners_updated_at
  BEFORE UPDATE ON public.partners
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_arcana_projects_updated_at
  BEFORE UPDATE ON public.arcana_projects
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_premium_banners_updated_at
  BEFORE UPDATE ON public.premium_banners
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();


-- ============================================================================
-- MIGRATION 2: 20260106142048 - Storage Buckets, Payments, Pricing Packages
-- ============================================================================

-- Create storage buckets for file uploads
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES 
  ('banners', 'banners', true, 5242880, ARRAY['image/jpeg', 'image/png', 'image/gif', 'image/webp']),
  ('server-banners', 'server-banners', true, 5242880, ARRAY['image/jpeg', 'image/png', 'image/gif', 'image/webp']),
  ('ad-banners', 'ad-banners', true, 5242880, ARRAY['image/jpeg', 'image/png', 'image/gif', 'image/webp']);

-- RLS policies for banners bucket (admin only for premium banners)
CREATE POLICY "Admin can upload premium banners"
ON storage.objects FOR INSERT
WITH CHECK (bucket_id = 'banners' AND public.is_admin());

CREATE POLICY "Admin can update premium banners"
ON storage.objects FOR UPDATE
USING (bucket_id = 'banners' AND public.is_admin());

CREATE POLICY "Admin can delete premium banners"
ON storage.objects FOR DELETE
USING (bucket_id = 'banners' AND public.is_admin());

CREATE POLICY "Anyone can view premium banners"
ON storage.objects FOR SELECT
USING (bucket_id = 'banners');

-- RLS policies for server-banners bucket (users can manage their own)
CREATE POLICY "Users can upload server banners"
ON storage.objects FOR INSERT
WITH CHECK (bucket_id = 'server-banners' AND auth.uid()::text = (storage.foldername(name))[1]);

CREATE POLICY "Users can update their server banners"
ON storage.objects FOR UPDATE
USING (bucket_id = 'server-banners' AND auth.uid()::text = (storage.foldername(name))[1]);

CREATE POLICY "Users can delete their server banners"
ON storage.objects FOR DELETE
USING (bucket_id = 'server-banners' AND auth.uid()::text = (storage.foldername(name))[1]);

CREATE POLICY "Anyone can view server banners"
ON storage.objects FOR SELECT
USING (bucket_id = 'server-banners');

-- RLS policies for ad-banners bucket (users can manage their own)
CREATE POLICY "Users can upload ad banners"
ON storage.objects FOR INSERT
WITH CHECK (bucket_id = 'ad-banners' AND auth.uid()::text = (storage.foldername(name))[1]);

CREATE POLICY "Users can update their ad banners"
ON storage.objects FOR UPDATE
USING (bucket_id = 'ad-banners' AND auth.uid()::text = (storage.foldername(name))[1]);

CREATE POLICY "Users can delete their ad banners"
ON storage.objects FOR DELETE
USING (bucket_id = 'ad-banners' AND auth.uid()::text = (storage.foldername(name))[1]);

CREATE POLICY "Anyone can view ad banners"
ON storage.objects FOR SELECT
USING (bucket_id = 'ad-banners');

-- Create payments table for Stripe integration
CREATE TABLE public.payments (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  stripe_session_id TEXT,
  stripe_payment_intent_id TEXT,
  amount INTEGER NOT NULL,
  currency TEXT NOT NULL DEFAULT 'usd',
  status TEXT NOT NULL DEFAULT 'pending',
  product_type TEXT NOT NULL,
  product_id UUID,
  duration_days INTEGER NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  completed_at TIMESTAMP WITH TIME ZONE,
  metadata JSONB
);

-- Enable RLS on payments
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;

-- Users can view their own payments
CREATE POLICY "Users can view their own payments"
ON public.payments FOR SELECT
USING (auth.uid() = user_id);

-- System can insert payments (via edge function with service role)
CREATE POLICY "Service role can manage payments"
ON public.payments FOR ALL
USING (true)
WITH CHECK (true);

-- Create pricing_packages table
CREATE TABLE public.pricing_packages (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  product_type TEXT NOT NULL,
  duration_days INTEGER NOT NULL,
  price_cents INTEGER NOT NULL,
  features TEXT[],
  is_active BOOLEAN DEFAULT true,
  display_order INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS on pricing_packages
ALTER TABLE public.pricing_packages ENABLE ROW LEVEL SECURITY;

-- Anyone can view active packages
CREATE POLICY "Anyone can view active packages"
ON public.pricing_packages FOR SELECT
USING (is_active = true);

-- Admin can manage packages
CREATE POLICY "Admin can manage packages"
ON public.pricing_packages FOR ALL
USING (public.is_admin());

-- Insert default pricing packages (will be replaced in migration 12)
INSERT INTO public.pricing_packages (name, description, product_type, duration_days, price_cents, features, display_order) VALUES
('Premium Listing - 7 Days', 'Get your server featured in the top listings', 'premium_listing', 7, 499, ARRAY['Top placement', 'Highlighted border', 'Priority display'], 1),
('Premium Listing - 15 Days', 'Get your server featured in the top listings', 'premium_listing', 15, 899, ARRAY['Top placement', 'Highlighted border', 'Priority display'], 2),
('Premium Listing - 30 Days', 'Get your server featured in the top listings', 'premium_listing', 30, 1499, ARRAY['Top placement', 'Highlighted border', 'Priority display'], 3),
('VIP Gold - 7 Days', 'Gold VIP badge and enhanced visibility', 'vip_gold', 7, 999, ARRAY['Gold VIP badge', 'Enhanced visibility', 'Featured in rotation'], 4),
('VIP Gold - 15 Days', 'Gold VIP badge and enhanced visibility', 'vip_gold', 15, 1799, ARRAY['Gold VIP badge', 'Enhanced visibility', 'Featured in rotation'], 5),
('VIP Gold - 30 Days', 'Gold VIP badge and enhanced visibility', 'vip_gold', 30, 2999, ARRAY['Gold VIP badge', 'Enhanced visibility', 'Featured in rotation'], 6),
('VIP Diamond - 7 Days', 'Diamond VIP with maximum exposure', 'vip_diamond', 7, 1999, ARRAY['Diamond VIP badge', 'Maximum exposure', 'Premium banner slot'], 7),
('VIP Diamond - 15 Days', 'Diamond VIP with maximum exposure', 'vip_diamond', 15, 3499, ARRAY['Diamond VIP badge', 'Maximum exposure', 'Premium banner slot'], 8),
('VIP Diamond - 30 Days', 'Diamond VIP with maximum exposure', 'vip_diamond', 30, 5999, ARRAY['Diamond VIP badge', 'Maximum exposure', 'Premium banner slot'], 9),
('Top Banner - 7 Days', 'Your banner at the top of the homepage', 'top_banner', 7, 2499, ARRAY['Homepage banner', 'Maximum visibility', 'Click tracking'], 10),
('Top Banner - 15 Days', 'Your banner at the top of the homepage', 'top_banner', 15, 4499, ARRAY['Homepage banner', 'Maximum visibility', 'Click tracking'], 11),
('Top Banner - 30 Days', 'Your banner at the top of the homepage', 'top_banner', 30, 7999, ARRAY['Homepage banner', 'Maximum visibility', 'Click tracking'], 12),
('Rotating Promo - 7 Days', 'Featured promotional message', 'rotating_promo', 7, 799, ARRAY['Rotating display', 'Custom message', 'Link included'], 13),
('Rotating Promo - 15 Days', 'Featured promotional message', 'rotating_promo', 15, 1399, ARRAY['Rotating display', 'Custom message', 'Link included'], 14),
('Rotating Promo - 30 Days', 'Featured promotional message', 'rotating_promo', 30, 2499, ARRAY['Rotating display', 'Custom message', 'Link included'], 15);


-- ============================================================================
-- MIGRATION 3: 20260107181751 - Ad Click Tracking, Extensions
-- ============================================================================

-- Add click tracking table for ads
CREATE TABLE public.ad_clicks (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  ad_id UUID NOT NULL REFERENCES public.advertisements(id) ON DELETE CASCADE,
  clicked_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.ad_clicks ENABLE ROW LEVEL SECURITY;

-- Anyone can insert clicks (anonymous tracking)
CREATE POLICY "Anyone can record ad clicks"
ON public.ad_clicks FOR INSERT
WITH CHECK (true);

-- Admins and ad owners can view clicks
CREATE POLICY "Ad owners and admins can view clicks"
ON public.ad_clicks FOR SELECT
USING (
  public.is_admin() OR 
  EXISTS (
    SELECT 1 FROM public.advertisements 
    WHERE advertisements.id = ad_clicks.ad_id 
    AND advertisements.user_id = auth.uid()
  )
);

-- Add click count to servers table for tracking
ALTER TABLE public.servers ADD COLUMN IF NOT EXISTS click_count INTEGER DEFAULT 0;

-- Create index for efficient click counting
CREATE INDEX idx_ad_clicks_ad_id ON public.ad_clicks(ad_id);
CREATE INDEX idx_ad_clicks_clicked_at ON public.ad_clicks(clicked_at);

-- Enable pg_cron and pg_net extensions for scheduled jobs
CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA pg_catalog;
CREATE EXTENSION IF NOT EXISTS pg_net WITH SCHEMA extensions;


-- ============================================================================
-- MIGRATION 4: 20260111205135 - Marketplace Seller System
-- ============================================================================

-- Create seller categories enum
CREATE TYPE public.seller_category AS ENUM ('websites', 'server_files', 'antihack', 'launchers', 'custom_scripts');

-- Create user_type enum for distinguishing buyers from sellers
CREATE TYPE public.user_type AS ENUM ('buyer', 'seller');

-- Add user_type to profiles
ALTER TABLE public.profiles ADD COLUMN user_type public.user_type DEFAULT 'buyer';

-- Create seller_categories table to track which categories a seller offers
CREATE TABLE public.seller_categories (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  category public.seller_category NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(user_id, category)
);

-- Enable RLS on seller_categories
ALTER TABLE public.seller_categories ENABLE ROW LEVEL SECURITY;

-- Create listings table for seller products/services
CREATE TABLE public.listings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  category public.seller_category NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  price_usd DECIMAL(10,2),
  image_url TEXT,
  website TEXT,
  is_published BOOLEAN DEFAULT false,
  is_active BOOLEAN DEFAULT true,
  published_at TIMESTAMP WITH TIME ZONE,
  expires_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS on listings
ALTER TABLE public.listings ENABLE ROW LEVEL SECURITY;

-- Create listing_packages for premium publishing
CREATE TABLE public.listing_packages (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  duration_days INTEGER NOT NULL,
  price_cents INTEGER NOT NULL,
  features TEXT[],
  is_active BOOLEAN DEFAULT true,
  display_order INTEGER DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS on listing_packages
ALTER TABLE public.listing_packages ENABLE ROW LEVEL SECURITY;

-- Create listing_purchases to track premium purchases for listings
CREATE TABLE public.listing_purchases (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  listing_id UUID NOT NULL REFERENCES public.listings(id) ON DELETE CASCADE,
  user_id UUID NOT NULL,
  package_id UUID REFERENCES public.listing_packages(id),
  amount INTEGER NOT NULL,
  currency TEXT DEFAULT 'usd',
  stripe_session_id TEXT,
  stripe_payment_intent_id TEXT,
  status TEXT DEFAULT 'pending',
  duration_days INTEGER NOT NULL,
  completed_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS on listing_purchases
ALTER TABLE public.listing_purchases ENABLE ROW LEVEL SECURITY;

-- RLS Policies for seller_categories
CREATE POLICY "Users can view their own seller categories"
ON public.seller_categories FOR SELECT
USING (auth.uid() = user_id OR is_admin());

CREATE POLICY "Sellers can create their own categories"
ON public.seller_categories FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Sellers can delete their own categories"
ON public.seller_categories FOR DELETE
USING (auth.uid() = user_id);

-- RLS Policies for listings
CREATE POLICY "Published listings are viewable by everyone"
ON public.listings FOR SELECT
USING (is_published = true OR auth.uid() = user_id OR is_admin());

CREATE POLICY "Sellers can create their own listings"
ON public.listings FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Sellers can update their own listings"
ON public.listings FOR UPDATE
USING (auth.uid() = user_id OR is_admin());

CREATE POLICY "Sellers can delete their own listings"
ON public.listings FOR DELETE
USING (auth.uid() = user_id OR is_admin());

-- RLS Policies for listing_packages
CREATE POLICY "Anyone can view active packages"
ON public.listing_packages FOR SELECT
USING (is_active = true);

CREATE POLICY "Admins can manage packages"
ON public.listing_packages FOR ALL
USING (is_admin());

-- RLS Policies for listing_purchases
CREATE POLICY "Users can view their own purchases"
ON public.listing_purchases FOR SELECT
USING (auth.uid() = user_id OR is_admin());

CREATE POLICY "Service role can manage purchases"
ON public.listing_purchases FOR ALL
USING (true)
WITH CHECK (true);

-- Create trigger for updated_at on listings
CREATE TRIGGER update_listings_updated_at
BEFORE UPDATE ON public.listings
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

-- Insert default listing packages
INSERT INTO public.listing_packages (name, description, duration_days, price_cents, features, display_order)
VALUES
  ('7 Days', 'Advertise your listing for 7 days', 7, 999, ARRAY['Featured on marketplace', 'Homepage visibility', 'Priority placement'], 1),
  ('14 Days', 'Advertise your listing for 14 days', 14, 1799, ARRAY['Featured on marketplace', 'Homepage visibility', 'Priority placement', 'Extended reach'], 2),
  ('30 Days', 'Advertise your listing for 30 days', 30, 2999, ARRAY['Featured on marketplace', 'Homepage visibility', 'Priority placement', 'Maximum exposure', 'Badge highlight'], 3);


-- ============================================================================
-- MIGRATION 5: 20260113181828 - Extended Seller Categories, Stripe Connect
-- ============================================================================

-- Add new values to the seller_category enum
ALTER TYPE public.seller_category ADD VALUE IF NOT EXISTS 'mu_websites';
ALTER TYPE public.seller_category ADD VALUE IF NOT EXISTS 'mu_server_files';
ALTER TYPE public.seller_category ADD VALUE IF NOT EXISTS 'mu_protection';
ALTER TYPE public.seller_category ADD VALUE IF NOT EXISTS 'mu_app_developer';
ALTER TYPE public.seller_category ADD VALUE IF NOT EXISTS 'mu_launchers';
ALTER TYPE public.seller_category ADD VALUE IF NOT EXISTS 'mu_installers';
ALTER TYPE public.seller_category ADD VALUE IF NOT EXISTS 'mu_hosting';
ALTER TYPE public.seller_category ADD VALUE IF NOT EXISTS 'server_development';
ALTER TYPE public.seller_category ADD VALUE IF NOT EXISTS 'design_branding';
ALTER TYPE public.seller_category ADD VALUE IF NOT EXISTS 'skins_customization';
ALTER TYPE public.seller_category ADD VALUE IF NOT EXISTS 'media';
ALTER TYPE public.seller_category ADD VALUE IF NOT EXISTS 'promotion';
ALTER TYPE public.seller_category ADD VALUE IF NOT EXISTS 'streaming';
ALTER TYPE public.seller_category ADD VALUE IF NOT EXISTS 'content_creators';
ALTER TYPE public.seller_category ADD VALUE IF NOT EXISTS 'event_master';
ALTER TYPE public.seller_category ADD VALUE IF NOT EXISTS 'marketing_growth';

-- Add stripe_account_id to profiles for Stripe Connect
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS stripe_account_id text;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS stripe_onboarding_complete boolean DEFAULT false;


-- ============================================================================
-- MIGRATION 6: 20260114154535 - Reviews, User Stats, Seller Payouts
-- ============================================================================

-- Create reviews table for marketplace listings
CREATE TABLE public.reviews (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  listing_id UUID NOT NULL REFERENCES public.listings(id) ON DELETE CASCADE,
  purchase_id UUID REFERENCES public.listing_purchases(id),
  reviewer_id UUID NOT NULL,
  seller_id UUID NOT NULL,
  rating INTEGER NOT NULL CHECK (rating >= 1 AND rating <= 5),
  title TEXT,
  content TEXT,
  is_verified_purchase BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create user_stats table for tracking XP and badges
CREATE TABLE public.user_stats (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL UNIQUE,
  total_spent_cents INTEGER DEFAULT 0,
  total_earned_cents INTEGER DEFAULT 0,
  purchases_count INTEGER DEFAULT 0,
  sales_count INTEGER DEFAULT 0,
  buyer_xp INTEGER DEFAULT 0,
  seller_xp INTEGER DEFAULT 0,
  buyer_level INTEGER DEFAULT 1,
  seller_level INTEGER DEFAULT 1,
  badges TEXT[] DEFAULT '{}',
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create seller_payouts table for tracking payout history
CREATE TABLE public.seller_payouts (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  purchase_id UUID REFERENCES public.listing_purchases(id),
  listing_id UUID REFERENCES public.listings(id),
  amount_cents INTEGER NOT NULL,
  platform_fee_cents INTEGER DEFAULT 0,
  net_amount_cents INTEGER NOT NULL,
  stripe_transfer_id TEXT,
  status TEXT DEFAULT 'pending',
  paid_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS on all new tables
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_stats ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.seller_payouts ENABLE ROW LEVEL SECURITY;

-- Reviews policies
CREATE POLICY "Reviews are viewable by everyone" 
ON public.reviews FOR SELECT 
USING (true);

CREATE POLICY "Buyers can create reviews for their purchases" 
ON public.reviews FOR INSERT 
WITH CHECK (auth.uid() = reviewer_id);

CREATE POLICY "Buyers can update their own reviews" 
ON public.reviews FOR UPDATE 
USING (auth.uid() = reviewer_id);

CREATE POLICY "Buyers can delete their own reviews or admins" 
ON public.reviews FOR DELETE 
USING (auth.uid() = reviewer_id OR is_admin());

-- User stats policies
CREATE POLICY "User stats are viewable by everyone" 
ON public.user_stats FOR SELECT 
USING (true);

CREATE POLICY "Users can insert their own stats" 
ON public.user_stats FOR INSERT 
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Service role can manage all stats" 
ON public.user_stats FOR ALL 
USING (true);

-- Seller payouts policies
CREATE POLICY "Sellers can view their own payouts" 
ON public.seller_payouts FOR SELECT 
USING (auth.uid() = user_id OR is_admin());

CREATE POLICY "Service role can manage payouts" 
ON public.seller_payouts FOR ALL 
USING (true);

-- Add seller_id column to listing_purchases for easier querying
ALTER TABLE public.listing_purchases ADD COLUMN IF NOT EXISTS seller_id UUID;

-- Create indexes for performance
CREATE INDEX IF NOT EXISTS idx_reviews_listing_id ON public.reviews(listing_id);
CREATE INDEX IF NOT EXISTS idx_reviews_seller_id ON public.reviews(seller_id);
CREATE INDEX IF NOT EXISTS idx_reviews_reviewer_id ON public.reviews(reviewer_id);
CREATE INDEX IF NOT EXISTS idx_user_stats_user_id ON public.user_stats(user_id);
CREATE INDEX IF NOT EXISTS idx_seller_payouts_user_id ON public.seller_payouts(user_id);
CREATE INDEX IF NOT EXISTS idx_listing_purchases_seller_id ON public.listing_purchases(seller_id);

-- Create function to update user stats after purchase completion
CREATE OR REPLACE FUNCTION public.update_user_stats_on_purchase()
RETURNS TRIGGER AS $$
DECLARE
  xp_earned INTEGER;
  buyer_badges TEXT[];
  seller_badges TEXT[];
BEGIN
  IF NEW.status = 'completed' AND OLD.status != 'completed' THEN
    -- Calculate XP (1 XP per dollar spent)
    xp_earned := NEW.amount / 100;
    
    -- Update buyer stats
    INSERT INTO public.user_stats (user_id, total_spent_cents, purchases_count, buyer_xp)
    VALUES (NEW.user_id, NEW.amount, 1, xp_earned)
    ON CONFLICT (user_id) DO UPDATE SET
      total_spent_cents = user_stats.total_spent_cents + NEW.amount,
      purchases_count = user_stats.purchases_count + 1,
      buyer_xp = user_stats.buyer_xp + xp_earned,
      buyer_level = CASE 
        WHEN user_stats.buyer_xp + xp_earned >= 1000 THEN 5
        WHEN user_stats.buyer_xp + xp_earned >= 500 THEN 4
        WHEN user_stats.buyer_xp + xp_earned >= 200 THEN 3
        WHEN user_stats.buyer_xp + xp_earned >= 100 THEN 2
        ELSE 1
      END,
      updated_at = now();
    
    -- Update seller stats if seller_id is set
    IF NEW.seller_id IS NOT NULL THEN
      INSERT INTO public.user_stats (user_id, total_earned_cents, sales_count, seller_xp)
      VALUES (NEW.seller_id, NEW.amount, 1, xp_earned)
      ON CONFLICT (user_id) DO UPDATE SET
        total_earned_cents = user_stats.total_earned_cents + NEW.amount,
        sales_count = user_stats.sales_count + 1,
        seller_xp = user_stats.seller_xp + xp_earned,
        seller_level = CASE 
          WHEN user_stats.seller_xp + xp_earned >= 1000 THEN 5
          WHEN user_stats.seller_xp + xp_earned >= 500 THEN 4
          WHEN user_stats.seller_xp + xp_earned >= 200 THEN 3
          WHEN user_stats.seller_xp + xp_earned >= 100 THEN 2
          ELSE 1
        END,
        updated_at = now();
    END IF;
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Create trigger for updating stats
CREATE TRIGGER on_purchase_completed
  AFTER UPDATE ON public.listing_purchases
  FOR EACH ROW
  EXECUTE FUNCTION public.update_user_stats_on_purchase();

-- Function to update badges based on thresholds
CREATE OR REPLACE FUNCTION public.update_user_badges()
RETURNS TRIGGER AS $$
DECLARE
  new_badges TEXT[] := '{}';
BEGIN
  -- Buyer badges
  IF NEW.total_spent_cents >= 10000 THEN -- $100+
    new_badges := array_append(new_badges, 'bronze_buyer');
  END IF;
  IF NEW.total_spent_cents >= 50000 THEN -- $500+
    new_badges := array_append(new_badges, 'silver_buyer');
  END IF;
  IF NEW.total_spent_cents >= 100000 THEN -- $1000+
    new_badges := array_append(new_badges, 'gold_buyer');
  END IF;
  
  -- Seller badges
  IF NEW.total_earned_cents >= 10000 THEN -- $100+
    new_badges := array_append(new_badges, 'bronze_seller');
  END IF;
  IF NEW.total_earned_cents >= 50000 THEN -- $500+
    new_badges := array_append(new_badges, 'silver_seller');
  END IF;
  IF NEW.total_earned_cents >= 100000 THEN -- $1000+
    new_badges := array_append(new_badges, 'gold_seller');
  END IF;
  
  -- Trusted badges
  IF NEW.sales_count >= 10 THEN
    new_badges := array_append(new_badges, 'trusted_seller');
  END IF;
  IF NEW.purchases_count >= 10 THEN
    new_badges := array_append(new_badges, 'loyal_buyer');
  END IF;
  
  NEW.badges := new_badges;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SET search_path = public;

CREATE TRIGGER on_stats_update_badges
  BEFORE UPDATE ON public.user_stats
  FOR EACH ROW
  EXECUTE FUNCTION public.update_user_badges();


-- ============================================================================
-- MIGRATION 7: 20260116042723 - Messages Table
-- NOTE: The conversations VIEW was created here but dropped in migration 8 and
--       replaced by a function in migration 9. Omitted for clean execution.
-- ============================================================================

-- Create messages table for buyer-seller communication
CREATE TABLE public.messages (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  sender_id UUID NOT NULL,
  receiver_id UUID NOT NULL,
  listing_id UUID REFERENCES public.listings(id) ON DELETE SET NULL,
  content TEXT NOT NULL,
  is_read BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable Row Level Security
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;

-- Create policies for messages
CREATE POLICY "Users can view their own messages"
ON public.messages
FOR SELECT
USING (auth.uid() = sender_id OR auth.uid() = receiver_id);

CREATE POLICY "Users can send messages"
ON public.messages
FOR INSERT
WITH CHECK (auth.uid() = sender_id);

CREATE POLICY "Users can mark their received messages as read"
ON public.messages
FOR UPDATE
USING (auth.uid() = receiver_id);

-- Enable realtime for messages
ALTER PUBLICATION supabase_realtime ADD TABLE public.messages;

-- Create index for faster message queries
CREATE INDEX idx_messages_sender ON public.messages(sender_id);
CREATE INDEX idx_messages_receiver ON public.messages(receiver_id);
CREATE INDEX idx_messages_listing ON public.messages(listing_id);
CREATE INDEX idx_messages_created_at ON public.messages(created_at DESC);


-- ============================================================================
-- MIGRATION 8+9: 20260116042745/042805 - Conversations Function
-- Migration 8 dropped the VIEW and created the function; migration 9 fixed the
-- search_path. Only the final version from migration 9 is included below.
-- ============================================================================

-- Create a secure function to get conversations for the current user
CREATE OR REPLACE FUNCTION public.get_user_conversations()
RETURNS TABLE (
  conversation_id TEXT,
  conversation_partner UUID,
  listing_id UUID,
  last_message TEXT,
  last_message_at TIMESTAMP WITH TIME ZONE,
  has_unread BOOLEAN
)
LANGUAGE sql
SECURITY INVOKER
STABLE
SET search_path = public
AS $$
  SELECT DISTINCT ON (
    CASE 
      WHEN sender_id < receiver_id THEN sender_id || '-' || receiver_id
      ELSE receiver_id || '-' || sender_id
    END
  )
    CASE 
      WHEN sender_id < receiver_id THEN sender_id || '-' || receiver_id
      ELSE receiver_id || '-' || sender_id
    END as conversation_id,
    CASE 
      WHEN sender_id = auth.uid() THEN receiver_id
      ELSE sender_id
    END as conversation_partner,
    listing_id,
    content as last_message,
    created_at as last_message_at,
    CASE WHEN receiver_id = auth.uid() AND is_read = false THEN true ELSE false END as has_unread
  FROM public.messages
  WHERE sender_id = auth.uid() OR receiver_id = auth.uid()
  ORDER BY 
    CASE 
      WHEN sender_id < receiver_id THEN sender_id || '-' || receiver_id
      ELSE receiver_id || '-' || sender_id
    END,
    created_at DESC
$$;


-- ============================================================================
-- MIGRATION 10: 20260117185040 - Listing Views & Notifications
-- ============================================================================

-- Create listing_views table for tracking views per listing
CREATE TABLE public.listing_views (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  listing_id UUID NOT NULL REFERENCES public.listings(id) ON DELETE CASCADE,
  viewer_id UUID,
  viewed_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  ip_hash TEXT
);

-- Enable RLS
ALTER TABLE public.listing_views ENABLE ROW LEVEL SECURITY;

-- Anyone can insert views (for tracking)
CREATE POLICY "Anyone can record listing views"
ON public.listing_views
FOR INSERT
WITH CHECK (true);

-- Sellers can view analytics for their own listings
CREATE POLICY "Sellers can view their listing analytics"
ON public.listing_views
FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM public.listings 
    WHERE listings.id = listing_views.listing_id 
    AND listings.user_id = auth.uid()
  )
);

-- Create index for faster queries
CREATE INDEX idx_listing_views_listing_id ON public.listing_views(listing_id);
CREATE INDEX idx_listing_views_viewed_at ON public.listing_views(viewed_at);

-- Create notifications table
CREATE TABLE public.notifications (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  type TEXT NOT NULL,
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  data JSONB,
  is_read BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

-- Users can only see their own notifications
CREATE POLICY "Users can view their own notifications"
ON public.notifications
FOR SELECT
USING (auth.uid() = user_id);

-- Users can update their own notifications (mark as read)
CREATE POLICY "Users can update their own notifications"
ON public.notifications
FOR UPDATE
USING (auth.uid() = user_id);

-- System can insert notifications (via service role in edge functions)
CREATE POLICY "System can insert notifications"
ON public.notifications
FOR INSERT
WITH CHECK (true);

-- Create indexes
CREATE INDEX idx_notifications_user_id ON public.notifications(user_id);
CREATE INDEX idx_notifications_is_read ON public.notifications(is_read);
CREATE INDEX idx_notifications_created_at ON public.notifications(created_at);

-- Enable realtime for notifications
ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;


-- ============================================================================
-- MIGRATION 11: 20260118091233 - Payment Methods & Settings
-- ============================================================================

-- Create table for user payment methods (for buyers to save their preferred payment methods)
CREATE TABLE public.user_payment_methods (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  payment_type TEXT NOT NULL CHECK (payment_type IN ('stripe', 'paypal')),
  is_default BOOLEAN DEFAULT false,
  stripe_customer_id TEXT,
  stripe_payment_method_id TEXT,
  paypal_email TEXT,
  last_four TEXT,
  card_brand TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create table for seller payment preferences (which methods they accept)
CREATE TABLE public.seller_payment_settings (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL UNIQUE,
  stripe_enabled BOOLEAN DEFAULT false,
  paypal_enabled BOOLEAN DEFAULT false,
  paypal_email TEXT,
  preferred_method TEXT CHECK (preferred_method IN ('stripe', 'paypal')),
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Create table for admin payment configuration
CREATE TABLE public.payment_config (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  config_key TEXT NOT NULL UNIQUE,
  config_value TEXT,
  is_enabled BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- Enable RLS
ALTER TABLE public.user_payment_methods ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.seller_payment_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_config ENABLE ROW LEVEL SECURITY;

-- RLS policies for user_payment_methods
CREATE POLICY "Users can view their own payment methods"
ON public.user_payment_methods
FOR SELECT
USING (auth.uid() = user_id);

CREATE POLICY "Users can create their own payment methods"
ON public.user_payment_methods
FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own payment methods"
ON public.user_payment_methods
FOR UPDATE
USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own payment methods"
ON public.user_payment_methods
FOR DELETE
USING (auth.uid() = user_id);

-- RLS policies for seller_payment_settings
CREATE POLICY "Sellers can view their own payment settings"
ON public.seller_payment_settings
FOR SELECT
USING (auth.uid() = user_id);

CREATE POLICY "Sellers can create their own payment settings"
ON public.seller_payment_settings
FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Sellers can update their own payment settings"
ON public.seller_payment_settings
FOR UPDATE
USING (auth.uid() = user_id);

-- Public can view seller payment settings to know payment options
CREATE POLICY "Anyone can view seller payment settings"
ON public.seller_payment_settings
FOR SELECT
USING (true);

-- RLS policies for payment_config (admin only via is_admin function)
CREATE POLICY "Admins can view payment config"
ON public.payment_config
FOR SELECT
USING (public.is_admin());

CREATE POLICY "Admins can manage payment config"
ON public.payment_config
FOR ALL
USING (public.is_admin());

-- Insert default payment config rows
INSERT INTO public.payment_config (config_key, config_value, is_enabled) VALUES
('stripe', NULL, true),
('paypal', NULL, false);

-- Add triggers for updated_at
CREATE TRIGGER update_user_payment_methods_updated_at
BEFORE UPDATE ON public.user_payment_methods
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();

CREATE TRIGGER update_seller_payment_settings_updated_at
BEFORE UPDATE ON public.seller_payment_settings
FOR EACH ROW
EXECUTE FUNCTION public.update_updated_at_column();


-- ============================================================================
-- MIGRATION 12: 20260121225954 - Slot-Based Pricing System
-- ============================================================================

-- Add slot_id to pricing_packages to link each package to a homepage slot
ALTER TABLE public.pricing_packages ADD COLUMN IF NOT EXISTS slot_id INTEGER;

-- Add slot_id to servers table
ALTER TABLE public.servers ADD COLUMN IF NOT EXISTS slot_id INTEGER;

-- Add slot_id to premium_text_servers table
ALTER TABLE public.premium_text_servers ADD COLUMN IF NOT EXISTS slot_id INTEGER;

-- Add slot_id to premium_banners table
ALTER TABLE public.premium_banners ADD COLUMN IF NOT EXISTS slot_id INTEGER;

-- Add slot_id to advertisements table
ALTER TABLE public.advertisements ADD COLUMN IF NOT EXISTS slot_id INTEGER;

-- Add slot_id to rotating_promos table
ALTER TABLE public.rotating_promos ADD COLUMN IF NOT EXISTS slot_id INTEGER;

-- Delete existing pricing packages to replace with slot-based ones
DELETE FROM public.pricing_packages;

-- Insert new slot-based packages
-- Slot 1: Marketplace Advertise
INSERT INTO public.pricing_packages (name, description, product_type, duration_days, price_cents, features, display_order, slot_id) VALUES
('Marketplace Ad - 7 Days', 'Premium advertising for marketplace listings', 'marketplace_ad', 7, 999, ARRAY['Create your listing', 'Activate your listing', 'Add your banner', 'Promote your product'], 1, 1),
('Marketplace Ad - 15 Days', 'Premium advertising for marketplace listings', 'marketplace_ad', 15, 1799, ARRAY['Create your listing', 'Activate your listing', 'Add your banner', 'Promote your product'], 2, 1),
('Marketplace Ad - 30 Days', 'Premium advertising for marketplace listings', 'marketplace_ad', 30, 2999, ARRAY['Create your listing', 'Activate your listing', 'Add your banner', 'Promote your product'], 3, 1);

-- Slot 2: Services Advertise
INSERT INTO public.pricing_packages (name, description, product_type, duration_days, price_cents, features, display_order, slot_id) VALUES
('Services Ad - 7 Days', 'Premium advertising for services listings', 'services_ad', 7, 999, ARRAY['Create your listing', 'Activate your listing', 'Add your banner', 'Promote your skill'], 4, 2),
('Services Ad - 15 Days', 'Premium advertising for services listings', 'services_ad', 15, 1799, ARRAY['Create your listing', 'Activate your listing', 'Add your banner', 'Promote your skill'], 5, 2),
('Services Ad - 30 Days', 'Premium advertising for services listings', 'services_ad', 30, 2999, ARRAY['Create your listing', 'Activate your listing', 'Add your banner', 'Promote your skill'], 6, 2);

-- Slot 3: Top 50 Servers
INSERT INTO public.pricing_packages (name, description, product_type, duration_days, price_cents, features, display_order, slot_id) VALUES
('Top 50 Server - 7 Days', 'Premium advertising for Top 50 slot', 'top50_server', 7, 1499, ARRAY['Create your listing', 'Activate your listing', 'Add your banner', 'Add server info', 'Promote your server'], 7, 3),
('Top 50 Server - 15 Days', 'Premium advertising for Top 50 slot', 'top50_server', 15, 2699, ARRAY['Create your listing', 'Activate your listing', 'Add your banner', 'Add server info', 'Promote your server'], 8, 3),
('Top 50 Server - 30 Days', 'Premium advertising for Top 50 slot', 'top50_server', 30, 4499, ARRAY['Create your listing', 'Activate your listing', 'Add your banner', 'Add server info', 'Promote your server'], 9, 3);

-- Slot 4: Premium Text Servers
INSERT INTO public.pricing_packages (name, description, product_type, duration_days, price_cents, features, display_order, slot_id) VALUES
('Premium Text Server - 7 Days', 'Premium advertising for text listing', 'premium_text', 7, 799, ARRAY['6 slots monthly', 'Add server info', 'VIP tag', 'Rotational placement', 'Promote your server'], 10, 4),
('Premium Text Server - 15 Days', 'Premium advertising for text listing', 'premium_text', 15, 1399, ARRAY['6 slots monthly', 'Add server info', 'VIP tag', 'Rotational placement', 'Promote your server'], 11, 4),
('Premium Text Server - 30 Days', 'Premium advertising for text listing', 'premium_text', 30, 2299, ARRAY['6 slots monthly', 'Add server info', 'VIP tag', 'Rotational placement', 'Promote your server'], 12, 4);

-- Slot 5: Main Banner
INSERT INTO public.pricing_packages (name, description, product_type, duration_days, price_cents, features, display_order, slot_id) VALUES
('Main Banner - 7 Days', 'Premium advertising main banner slot', 'main_banner', 7, 2499, ARRAY['3 slots monthly', 'Add server banner', 'Premium carousel display', 'Promote your server', 'Be 1 of the top 3'], 13, 5),
('Main Banner - 15 Days', 'Premium advertising main banner slot', 'main_banner', 15, 4499, ARRAY['3 slots monthly', 'Add server banner', 'Premium carousel display', 'Promote your server', 'Be 1 of the top 3'], 14, 5),
('Main Banner - 30 Days', 'Premium advertising main banner slot', 'main_banner', 30, 7499, ARRAY['3 slots monthly', 'Add server banner', 'Premium carousel display', 'Promote your server', 'Be 1 of the top 3'], 15, 5);

-- Slot 6: Upcoming & Recent Servers (FREE)
INSERT INTO public.pricing_packages (name, description, product_type, duration_days, price_cents, features, display_order, slot_id) VALUES
('Upcoming Server - FREE', 'Free advertising for upcoming servers', 'upcoming_server', 30, 0, ARRAY['Any server', '3 rotation earliest to open', '3 rotation online already', 'No banner'], 16, 6);

-- Slot 7: Partner Discounts
INSERT INTO public.pricing_packages (name, description, product_type, duration_days, price_cents, features, display_order, slot_id) VALUES
('Partner Discount - 7 Days', 'Premium advertising for discounts & promotions', 'partner_discount', 7, 1299, ARRAY['3 slots monthly', 'Add server banner', 'Promotional content', 'Time-limited visibility', 'Be 1 of the top 3'], 17, 7),
('Partner Discount - 15 Days', 'Premium advertising for discounts & promotions', 'partner_discount', 15, 2299, ARRAY['3 slots monthly', 'Add server banner', 'Promotional content', 'Time-limited visibility', 'Be 1 of the top 3'], 18, 7),
('Partner Discount - 30 Days', 'Premium advertising for discounts & promotions', 'partner_discount', 30, 3799, ARRAY['3 slots monthly', 'Add server banner', 'Promotional content', 'Time-limited visibility', 'Be 1 of the top 3'], 19, 7);

-- Slot 8: Server Events
INSERT INTO public.pricing_packages (name, description, product_type, duration_days, price_cents, features, display_order, slot_id) VALUES
('Server Event - 7 Days', 'Premium advertising for server events', 'server_event', 7, 999, ARRAY['Limited text info', 'Event date display', 'Event-based visibility', 'Promote any event'], 20, 8),
('Server Event - 15 Days', 'Premium advertising for server events', 'server_event', 15, 1799, ARRAY['Limited text info', 'Event date display', 'Event-based visibility', 'Promote any event'], 21, 8),
('Server Event - 30 Days', 'Premium advertising for server events', 'server_event', 30, 2999, ARRAY['Limited text info', 'Event date display', 'Event-based visibility', 'Promote any event'], 22, 8);

-- Create slot_purchases table to track which slots users have purchased
CREATE TABLE IF NOT EXISTS public.slot_purchases (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  package_id UUID REFERENCES public.pricing_packages(id),
  slot_id INTEGER NOT NULL,
  product_type TEXT NOT NULL,
  expires_at TIMESTAMP WITH TIME ZONE,
  is_active BOOLEAN DEFAULT true,
  stripe_session_id TEXT,
  stripe_payment_intent_id TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  completed_at TIMESTAMP WITH TIME ZONE
);

-- Enable RLS on slot_purchases
ALTER TABLE public.slot_purchases ENABLE ROW LEVEL SECURITY;

-- RLS policies for slot_purchases
CREATE POLICY "Users can view their own slot purchases"
  ON public.slot_purchases FOR SELECT
  USING (auth.uid() = user_id OR is_admin());

CREATE POLICY "Service role can manage slot purchases"
  ON public.slot_purchases FOR ALL
  USING (true)
  WITH CHECK (true);

-- Create index for quick lookup
CREATE INDEX IF NOT EXISTS idx_slot_purchases_user ON public.slot_purchases(user_id);
CREATE INDEX IF NOT EXISTS idx_slot_purchases_slot ON public.slot_purchases(slot_id);
CREATE INDEX IF NOT EXISTS idx_slot_purchases_active ON public.slot_purchases(is_active, expires_at);
CREATE INDEX IF NOT EXISTS idx_pricing_packages_slot ON public.pricing_packages(slot_id);


-- ============================================================================
-- MIGRATION 13: 20260124164928 - Rotating Promos Enhancement (User/Listing Links)
-- ============================================================================

-- Add user_id and listing_id columns to rotating_promos for Slot 7 Partner Discounts
-- This allows Slot 7 promos to be linked to existing marketplace/services listings

ALTER TABLE public.rotating_promos 
ADD COLUMN IF NOT EXISTS user_id UUID REFERENCES auth.users(id);

ALTER TABLE public.rotating_promos 
ADD COLUMN IF NOT EXISTS listing_id UUID REFERENCES public.listings(id);

-- Add listing_type to know which type of listing is being promoted
ALTER TABLE public.rotating_promos 
ADD COLUMN IF NOT EXISTS listing_type TEXT CHECK (listing_type IN ('marketplace', 'services'));

-- Create index for faster lookups
CREATE INDEX IF NOT EXISTS idx_rotating_promos_user_id ON public.rotating_promos(user_id);
CREATE INDEX IF NOT EXISTS idx_rotating_promos_listing_id ON public.rotating_promos(listing_id);

-- Update RLS policies to allow users to manage their own promos
DROP POLICY IF EXISTS "Users can view all active promos" ON public.rotating_promos;
DROP POLICY IF EXISTS "Users can create their own promos" ON public.rotating_promos;
DROP POLICY IF EXISTS "Users can update their own promos" ON public.rotating_promos;
DROP POLICY IF EXISTS "Users can delete their own promos" ON public.rotating_promos;

-- Enable RLS
ALTER TABLE public.rotating_promos ENABLE ROW LEVEL SECURITY;

-- Anyone can view active promos
CREATE POLICY "Anyone can view active promos" 
ON public.rotating_promos 
FOR SELECT 
USING (is_active = true);

-- Users can create their own promos
CREATE POLICY "Users can create their own promos" 
ON public.rotating_promos 
FOR INSERT 
WITH CHECK (auth.uid() = user_id);

-- Users can update their own promos
CREATE POLICY "Users can update their own promos" 
ON public.rotating_promos 
FOR UPDATE 
USING (auth.uid() = user_id);

-- Users can delete their own promos
CREATE POLICY "Users can delete their own promos" 
ON public.rotating_promos 
FOR DELETE 
USING (auth.uid() = user_id);

-- Admins can do everything
CREATE POLICY "Admins can manage all promos" 
ON public.rotating_promos 
FOR ALL 
USING (public.is_admin());


-- ============================================================================
-- MIGRATION 14: 20260127181636 - Payment Config Access for Authenticated Users
-- ============================================================================

-- Add RLS policy to allow authenticated users to read payment_config for paypal status
-- This fixes the issue where non-admin sellers couldn't see PayPal enablement status

-- Drop existing restrictive policy if it exists (for paypal key only)
DROP POLICY IF EXISTS "Anyone can view payment config" ON public.payment_config;

-- Create a more permissive read policy for specific config keys
CREATE POLICY "Authenticated users can view payment enablement status"
ON public.payment_config
FOR SELECT
TO authenticated
USING (config_key IN ('stripe', 'paypal', 'paypal_email'));


-- ============================================================================
-- MIGRATION 15: 20260201100000 - Rotating Promos Draft Mode (Slot 7/8)
-- ============================================================================

ALTER TABLE public.rotating_promos ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can create their own rotating promos" ON public.rotating_promos;
CREATE POLICY "Users can create their own rotating promos"
ON public.rotating_promos
FOR INSERT
WITH CHECK (
  public.is_admin()
  OR (
    auth.uid() = user_id
    AND slot_id IN (7, 8)
    AND (
      COALESCE(is_active, false) = false
      OR EXISTS (
        SELECT 1
        FROM public.slot_purchases sp
        WHERE sp.user_id = auth.uid()
          AND sp.slot_id = rotating_promos.slot_id
          AND sp.is_active = true
          AND (sp.expires_at IS NULL OR sp.expires_at > now())
      )
    )
    AND (
      (slot_id = 7 AND promo_type = 'discount' AND listing_id IS NOT NULL AND listing_type IN ('marketplace', 'services') AND COALESCE(is_active, false) = false)
      OR (slot_id = 8 AND promo_type = 'event')
    )
  )
);

DROP POLICY IF EXISTS "Users can update their own rotating promos" ON public.rotating_promos;
CREATE POLICY "Users can update their own rotating promos"
ON public.rotating_promos
FOR UPDATE
USING (
  public.is_admin()
  OR (auth.uid() = user_id AND slot_id IN (7, 8))
)
WITH CHECK (
  public.is_admin()
  OR (
    auth.uid() = user_id
    AND slot_id IN (7, 8)
    AND (
      COALESCE(is_active, false) = false
      OR EXISTS (
        SELECT 1
        FROM public.slot_purchases sp
        WHERE sp.user_id = auth.uid()
          AND sp.slot_id = rotating_promos.slot_id
          AND sp.is_active = true
          AND (sp.expires_at IS NULL OR sp.expires_at > now())
      )
    )
    AND (
      (slot_id = 7 AND promo_type = 'discount' AND listing_id IS NOT NULL AND listing_type IN ('marketplace', 'services') AND COALESCE(is_active, false) = false)
      OR (slot_id = 8 AND promo_type = 'event')
    )
  )
);


-- ============================================================================
-- MIGRATION 16: 20260202120000 - Ad Pricing & Category Fields
-- ============================================================================

alter table public.advertisements
add column if not exists price_usd numeric null;

alter table public.advertisements
add column if not exists category public.seller_category null;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'advertisements_price_usd_nonnegative'
  ) then
    alter table public.advertisements
    add constraint advertisements_price_usd_nonnegative
    check (price_usd is null or price_usd >= 0);
  end if;
end $$;


-- ============================================================================
-- MIGRATION 17: 20260211173145 - Slugs, Extended Server Fields, Voting System
-- ============================================================================

-- Add slug and extended fields to servers table
ALTER TABLE public.servers ADD COLUMN IF NOT EXISTS slug text UNIQUE;
ALTER TABLE public.servers ADD COLUMN IF NOT EXISTS long_description text;
ALTER TABLE public.servers ADD COLUMN IF NOT EXISTS discord_link text;
ALTER TABLE public.servers ADD COLUMN IF NOT EXISTS logo_url text;
ALTER TABLE public.servers ADD COLUMN IF NOT EXISTS voting_enabled boolean DEFAULT true;
ALTER TABLE public.servers ADD COLUMN IF NOT EXISTS is_featured boolean DEFAULT false;

-- Add slug to advertisements table
ALTER TABLE public.advertisements ADD COLUMN IF NOT EXISTS slug text UNIQUE;

-- Create server_votes table
CREATE TABLE public.server_votes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  server_id uuid NOT NULL REFERENCES public.servers(id) ON DELETE CASCADE,
  vote_month integer NOT NULL,
  vote_year integer NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(user_id, server_id, vote_month, vote_year)
);

-- Enable RLS
ALTER TABLE public.server_votes ENABLE ROW LEVEL SECURITY;

-- RLS policies for server_votes
CREATE POLICY "Anyone can view vote counts"
  ON public.server_votes FOR SELECT
  USING (true);

CREATE POLICY "Logged-in users can vote"
  ON public.server_votes FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete their own votes"
  ON public.server_votes FOR DELETE
  USING (auth.uid() = user_id);

CREATE POLICY "Admins can manage all votes"
  ON public.server_votes FOR ALL
  USING (is_admin());

-- Create index for fast ranking queries
CREATE INDEX idx_server_votes_monthly ON public.server_votes (server_id, vote_month, vote_year);
CREATE INDEX idx_server_votes_user ON public.server_votes (user_id, vote_month, vote_year);

-- Enable realtime for server_votes
ALTER PUBLICATION supabase_realtime ADD TABLE public.server_votes;

-- Generate slugs for existing servers
UPDATE public.servers SET slug = LOWER(REPLACE(REPLACE(REPLACE(name, ' ', '-'), '.', ''), ',', '')) || '-' || LEFT(id::text, 8) WHERE slug IS NULL;

-- Generate slugs for existing advertisements
UPDATE public.advertisements SET slug = LOWER(REPLACE(REPLACE(REPLACE(title, ' ', '-'), '.', ''), ',', '')) || '-' || LEFT(id::text, 8) WHERE slug IS NULL;


-- ============================================================================
-- MIGRATION 18: 20260217214957 - Ad Structured Fields
-- ============================================================================

-- Add new structured fields to advertisements table
ALTER TABLE public.advertisements
  ADD COLUMN IF NOT EXISTS short_description text,
  ADD COLUMN IF NOT EXISTS full_description text,
  ADD COLUMN IF NOT EXISTS video_url text,
  ADD COLUMN IF NOT EXISTS delivery_time text,
  ADD COLUMN IF NOT EXISTS price_range text,
  ADD COLUMN IF NOT EXISTS location text,
  ADD COLUMN IF NOT EXISTS experience_level text,
  ADD COLUMN IF NOT EXISTS tags text[] DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS discord_link text,
  ADD COLUMN IF NOT EXISTS supported_seasons text;


-- ============================================================================
-- MIGRATION 19: 20260703200722 - Raffles & Support System
-- ============================================================================

-- RAFFLES
CREATE TABLE public.raffles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  creator_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  prize TEXT NOT NULL,
  banner_url TEXT,
  start_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  end_at TIMESTAMPTZ NOT NULL,
  status TEXT NOT NULL DEFAULT 'active',
  winner_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  participant_count INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
GRANT SELECT ON public.raffles TO anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.raffles TO authenticated;
GRANT ALL ON public.raffles TO service_role;
ALTER TABLE public.raffles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can view raffles" ON public.raffles FOR SELECT USING (true);
CREATE POLICY "Users with active server can create raffles" ON public.raffles
  FOR INSERT TO authenticated WITH CHECK (
    auth.uid() = creator_id
    AND EXISTS (SELECT 1 FROM public.servers WHERE user_id = auth.uid() AND is_active = true)
  );
CREATE POLICY "Creator or admin can update raffle" ON public.raffles
  FOR UPDATE TO authenticated USING (auth.uid() = creator_id OR public.is_admin())
  WITH CHECK (auth.uid() = creator_id OR public.is_admin());
CREATE POLICY "Creator or admin can delete raffle" ON public.raffles
  FOR DELETE TO authenticated USING (auth.uid() = creator_id OR public.is_admin());

CREATE INDEX idx_raffles_status ON public.raffles(status);
CREATE INDEX idx_raffles_end_at ON public.raffles(end_at);
CREATE INDEX idx_raffles_creator ON public.raffles(creator_id);

CREATE TRIGGER raffles_updated_at BEFORE UPDATE ON public.raffles
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

-- RAFFLE ENTRIES
CREATE TABLE public.raffle_entries (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  raffle_id UUID NOT NULL REFERENCES public.raffles(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (raffle_id, user_id)
);
GRANT SELECT ON public.raffle_entries TO anon;
GRANT SELECT, INSERT, DELETE ON public.raffle_entries TO authenticated;
GRANT ALL ON public.raffle_entries TO service_role;
ALTER TABLE public.raffle_entries ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can view entries" ON public.raffle_entries FOR SELECT USING (true);
CREATE POLICY "Users enter active raffles once" ON public.raffle_entries
  FOR INSERT TO authenticated WITH CHECK (
    auth.uid() = user_id
    AND EXISTS (
      SELECT 1 FROM public.raffles r
      WHERE r.id = raffle_id AND r.status = 'active' AND r.end_at > now() AND r.start_at <= now()
    )
  );

CREATE INDEX idx_raffle_entries_raffle ON public.raffle_entries(raffle_id);

CREATE OR REPLACE FUNCTION public.raffle_entry_count_sync()
RETURNS TRIGGER LANGUAGE plpgsql SET search_path = public AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    UPDATE public.raffles SET participant_count = participant_count + 1 WHERE id = NEW.raffle_id;
  ELSIF TG_OP = 'DELETE' THEN
    UPDATE public.raffles SET participant_count = GREATEST(0, participant_count - 1) WHERE id = OLD.raffle_id;
  END IF;
  RETURN NULL;
END;
$$;
CREATE TRIGGER raffle_entries_count_sync
  AFTER INSERT OR DELETE ON public.raffle_entries
  FOR EACH ROW EXECUTE FUNCTION public.raffle_entry_count_sync();

-- SUPPORT CONVERSATIONS
CREATE TABLE public.support_conversations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  last_message TEXT,
  last_message_at TIMESTAMPTZ,
  user_unread_count INTEGER NOT NULL DEFAULT 0,
  admin_unread_count INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'open',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(user_id)
);
GRANT SELECT, INSERT, UPDATE ON public.support_conversations TO authenticated;
GRANT ALL ON public.support_conversations TO service_role;
ALTER TABLE public.support_conversations ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users view own convo, admins all" ON public.support_conversations
  FOR SELECT TO authenticated USING (auth.uid() = user_id OR public.is_admin());
CREATE POLICY "Users create own convo" ON public.support_conversations
  FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users update own, admin any" ON public.support_conversations
  FOR UPDATE TO authenticated USING (auth.uid() = user_id OR public.is_admin())
  WITH CHECK (auth.uid() = user_id OR public.is_admin());

CREATE TRIGGER support_conversations_updated_at BEFORE UPDATE ON public.support_conversations
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

-- SUPPORT MESSAGES
CREATE TABLE public.support_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  conversation_id UUID NOT NULL REFERENCES public.support_conversations(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  is_admin BOOLEAN NOT NULL DEFAULT false,
  content TEXT NOT NULL,
  is_read BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE ON public.support_messages TO authenticated;
GRANT ALL ON public.support_messages TO service_role;
ALTER TABLE public.support_messages ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Participants and admins view messages" ON public.support_messages
  FOR SELECT TO authenticated USING (
    public.is_admin() OR EXISTS (
      SELECT 1 FROM public.support_conversations c WHERE c.id = conversation_id AND c.user_id = auth.uid()
    )
  );
CREATE POLICY "Participants and admins send messages" ON public.support_messages
  FOR INSERT TO authenticated WITH CHECK (
    sender_id = auth.uid() AND (
      public.is_admin() OR EXISTS (
        SELECT 1 FROM public.support_conversations c WHERE c.id = conversation_id AND c.user_id = auth.uid()
      )
    )
  );
CREATE POLICY "Participants mark messages read" ON public.support_messages
  FOR UPDATE TO authenticated USING (
    public.is_admin() OR EXISTS (
      SELECT 1 FROM public.support_conversations c WHERE c.id = conversation_id AND c.user_id = auth.uid()
    )
  );

CREATE INDEX idx_support_messages_convo ON public.support_messages(conversation_id, created_at);

ALTER PUBLICATION supabase_realtime ADD TABLE public.support_messages;
ALTER PUBLICATION supabase_realtime ADD TABLE public.support_conversations;
ALTER PUBLICATION supabase_realtime ADD TABLE public.raffles;
ALTER PUBLICATION supabase_realtime ADD TABLE public.raffle_entries;


-- ============================================================================
-- MIGRATION 20: 20260710020730 - Security Hardening
-- ============================================================================

-- ========== profiles: hide email and stripe_account_id from public/authenticated ==========
DROP POLICY IF EXISTS "Profiles are viewable by everyone" ON public.profiles;

CREATE POLICY "Public can view non-sensitive profile fields"
  ON public.profiles FOR SELECT
  USING (true);

CREATE POLICY "Owners and admins can view full profile"
  ON public.profiles FOR SELECT
  USING (auth.uid() = user_id OR public.is_admin());

-- Column-level restrictions: revoke broad SELECT then re-grant only non-sensitive columns
REVOKE SELECT ON public.profiles FROM anon, authenticated;
GRANT SELECT (id, user_id, display_name, avatar_url, user_type, created_at, updated_at, stripe_onboarding_complete)
  ON public.profiles TO anon, authenticated;
-- Owners/admins fetch email + stripe_account_id via edge functions (service role) or the RPC below
GRANT ALL ON public.profiles TO service_role;

-- RPC so owners/admins can read their sensitive fields safely
CREATE OR REPLACE FUNCTION public.get_my_profile()
RETURNS TABLE (
  id uuid, user_id uuid, email text, display_name text, avatar_url text,
  user_type text, stripe_account_id text, stripe_onboarding_complete boolean,
  created_at timestamptz, updated_at timestamptz
)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public
AS $$
  SELECT p.id, p.user_id, p.email, p.display_name, p.avatar_url,
         p.user_type::text, p.stripe_account_id, p.stripe_onboarding_complete,
         p.created_at, p.updated_at
  FROM public.profiles p
  WHERE p.user_id = auth.uid();
$$;
REVOKE ALL ON FUNCTION public.get_my_profile() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_profile() TO authenticated;

-- ========== seller_payment_settings: drop public policy ==========
DROP POLICY IF EXISTS "Anyone can view seller payment settings" ON public.seller_payment_settings;

-- ========== Service-role policies: scope to service_role only ==========
DROP POLICY IF EXISTS "Service role can manage purchases" ON public.listing_purchases;
CREATE POLICY "Service role manages listing purchases"
  ON public.listing_purchases FOR ALL TO service_role
  USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Service role can manage payments" ON public.payments;
CREATE POLICY "Service role manages payments"
  ON public.payments FOR ALL TO service_role
  USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Service role can manage payouts" ON public.seller_payouts;
CREATE POLICY "Service role manages seller payouts"
  ON public.seller_payouts FOR ALL TO service_role
  USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Service role can manage slot purchases" ON public.slot_purchases;
CREATE POLICY "Service role manages slot purchases"
  ON public.slot_purchases FOR ALL TO service_role
  USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "Service role can manage all stats" ON public.user_stats;
CREATE POLICY "Service role manages user stats"
  ON public.user_stats FOR ALL TO service_role
  USING (true) WITH CHECK (true);

-- ========== notifications: only service role can insert ==========
DROP POLICY IF EXISTS "System can insert notifications" ON public.notifications;
CREATE POLICY "Service role can insert notifications"
  ON public.notifications FOR INSERT TO service_role
  WITH CHECK (true);

-- ========== payment_config: only expose boolean enablement flags to authenticated ==========
DROP POLICY IF EXISTS "Authenticated users can view payment enablement status" ON public.payment_config;
CREATE POLICY "Authenticated users can view enablement flags"
  ON public.payment_config FOR SELECT TO authenticated
  USING (config_key IN ('stripe_enabled', 'paypal_enabled'));

-- ========== raffle_entries: hide from public ==========
DROP POLICY IF EXISTS "Anyone can view entries" ON public.raffle_entries;
CREATE POLICY "Entrants, raffle creators, and admins view entries"
  ON public.raffle_entries FOR SELECT
  USING (
    auth.uid() = user_id
    OR public.is_admin()
    OR EXISTS (
      SELECT 1 FROM public.raffles r
      WHERE r.id = raffle_entries.raffle_id AND r.creator_id = auth.uid()
    )
  );

-- ========== user_stats: owner + admin only ==========
DROP POLICY IF EXISTS "User stats are viewable by everyone" ON public.user_stats;
CREATE POLICY "Owner and admins view user stats"
  ON public.user_stats FOR SELECT
  USING (auth.uid() = user_id OR public.is_admin());

-- ========== server_votes: hide row-level, expose aggregate view ==========
DROP POLICY IF EXISTS "Anyone can view vote counts" ON public.server_votes;
CREATE POLICY "Voters and admins view votes"
  ON public.server_votes FOR SELECT
  USING (auth.uid() = user_id OR public.is_admin());

CREATE OR REPLACE VIEW public.server_vote_counts AS
SELECT server_id, count(*)::bigint AS vote_count
FROM public.server_votes
GROUP BY server_id;
GRANT SELECT ON public.server_vote_counts TO anon, authenticated;

-- ========== Storage: drop broad public LIST/SELECT policies on the three public buckets ==========
DROP POLICY IF EXISTS "Anyone can view ad banners" ON storage.objects;
DROP POLICY IF EXISTS "Anyone can view premium banners" ON storage.objects;
DROP POLICY IF EXISTS "Anyone can view server banners" ON storage.objects;
-- Files remain publicly downloadable via CDN (buckets marked public); LIST via API is no longer allowed.

-- ========== Lock down SECURITY DEFINER functions from anon ==========
REVOKE EXECUTE ON FUNCTION public.has_role(uuid, app_role) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.has_role(uuid, app_role) TO anon, authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.is_admin() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_admin() TO anon, authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.get_user_conversations() FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_user_conversations() TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.update_user_stats_on_purchase() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.update_user_badges() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.update_updated_at_column() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.raffle_entry_count_sync() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;


-- ============================================================================
-- MIGRATION 21: 20260710020749 - Policy Cleanup (Drop Unnecessary Service-Role Policies)
-- ============================================================================

-- service_role bypasses RLS; these policies are unnecessary and trip the "always true" linter
DROP POLICY IF EXISTS "Service role manages listing purchases" ON public.listing_purchases;
DROP POLICY IF EXISTS "Service role manages payments" ON public.payments;
DROP POLICY IF EXISTS "Service role manages seller payouts" ON public.seller_payouts;
DROP POLICY IF EXISTS "Service role manages slot purchases" ON public.slot_purchases;
DROP POLICY IF EXISTS "Service role manages user stats" ON public.user_stats;
DROP POLICY IF EXISTS "Service role can insert notifications" ON public.notifications;

-- Make aggregate view use invoker rights (not creator's)
ALTER VIEW public.server_vote_counts SET (security_invoker = true);


-- ============================================================================
-- MIGRATION 22: 20260710021550 - Raffle Draws (Audit Trail)
-- ============================================================================

CREATE TABLE public.raffle_draws (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  raffle_id uuid NOT NULL REFERENCES public.raffles(id) ON DELETE CASCADE,
  winner_user_id uuid,
  participant_count integer NOT NULL DEFAULT 0,
  participant_ids uuid[] NOT NULL DEFAULT '{}',
  random_seed text NOT NULL,
  random_source text NOT NULL,
  winner_index integer,
  algorithm text NOT NULL DEFAULT 'crypto.getRandomValues:uint32-mod-n',
  drawn_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);

GRANT SELECT ON public.raffle_draws TO anon, authenticated;
GRANT ALL ON public.raffle_draws TO service_role;

ALTER TABLE public.raffle_draws ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Raffle draws are public for verification"
  ON public.raffle_draws FOR SELECT
  USING (true);

CREATE INDEX raffle_draws_raffle_id_idx ON public.raffle_draws(raffle_id);


-- ============================================================================
-- END OF CONSOLIDATED MIGRATION
-- ============================================================================
