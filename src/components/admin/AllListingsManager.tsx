import { useState, useEffect } from 'react';
import { supabase } from '@/integrations/supabase/client';
import { useToast } from '@/hooks/use-toast';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Switch } from '@/components/ui/switch';
import {
  AlertDialog,
  AlertDialogAction,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
} from '@/components/ui/alert-dialog';
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '@/components/ui/table';
import {
  Search,
  Trash2,
  ExternalLink,
  Loader2,
  ShoppingBag,
  Wrench,
  Server,
  Type,
  Image,
  Calendar,
  Percent,
  Sparkles,
  Users,
  FolderOpen,
} from 'lucide-react';
import { format } from 'date-fns';
import type { Tables } from '@/integrations/supabase/types';

type Listing = Tables<'listings'>;
type ServerType = Tables<'servers'>;
type Advertisement = Tables<'advertisements'>;
type PremiumTextServer = Tables<'premium_text_servers'>;
type PremiumBanner = Tables<'premium_banners'>;
type RotatingPromo = Tables<'rotating_promos'>;
type Partner = Tables<'partners'>;
type ArcanaProject = Tables<'arcana_projects'>;

type SourceType = 'listing' | 'server' | 'advertisement' | 'premium_text' | 'banner' | 'promo' | 'partner' | 'project';

interface UnifiedItem {
  id: string;
  name: string;
  type: SourceType;
  typeLabel: string;
  typeIcon: React.ReactNode;
  isActive: boolean;
  isPublished?: boolean;
  userId?: string;
  website?: string | null;
  slotId?: number | null;
  createdAt: string;
  expiresAt?: string | null;
  table: string;
}

const TYPE_CONFIG: Record<SourceType, { label: string; icon: React.ReactNode; color: string }> = {
  listing: { label: 'Marketplace Listing', icon: <ShoppingBag className="w-3.5 h-3.5" />, color: 'bg-blue-500/20 text-blue-400' },
  server: { label: 'Server', icon: <Server className="w-3.5 h-3.5" />, color: 'bg-green-500/20 text-green-400' },
  advertisement: { label: 'Advertisement', icon: <Wrench className="w-3.5 h-3.5" />, color: 'bg-purple-500/20 text-purple-400' },
  premium_text: { label: 'Premium Text', icon: <Type className="w-3.5 h-3.5" />, color: 'bg-yellow-500/20 text-yellow-400' },
  banner: { label: 'Banner', icon: <Image className="w-3.5 h-3.5" />, color: 'bg-pink-500/20 text-pink-400' },
  promo: { label: 'Promo', icon: <Sparkles className="w-3.5 h-3.5" />, color: 'bg-orange-500/20 text-orange-400' },
  partner: { label: 'Partner', icon: <Users className="w-3.5 h-3.5" />, color: 'bg-cyan-500/20 text-cyan-400' },
  project: { label: 'Arcana Project', icon: <FolderOpen className="w-3.5 h-3.5" />, color: 'bg-indigo-500/20 text-indigo-400' },
};

