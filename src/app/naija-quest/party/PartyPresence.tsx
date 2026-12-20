"use client";

import { useEffect, useState } from "react";
import { createClient } from "@/lib/supabase/client";

type Member = { user_id: string; name: string; role: string };
type PresenceState = Record<string, Array<{ user_id: string; name: string; role: string; online_at: string }>>;

export default function PartyPresence({ partyId, userId, members }: { partyId: string; userId: string; members: Member[] }) {
  const [presence, setPresence] = useState<PresenceState>({});
  const [connected, setConnected] = useState(false);
  useEffect(() => {
    const db = createClient();
    const channel = db.channel(`naija-party-presence-${partyId}`, { config: { presence: { key: userId } } });
    channel.on("presence", { event: "sync" }, () => setPresence(channel.presenceState() as PresenceState));
    channel.subscribe(async (status) => {
      setConnected(status === "SUBSCRIBED");
      if (status === "SUBSCRIBED") {
        const me = members.find((m) => m.user_id === userId);
        await channel.track({ user_id: userId, name: me?.name || "Naija Player", role: me?.role || "member", online_at: new Date().toISOString() });
      }
    });
    return () => { void db.removeChannel(channel); };
  }, [partyId, userId, members]);

  const onlineIds = new Set(Object.values(presence).flat().map((p) => p.user_id));
  return <section className="panel" style={{ padding: 18, marginTop: 16 }} aria-label="Party online presence">
    <div className="section-heading"><div><p className="universe-kicker">SQUAD PRESENCE</p><h2>Who's online</h2></div><span className="section-note">{connected ? "● LIVE" : "○ CONNECTING"}</span></div>
    <p className="muted">Live presence updates while party members have this page open.</p>
    <div className="quest-encounter-grid">{members.map((member) => <article className="quest-encounter" key={member.user_id}>
      <span style={{ color: onlineIds.has(member.user_id) ? "#79e5b6" : undefined }}>{onlineIds.has(member.user_id) ? "● ONLINE" : "○ OFFLINE"}</span>
      <h3>{member.name}</h3><p>{member.role === "leader" ? "Party leader" : "Adventurer"}</p>
    </article>)}</div>
  </section>;
}
