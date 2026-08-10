import { useState, useEffect } from 'react';
import { supabase } from '@/integrations/supabase/client';
import SectionHeader from '@/components/sections/SectionHeader';
import { normalizeExternalUrl } from '@/lib/utils';

interface TextServer {
  id: string;
  name: string;
  exp_rate: string;
  version: string;
  open_date: string | null;
  website: string;
}

const PremiumTextServers = () => {
  const [servers, setServers] = useState<TextServer[]>([]);
  const [currentIndex, setCurrentIndex] = useState(0);
  const [isPaused, setIsPaused] = useState(false);

  useEffect(() => {
    const fetchServers = async () => {
      const { data } = await supabase
        .from('premium_text_servers')
        .select('*')
        .eq('is_active', true)
        .order('rotation_order');
      
      if (data && data.length > 0) {
        setServers(data);
      }
    };
    fetchServers();
  }, []);

  useEffect(() => {
    if (isPaused || servers.length === 0) return;
    
    const interval = setInterval(() => {
      setCurrentIndex((prev) => (prev + 1) % servers.length);
    }, 5000);
    
    return () => clearInterval(interval);
  }, [isPaused, servers.length]);

  const displayServers = servers;

  return (
    <div 
      className="glass-card overflow-hidden flex flex-col"
      onMouseEnter={() => setIsPaused(true)}
      onMouseLeave={() => setIsPaused(false)}
    >
      <SectionHeader title="Premium Mu Online Servers" />
      <div className="flex-1 p-2 space-y-1.5">
        {displayServers.map((server, index) => {
          const href = normalizeExternalUrl(server.website);
          const CardComponent = href ? 'a' : 'div';
          const cardProps = href
            ? ({
                href,
                target: '_blank',
                rel: 'noopener noreferrer',
              } as const)
            : undefined;

          return (
            <CardComponent
              key={server.id}
              {...cardProps}
              className={`block p-2.5 rounded border transition-all ${
                index === currentIndex 
                  ? 'border-primary/50 bg-primary/10 pulse-glow' 
                  : 'border-border/30 bg-muted/20 hover:border-border/50'
              }`}
            >
              <div className="flex items-center justify-between">
                <div className="flex items-center gap-2">
                  <span className="vip-badge vip-gold">VIP</span>
                  <span className="text-xs font-semibold text-foreground">{server.name}</span>
                </div>
                <span className="text-[10px] text-muted-foreground">{server.open_date || ''}</span>
              </div>
              <div className="flex items-center gap-2 mt-1.5">
                <span className="text-[10px] px-1.5 py-0.5 bg-primary/20 text-primary rounded">{server.exp_rate}</span>
                <span className="text-[10px] text-muted-foreground">{server.version}</span>
              </div>
            </CardComponent>
          );
        })}
      </div>
    </div>
  );
};

export default PremiumTextServers;
