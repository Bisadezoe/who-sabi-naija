"use client";

import { FormEvent, useCallback, useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { createClient } from "@/lib/supabase/client";

type ChatMessage = { id: number; user_id: string; message: string; created_at: string };
type Props = { partyId: string; battleId: string | null; userId: string; names: Record<string, string> };

export default function LiveRaidPanel({ partyId, battleId, userId, names }: Props) {
  const router = useRouter();
  const [messages, setMessages] = useState<ChatMessage[]>([]);
  const [draft, setDraft] = useState("");
  const [sending, setSending] = useState(false);
  const [notice, setNotice] = useState("");
  const [connected, setConnected] = useState(false);
  const loadMessages = useCallback(async () => {
    const db = createClient();
    const { data } = await db.from("naija_quest_party_chat").select("id,user_id,message,created_at").eq("party_id", partyId).order("created_at", { ascending: false }).limit(30);
    if (data) setMessages(data.reverse() as ChatMessage[]);
  }, [partyId]);

  useEffect(() => {
    const db = createClient();
    let refreshTimer: ReturnType<typeof setTimeout> | undefined;
    const scheduleRefresh = () => {
      if (refreshTimer) clearTimeout(refreshTimer);
      refreshTimer = setTimeout(() => router.refresh(), 250);
    };
    void loadMessages();
    const channel = db.channel(`naija-quest-party-${partyId}`)
      .on("postgres_changes", { event: "*", schema: "public", table: "naija_quest_party_chat", filter: `party_id=eq.${partyId}` }, () => { void loadMessages(); })
      .on("postgres_changes", { event: "*", schema: "public", table: "naija_quest_coop_battles", filter: `party_id=eq.${partyId}` }, scheduleRefresh)
      .on("postgres_changes", { event: "*", schema: "public", table: "naija_quest_coop_members" }, scheduleRefresh)
      .on("postgres_changes", { event: "*", schema: "public", table: "naija_quest_coop_turns" }, scheduleRefresh)
      .subscribe((status) => setConnected(status === "SUBSCRIBED"));
    return () => { if (refreshTimer) clearTimeout(refreshTimer); void db.removeChannel(channel); };
  }, [partyId, loadMessages, router]);

  async function sendMessage(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!draft.trim() || sending) return;
    setSending(true); setNotice("");
    const db = createClient();
    const { error } = await db.rpc("send_naija_quest_party_message", { p_message: draft.trim() });
    if (error) setNotice(error.message);
    else { setDraft(""); setNotice("Message sent."); await loadMessages(); }
    setSending(false);
  }

  return <section className="panel" style={{ padding: 20, marginTop: 20 }} aria-label="Live party communications">
    <div className="section-heading"><div><p className="universe-kicker">LIVE PARTY COMMS</p><h2>Squad channel</h2></div><span className="section-note" aria-live="polite">{connected ? "● LIVE" : "○ CONNECTING"}</span></div>
    <p className="muted">Battle, member and chat updates synchronize through Supabase Realtime. Keep this panel open during your raid.</p>
    <div style={{ display: "grid", gap: 9, maxHeight: 250, overflowY: "auto", padding: 10, background: "rgba(0,0,0,.18)", borderRadius: 12 }} aria-live="polite">
      {messages.length === 0 ? <p className="muted">No messages yet. Send your squad the first strategy.</p> : messages.map((message) => <article key={message.id} style={{ padding: 9, borderRadius: 9, background: message.user_id === userId ? "rgba(112,232,187,.10)" : "rgba(255,255,255,.04)" }}><strong>{message.user_id === userId ? "You" : names[message.user_id] || "Adventurer"}</strong><p style={{ margin: "4px 0" }}>{message.message}</p><small className="muted">{new Date(message.created_at).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" })}</small></article>)}
    </div>
    <form onSubmit={sendMessage} style={{ display: "flex", gap: 8, marginTop: 12 }}><input aria-label="Party chat message" maxLength={500} value={draft} onChange={(event) => setDraft(event.target.value)} placeholder="Message your party…" style={{ flex: 1, minWidth: 0 }} /><button className="universe-primary" type="submit" disabled={sending || !draft.trim()}>{sending ? "SENDING…" : "SEND"}</button></form>
    {notice && <p className="muted" role="status">{notice}</p>}
    {battleId && <p className="muted">Active raid updates are enabled for this party.</p>}
  </section>;
}
