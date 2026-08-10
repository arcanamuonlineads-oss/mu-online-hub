import { useEffect, useState, useRef } from 'react';
import { useAuth } from '@/contexts/AuthContext';
import { supabase } from '@/integrations/supabase/client';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Card } from '@/components/ui/card';
import { MessageCircle, X, Send, Minus, User } from 'lucide-react';
import { format } from 'date-fns';
import { useNavigate, useLocation } from 'react-router-dom';
import { toast } from 'sonner';

const DRAFT_KEY = 'support_chat_draft';

interface SupportMsg {
  id: string;
  content: string;
  is_admin: boolean;
  sender_id: string;
  created_at: string;
}

interface UserProfile {
  display_name: string | null;
  avatar_url: string | null;
}

const SupportChatWidget = () => {
  const { user } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();
  const [open, setOpen] = useState(false);
  const [minimized, setMinimized] = useState(false);
  const [conversationId, setConversationId] = useState<string | null>(null);
  const [messages, setMessages] = useState<SupportMsg[]>([]);
  const [text, setText] = useState('');
  const [unread, setUnread] = useState(0);
  const [userProfile, setUserProfile] = useState<UserProfile | null>(null);
  const scrollRef = useRef<HTMLDivElement>(null);
  const openRef = useRef(false);
  const minimizedRef = useRef(false);

  // Hide on admin/auth
  const hide = location.pathname.startsWith('/admin') || location.pathname.startsWith('/auth');

  // Keep refs in sync with state
  useEffect(() => { openRef.current = open; }, [open]);
  useEffect(() => { minimizedRef.current = minimized; }, [minimized]);

  // Restore draft after login and auto-send it
  useEffect(() => {
    if (!user) return;
    const draft = localStorage.getItem(DRAFT_KEY);
    if (draft) {
      setText(draft);
      setOpen(true);
      toast.success('Welcome back! Your draft message was restored.');
    }
  }, [user]);

  // Load / create conversation for logged-in user
  useEffect(() => {
    if (!user) { setConversationId(null); setMessages([]); setUserProfile(null); return; }
    (async () => {
      // Fetch user profile
      const { data: profile } = await supabase
        .from('profiles')
        .select('display_name, avatar_url')
        .eq('user_id', user.id)
        .maybeSingle();
      setUserProfile(profile);

      let { data: convo } = await supabase.from('support_conversations').select('*').eq('user_id', user.id).maybeSingle();
      if (!convo) {
        const { data: created } = await supabase.from('support_conversations').insert({ user_id: user.id }).select().maybeSingle();
        convo = created;
      }
      if (convo) {
        setConversationId(convo.id);
        setUnread(convo.user_unread_count || 0);
        const { data: msgs } = await supabase.from('support_messages').select('*').eq('conversation_id', convo.id).order('created_at');
        setMessages((msgs as unknown as SupportMsg[]) || []);
      }
    })();
  }, [user]);

  // Realtime — only depends on conversationId, not on open/minimized
  useEffect(() => {
    if (!conversationId) return;
    const channel = supabase
      .channel(`support-${conversationId}`)
      .on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'support_messages', filter: `conversation_id=eq.${conversationId}` }, (payload) => {
        const m = payload.new as SupportMsg;
        setMessages(prev => prev.some(x => x.id === m.id) ? prev : [...prev, m]);
        if (m.is_admin && (!openRef.current || minimizedRef.current)) setUnread(u => u + 1);
      })
      .subscribe();
    return () => { supabase.removeChannel(channel); };
  }, [conversationId]);

  useEffect(() => {
    scrollRef.current?.scrollTo({ top: scrollRef.current.scrollHeight, behavior: 'smooth' });
  }, [messages, open]);

  useEffect(() => {
    if (open && !minimized && user && conversationId && unread > 0) {
      supabase.from('support_conversations').update({ user_unread_count: 0 }).eq('id', conversationId).then(() => setUnread(0));
    }
  }, [open, minimized, unread, conversationId, user]);

  const saveDraftAndSignup = () => {
    const content = text.trim();
    if (content) {
      localStorage.setItem(DRAFT_KEY, content);
      toast.info("We've saved your message. Create an account to send it.");
    }
    navigate('/auth');
  };

  const send = async () => {
    const content = text.trim();
    if (!content) return;
    if (!user) { saveDraftAndSignup(); return; }
    if (!conversationId) return;
    const { error } = await supabase.from('support_messages').insert({
      conversation_id: conversationId, sender_id: user.id, is_admin: false, content,
    });
    if (error) { toast.error(error.message); return; }
    const { data: convo } = await supabase.from('support_conversations').select('admin_unread_count').eq('id', conversationId).maybeSingle();
    const newCount = ((convo?.admin_unread_count ?? 0) + 1) || 1;
    await supabase.from('support_conversations').update({
      last_message: content, last_message_at: new Date().toISOString(),
      admin_unread_count: newCount,
    }).eq('id', conversationId);
    setText('');
    localStorage.removeItem(DRAFT_KEY);
  };

  if (hide) return null;

  return (
    <div className="fixed bottom-4 right-4 z-50">
      {!open ? (
        <Button onClick={() => setOpen(true)} size="lg" className="rounded-full h-14 w-14 shadow-lg relative">
          <MessageCircle className="w-6 h-6" />
          {unread > 0 && <span className="absolute -top-1 -right-1 bg-destructive text-destructive-foreground rounded-full w-5 h-5 text-xs flex items-center justify-center">{unread}</span>}
        </Button>
      ) : (
        <Card className={`w-[350px] max-w-[calc(100vw-2rem)] flex flex-col shadow-2xl ${minimized ? 'h-14' : 'h-[500px] max-h-[calc(100vh-2rem)]'}`}>
          <div className="flex items-center justify-between p-3 border-b bg-primary/10 rounded-t-lg">
            <div className="flex items-center gap-2">
              <div className="w-2 h-2 rounded-full bg-green-500" />
              <span className="font-semibold text-sm">Support</span>
            </div>
            <div className="flex gap-1">
              <Button size="icon" variant="ghost" className="h-7 w-7" onClick={() => setMinimized(m => !m)}><Minus size={14} /></Button>
              <Button size="icon" variant="ghost" className="h-7 w-7" onClick={() => setOpen(false)}><X size={14} /></Button>
            </div>
          </div>
          {!minimized && (
            <>
              <div ref={scrollRef} className="flex-1 overflow-y-auto p-3 space-y-2 text-sm">
                {!user && (
                  <div className="rounded-lg border border-primary/30 bg-primary/5 p-3">
                    <p className="font-semibold text-foreground mb-1">👋 Welcome!</p>
                    <p className="text-muted-foreground">
                      Want to play? Want to build? Want to advertise or promote your server?
                      Type your question below — you'll need a free account to send it.
                    </p>
                  </div>
                )}
                {user && messages.length === 0 && (
                  <div className="bg-muted rounded-lg p-3 text-muted-foreground">
                    <p className="font-semibold text-foreground mb-1">Need help?</p>
                    <p>Send us your questions — we're here to help!</p>
                  </div>
                )}
                {messages.map(m => {
                  const senderName = m.is_admin ? 'Support' : (userProfile?.display_name || user?.email?.split('@')[0] || 'You');
                  return (
                  <div key={m.id} className={`flex gap-2 ${m.is_admin ? 'justify-start' : 'justify-end'}`}>
                    {m.is_admin && (
                      <div className="w-7 h-7 rounded-full bg-primary/20 flex items-center justify-center shrink-0 mt-1">
                        <span className="text-[10px] font-bold text-primary">S</span>
                      </div>
                    )}
                    <div className={`max-w-[75%] ${m.is_admin ? '' : 'order-first'}`}>
                      <p className={`text-[10px] mb-0.5 ${m.is_admin ? 'text-muted-foreground' : 'text-right text-primary/80'}`}>
                        {senderName}
                      </p>
                      <div className={`px-3 py-2 rounded-2xl ${m.is_admin ? 'bg-muted' : 'bg-primary text-primary-foreground'}`}>
                        <div className="flex items-center gap-2">
                          {!m.is_admin && userProfile?.avatar_url && (
                            <img src={userProfile.avatar_url} alt="" className="w-5 h-5 rounded-full object-cover shrink-0" />
                          )}
                          {!m.is_admin && !userProfile?.avatar_url && (
                            <div className="w-5 h-5 rounded-full bg-primary-foreground/20 flex items-center justify-center shrink-0">
                              <User size={10} className="text-primary-foreground" />
                            </div>
                          )}
                          <p className="whitespace-pre-wrap break-words text-sm">{m.content}</p>
                        </div>
                        <p className={`text-[10px] mt-1 ${m.is_admin ? 'text-muted-foreground' : 'text-primary-foreground/70'}`}>{format(new Date(m.created_at), 'HH:mm')}</p>
                      </div>
                    </div>
                    {!m.is_admin && (
                      <div className="w-7 h-7 rounded-full bg-primary flex items-center justify-center shrink-0 mt-1">
                        {userProfile?.avatar_url ? (
                          <img src={userProfile.avatar_url} alt="" className="w-7 h-7 rounded-full object-cover" />
                        ) : (
                          <User size={14} className="text-primary-foreground" />
                        )}
                      </div>
                    )}
                  </div>
                  );
                })}
              </div>
              <form onSubmit={(e) => { e.preventDefault(); send(); }} className="p-2 border-t space-y-2">
                <div className="flex gap-2">
                  <Input
                    value={text}
                    onChange={e => setText(e.target.value)}
                    placeholder={user ? 'Type a message…' : 'Draft your message…'}
                    className="text-sm"
                  />
                  {user ? (
                    <Button type="submit" size="icon" disabled={!text.trim()} title="Send">
                      <Send size={16} />
                    </Button>
                  ) : (
                    <Button type="button" size="sm" onClick={saveDraftAndSignup} disabled={!text.trim()} title="Create a free account to send">
                      Sign up to send
                    </Button>
                  )}
                </div>
                {!user && (
                  <p className="text-[11px] text-muted-foreground text-center">
                    Already have an account?{' '}
                    <button type="button" className="underline text-primary" onClick={saveDraftAndSignup}>
                      Sign in
                    </button>
                    {' '}— your draft is saved automatically.
                  </p>
                )}
              </form>
            </>
          )}
        </Card>
      )}
    </div>
  );
};

export default SupportChatWidget;
