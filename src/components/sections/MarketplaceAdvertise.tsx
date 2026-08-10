import { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { supabase } from '@/integrations/supabase/client';
import SectionHeader from './SectionHeader';
import { ExternalLink } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { useClickTracking } from '@/hooks/useClickTracking';
import type { Tables } from '@/integrations/supabase/types';

type Advertisement = Tables<'advertisements'>;
type Listing = Tables<'listings'>;

interface NormalizedAd {
  id: string;
  title: string;
  description: string | null;
  website: string | null;
  banner_url: string | null;
  vip_level: string | null;
  slug: string | null;
  source: 'advertisements' | 'listings';
}

const marketplaceCategoryIds = ['mu_websites', 'mu_server_files', 'mu_protection', 'mu_app_developer', 'mu_launchers', 'mu_installers', 'mu_hosting'];

const fallbackAds: NormalizedAd[] = [
  { id: '1', title: 'Arcana GRAND OPENING', description: 'xp rates 9000 x', website: 'arcana-files.com', banner_url: 'https://images.unsplash.com/photo-1550745165-9bc0b252726f?w=268&h=60&fit=crop', vip_level: 'gold', slug: null, source: 'advertisements' },
  { id: '2', title: 'MU Premium Files', description: 'Season 17 Part 2', website: 'mupremium.net', banner_url: 'https://images.unsplash.com/photo-1511512578047-dfb367046420?w=268&h=60&fit=crop', vip_level: 'diamond', slug: null, source: 'advertisements' },
  { id: '3', title: 'Dragon MU Store', description: 'Custom Systems', website: 'dragonmu-store.com', banner_url: 'https://images.unsplash.com/photo-1538481199705-c710c4e965fc?w=268&h=60&fit=crop', vip_level: 'none', slug: null, source: 'advertisements' },
];

const MarketplaceAdvertise = () => {
  const [ads, setAds] = useState<NormalizedAd[]>([]);
  const { trackAdClick } = useClickTracking();

  useEffect(() => {
    const fetchAds = async () => {
      const normalizedAds: NormalizedAd[] = [];

      // Fetch from advertisements table
      const { data: adData } = await supabase
        .from('advertisements')
        .select('*')
        .eq('is_active', true)
        .eq('ad_type', 'marketplace')
        .order('rotation_order');

      if (adData) {
        adData.forEach(a => {
          normalizedAds.push({
            id: a.id,
            title: a.title,
            description: a.description,
            website: a.website,
            banner_url: a.banner_url,
            vip_level: a.vip_level,
            slug: (a as any).slug || null,
            source: 'advertisements',
          });
        });
      }

      // Fetch from listings table (seller catalog with marketplace categories)
      const { data: listData } = await supabase
        .from('listings')
        .select('*')
        .eq('is_active', true)
        .eq('is_published', true)
        .in('category', marketplaceCategoryIds)
        .order('created_at', { ascending: false });

      if (listData) {
        listData.forEach(l => {
          normalizedAds.push({
            id: l.id,
            title: l.title,
            description: l.short_description || l.description,
            website: l.website,
            banner_url: l.image_url,
            vip_level: null,
            slug: null,
            source: 'listings',
          });
        });
      }

      if (normalizedAds.length > 0) {
        const shuffled = normalizedAds.sort(() => Math.random() - 0.5);
        setAds(shuffled);
      }
    };
    fetchAds();
  }, []);

  const allAds = ads.length > 0 ? ads : fallbackAds;
  const displayAds = allAds.slice(0, 10);

  return (
    <div className="glass-card overflow-hidden flex flex-col">
      <SectionHeader 
        title="MU Online Marketplace Advertise" 
        subtitle="Websites, Server Files, Antihack etc."
      />
      <div className="flex-1 p-2 space-y-2 overflow-y-auto scrollbar-thin">
        {displayAds.map((ad) => (
          <Link
            key={ad.id}
            to={ad.source === 'listings' ? `/marketplace` : `/marketplace-ads/${ad.slug || ad.id}`}
            onClick={() => trackAdClick(ad.id, ad.website)}
            className="ad-banner block relative group"
          >
            <div className="flex items-center gap-2 p-1.5 bg-muted/30 rounded border border-border/30">
              {ad.vip_level && ad.vip_level !== 'none' && (
                <span className={`vip-badge ${ad.vip_level === 'gold' ? 'vip-gold' : 'vip-diamond'} shrink-0`}>
                  VIP
                </span>
              )}
              {ad.banner_url && (
                <img 
                  src={ad.banner_url} 
                  alt={ad.title}
                  className="w-16 h-8 object-cover rounded shrink-0"
                />
              )}
              <div className="flex-1 min-w-0">
                <p className="text-xs font-semibold text-foreground truncate">{ad.title}</p>
                <p className="text-[10px] text-muted-foreground truncate">{ad.description}</p>
              </div>
              <ExternalLink size={12} className="text-muted-foreground opacity-0 group-hover:opacity-100 transition-opacity shrink-0" />
            </div>
          </Link>
        ))}
      </div>
      <div className="p-2 border-t border-border/30">
        <Button variant="outline" size="sm" className="w-full text-xs" asChild>
          <Link to="/marketplace">View All Marketplace Ads</Link>
        </Button>
      </div>
    </div>
  );
};

export default MarketplaceAdvertise;