const AllListingsManager = () => {
  const { toast } = useToast();
  const [items, setItems] = useState<UnifiedItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [typeFilter, setTypeFilter] = useState<SourceType | 'all'>('all');
  const [itemToDelete, setItemToDelete] = useState<UnifiedItem | null>(null);
  const [deleteDialogOpen, setDeleteDialogOpen] = useState(false);

  const fetchAll = async () => {
    setLoading(true);
    try {
      const [
        listingsRes,
        serversRes,
        adsRes,
        textServersRes,
        bannersRes,
        promosRes,
        partnersRes,
        projectsRes,
      ] = await Promise.all([
        supabase.from('listings').select('*').order('created_at', { ascending: false }),
        supabase.from('servers').select('*').order('created_at', { ascending: false }),
        supabase.from('advertisements').select('*').order('created_at', { ascending: false }),
        supabase.from('premium_text_servers').select('*').order('created_at', { ascending: false }),
        supabase.from('premium_banners').select('*').order('created_at', { ascending: false }),
        supabase.from('rotating_promos').select('*').order('created_at', { ascending: false }),
        supabase.from('partners').select('*').order('created_at', { ascending: false }),
        supabase.from('arcana_projects').select('*').order('created_at', { ascending: false }),
      ]);

      const unified: UnifiedItem[] = [];

      (listingsRes.data || []).forEach((l: Listing) => {
        unified.push({
          id: l.id,
          name: l.title,
          type: 'listing',
          typeLabel: TYPE_CONFIG.listing.label,
          typeIcon: TYPE_CONFIG.listing.icon,
          isActive: l.is_active ?? false,
          isPublished: l.is_published ?? false,
          userId: l.user_id,
          website: l.website,
          createdAt: l.created_at,
          expiresAt: l.expires_at,
          table: 'listings',
        });
      });

      (serversRes.data || []).forEach((s: ServerType) => {
        unified.push({
          id: s.id,
          name: s.name,
          type: 'server',
          typeLabel: TYPE_CONFIG.server.label,
          typeIcon: TYPE_CONFIG.server.icon,
          isActive: s.is_active ?? false,
          userId: s.user_id,
          website: s.website,
          slotId: s.slot_id,
          createdAt: s.created_at,
          expiresAt: s.expires_at,
          table: 'servers',
        });
      });

      (adsRes.data || []).forEach((a: Advertisement) => {
        unified.push({
          id: a.id,
          name: a.title || 'Untitled',
          type: 'advertisement',
          typeLabel: TYPE_CONFIG.advertisement.label,
          typeIcon: TYPE_CONFIG.advertisement.icon,
          isActive: a.is_active ?? false,
          userId: a.user_id,
          website: a.website,
          slotId: a.slot_id,
          createdAt: a.created_at,
          expiresAt: a.expires_at,
          table: 'advertisements',
        });
      });

      (textServersRes.data || []).forEach((t: PremiumTextServer) => {
        unified.push({
          id: t.id,
          name: t.name,
          type: 'premium_text',
          typeLabel: TYPE_CONFIG.premium_text.label,
          typeIcon: TYPE_CONFIG.premium_text.icon,
          isActive: t.is_active ?? false,
          userId: t.user_id,
          website: t.website,
          slotId: t.slot_id,
          createdAt: t.created_at,
          expiresAt: t.expires_at,
          table: 'premium_text_servers',
        });
      });

      (bannersRes.data || []).forEach((b: PremiumBanner) => {
        unified.push({
          id: b.id,
          name: b.title,
          type: 'banner',
          typeLabel: TYPE_CONFIG.banner.label,
          typeIcon: TYPE_CONFIG.banner.icon,
          isActive: b.is_active ?? false,
          userId: b.user_id,
          website: b.website,
          slotId: b.slot_id,
          createdAt: b.created_at,
          table: 'premium_banners',
        });
      });

      (promosRes.data || []).forEach((p: RotatingPromo) => {
        unified.push({
          id: p.id,
          name: p.text,
          type: 'promo',
          typeLabel: TYPE_CONFIG.promo.label,
          typeIcon: TYPE_CONFIG.promo.icon,
          isActive: p.is_active ?? false,
          userId: p.user_id,
          website: p.link,
          slotId: p.slot_id,
          createdAt: p.created_at,
          expiresAt: p.expires_at,
          table: 'rotating_promos',
        });
      });

      (partnersRes.data || []).forEach((p: Partner) => {
        unified.push({
          id: p.id,
          name: p.name,
          type: 'partner',
          typeLabel: TYPE_CONFIG.partner.label,
          typeIcon: TYPE_CONFIG.partner.icon,
          isActive: p.is_active ?? false,
          website: p.website,
          createdAt: p.created_at,
          table: 'partners',
        });
      });

      (projectsRes.data || []).forEach((p: ArcanaProject) => {
        unified.push({
          id: p.id,
          name: p.name,
          type: 'project',
          typeLabel: TYPE_CONFIG.project.label,
          typeIcon: TYPE_CONFIG.project.icon,
          isActive: p.is_active ?? false,
          website: p.website,
          createdAt: p.created_at,
          table: 'arcana_projects',
        });
      });

      setItems(unified);
    } catch (err) {
      console.error(err);
      toast({ title: 'Error', description: 'Failed to load listings', variant: 'destructive' });
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => { fetchAll(); }, []);

  const handleToggle = async (item: UnifiedItem) => {
    const toggleField = item.type === 'listing' ? 'is_active' : 'is_active';
    const currentVal = item.type === 'listing' ? item.isActive : item.isActive;
    const { error } = await supabase
      .from(item.table)
      .update({ [toggleField]: !currentVal })
      .eq('id', item.id);

    if (error) {
      toast({ title: 'Error', description: error.message, variant: 'destructive' });
    } else {
      setItems(prev => prev.map(i => i.id === item.id ? { ...i, isActive: !i.isActive } : i));
      toast({ title: 'Updated', description: `${item.name} ${!currentVal ? 'activated' : 'deactivated'}` });
    }
  };

  const handleDelete = async () => {
    if (!itemToDelete) return;
    const { error } = await supabase.from(itemToDelete.table).delete().eq('id', itemToDelete.id);
    if (error) {
      toast({ title: 'Error', description: error.message, variant: 'destructive' });
    } else {
      setItems(prev => prev.filter(i => i.id !== itemToDelete.id));
      toast({ title: 'Deleted', description: `${itemToDelete.name} removed` });
    }
    setDeleteDialogOpen(false);
    setItemToDelete(null);
  };

  const filtered = items.filter(item => {
    const matchesSearch = item.name.toLowerCase().includes(search.toLowerCase());
    const matchesType = typeFilter === 'all' || item.type === typeFilter;
    return matchesSearch && matchesType;
  });

  const typeOptions: Array<{ value: SourceType | 'all'; label: string }> = [
    { value: 'all', label: 'All Types' },
    { value: 'listing', label: 'Marketplace Listing' },
    { value: 'server', label: 'Server' },
    { value: 'advertisement', label: 'Advertisement' },
    { value: 'premium_text', label: 'Premium Text' },
    { value: 'banner', label: 'Banner' },
    { value: 'promo', label: 'Promo' },
    { value: 'partner', label: 'Partner' },
    { value: 'project', label: 'Arcana Project' },
  ];

  if (loading) {
    return (
      <div className="flex justify-center py-12">
        <Loader2 className="w-8 h-8 animate-spin text-primary" />
      </div>
    );
  }

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap gap-3 items-center">
        <div className="relative flex-1 min-w-[200px]">
          <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-muted-foreground pointer-events-none" size={16} />
          <Input
            placeholder="Search by name..."
            value={search}
            onChange={e => setSearch(e.target.value)}
            className="pl-9 bg-muted/50"
          />
        </div>
        <select
          value={typeFilter}
          onChange={e => setTypeFilter(e.target.value as SourceType | 'all')}
          className="h-10 px-3 bg-muted/50 border border-border rounded-md text-sm"
        >
          {typeOptions.map(o => (
            <option key={o.value} value={o.value}>{o.label}</option>
          ))}
        </select>
        <div className="text-sm text-muted-foreground">
          {filtered.length} of {items.length} items
        </div>
      </div>

      <div className="glass-card overflow-hidden">
        <div className="overflow-x-auto">
          <Table>
            <TableHeader>
              <TableRow className="border-border/30 hover:bg-transparent">
                <TableHead className="text-xs">Name</TableHead>
                <TableHead className="text-xs">Type</TableHead>
                <TableHead className="text-xs">Status</TableHead>
                <TableHead className="text-xs">Slot</TableHead>
                <TableHead className="text-xs">Created</TableHead>
                <TableHead className="text-xs">Website</TableHead>
                <TableHead className="text-xs text-right">Actions</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {filtered.length === 0 ? (
                <TableRow>
                  <TableCell colSpan={7} className="text-center py-8 text-muted-foreground">
                    No listings found
                  </TableCell>
                </TableRow>
              ) : (
                filtered.map(item => {
                  const cfg = TYPE_CONFIG[item.type];
                  return (
                    <TableRow key={`${item.table}-${item.id}`} className="border-border/20">
                      <TableCell className="font-medium text-sm max-w-[200px] truncate">
                        {item.name}
                      </TableCell>
                      <TableCell>
                        <Badge className={`${cfg.color} gap-1 text-xs`}>
                          {cfg.icon}
                          {cfg.label}
                        </Badge>
                      </TableCell>
                      <TableCell>
                        <div className="flex flex-col gap-1">
                          <div className="flex items-center gap-2">
                            <Switch
                              checked={item.isActive}
                              onCheckedChange={() => handleToggle(item)}
                              size="sm"
                            />
                            <span className="text-xs text-muted-foreground">
                              {item.isActive ? 'Active' : 'Inactive'}
                            </span>
                          </div>
                          {item.isPublished !== undefined && (
                            <span className="text-xs text-muted-foreground">
                              {item.isPublished ? 'Published' : 'Draft'}
                            </span>
                          )}
                        </div>
                      </TableCell>
                      <TableCell className="text-xs text-muted-foreground">
                        {item.slotId != null ? `Slot ${item.slotId}` : '—'}
                      </TableCell>
                      <TableCell className="text-xs text-muted-foreground whitespace-nowrap">
                        {format(new Date(item.createdAt), 'MMM d, yyyy')}
                      </TableCell>
                      <TableCell className="text-xs">
                        {item.website ? (
                          <a
                            href={item.website}
                            target="_blank"
                            rel="noopener noreferrer"
                            className="text-primary hover:underline flex items-center gap-1"
                          >
                            {item.website.replace(/^https?:\/\//, '').slice(0, 20)}
                            <ExternalLink className="w-3 h-3" />
                          </a>
                        ) : (
                          <span className="text-muted-foreground">—</span>
                        )}
                      </TableCell>
                      <TableCell className="text-right">
                        <Button
                          variant="ghost"
                          size="sm"
                          onClick={() => { setItemToDelete(item); setDeleteDialogOpen(true); }}
                          className="text-destructive hover:text-destructive gap-1"
                        >
                          <Trash2 className="w-4 h-4" />
                        </Button>
                      </TableCell>
                    </TableRow>
                  );
                })
              )}
            </TableBody>
          </Table>
        </div>
      </div>

      <AlertDialog open={deleteDialogOpen} onOpenChange={setDeleteDialogOpen}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Delete "{itemToDelete?.name}"?</AlertDialogTitle>
            <AlertDialogDescription>
              This will permanently delete this item from the <strong>{itemToDelete?.table}</strong> table.
              This action cannot be undone.
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancel</AlertDialogCancel>
            <AlertDialogAction onClick={handleDelete} className="bg-destructive text-destructive-foreground">
              Delete
            </AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </div>
  );
};

export default AllListingsManager;