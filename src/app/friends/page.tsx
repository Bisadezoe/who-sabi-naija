import Link from "next/link";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { friendRematchAction, respondFriendMatchInviteAction, respondFriendRequestAction, sendFriendRequestAction } from "@/app/actions/social";

type Params = Promise<{ q?: string; error?: string; sent?: string; accepted?: string; declined?: string; inviteDeclined?: string }>;

export default async function FriendsPage({ searchParams }: { searchParams: Params }) {
  const params = await searchParams;
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");
  const [{ data: friends }, { data: rivalries }, { data: incoming }, { data: outgoing }, { data: matchInvites }] = await Promise.all([
    supabase.rpc("get_my_naija_friends"), supabase.rpc("get_my_naija_rivalries"),
    supabase.from("friend_requests").select("id,sender_id,created_at").eq("recipient_id", user.id).eq("status", "pending").order("created_at", { ascending: false }),
    supabase.from("friend_requests").select("recipient_id").eq("sender_id", user.id).eq("status", "pending"),
    supabase.rpc("get_my_naija_match_invites"),
  ]);
  const senderIds = (incoming ?? []).map((r) => r.sender_id);
  const { data: senderProfiles } = senderIds.length ? await supabase.from("profiles").select("id,display_name").in("id", senderIds) : { data: [] as { id: string; display_name: string }[] };
  const senderNames = new Map((senderProfiles ?? []).map((p) => [p.id, p.display_name]));
  const { data: searchResults, error: searchError } = params.q && params.q.trim().length >= 2
    ? await supabase.rpc("search_naija_players", { p_query: params.q.trim() }) : { data: [], error: null };
  const friendIds = new Set((friends ?? []).map((f: { friend_id: string }) => f.friend_id));
  const pendingIds = new Set([...(outgoing ?? []).map((r) => r.recipient_id), ...senderIds]);
  return <main className="shell dashboard">
    <nav className="nav"><Link className="brand" href="/">NAIJA<span>PLAY</span></Link><Link className="text-button" href="/dashboard">Universe ↗</Link></nav>
    <section className="welcome"><p className="eyebrow">SOCIAL COMPETITION</p><h1>Your <span>people.</span></h1><p className="muted">Build your squad, challenge a friend and keep your rivalry records.</p></section>
    {params.error && <p className="progress-notice error">{params.error}</p>}{params.sent && <p className="progress-notice success">Friend request sent.</p>}{params.accepted && <p className="progress-notice success">Friend request accepted. You are now connected.</p>}{params.declined && <p className="progress-notice">Friend request declined.</p>}{params.inviteDeclined && <p className="progress-notice">Match invitation declined.</p>}
    <section className="panel social-search-panel"><div className="progress-section-title"><div><p className="universe-kicker">FIND PLAYERS</p><h2>Search the arena</h2></div></div>
      <form method="get" className="social-search"><input name="q" minLength={2} maxLength={24} defaultValue={params.q ?? ""} placeholder="Enter a player display name" aria-label="Player display name"/><button className="primary-button" type="submit">Search</button></form>
      {searchError && <p className="form-message error">Player search is unavailable. Apply migration 010.</p>}
      {params.q && params.q.trim().length >= 2 ? <div className="social-list">{!searchResults?.length ? <p className="muted small">No matching players found.</p> : searchResults.map((p: { player_id: string; display_name: string; total_xp: number; games_played: number; wins: number }) => <article className="social-player" key={p.player_id}><div><strong>{p.display_name}</strong><small>{p.total_xp.toLocaleString()} XP · {p.wins} wins · {p.games_played} games</small></div>{friendIds.has(p.player_id) ? <span className="social-pill">CONNECTED</span> : pendingIds.has(p.player_id) ? <span className="social-pill">REQUEST PENDING</span> : <form action={sendFriendRequestAction}><input type="hidden" name="playerId" value={p.player_id}/><button className="social-action" type="submit">+ Add friend</button></form>}</article>)}</div> : <p className="muted small">Search by display name. Email addresses are never shown.</p>}
    </section>
    <section className="panel social-invites"><div className="progress-section-title"><div><p className="universe-kicker">BATTLE INVITATIONS</p><h2>Rematch invites</h2></div><span>{matchInvites?.length ?? 0} WAITING</span></div>
      {!matchInvites?.length ? <p className="muted small">No pending rematch invitations.</p> : matchInvites.map((invite: { invite_id: string; inviter_name: string; room_code: string; created_at: string }) => <article className="social-player" key={invite.invite_id}><div><strong>{invite.inviter_name}</strong><small>Invited you to a WHO SABI NAIJA? battle · Room {invite.room_code}</small></div><div className="social-actions"><form action={respondFriendMatchInviteAction}><input type="hidden" name="inviteId" value={invite.invite_id}/><input type="hidden" name="accept" value="true"/><button className="social-action" type="submit">Join battle</button></form><form action={respondFriendMatchInviteAction}><input type="hidden" name="inviteId" value={invite.invite_id}/><input type="hidden" name="accept" value="false"/><button className="social-action secondary" type="submit">Decline</button></form></div></article>)}
    </section>
    <div className="social-columns">
      <section className="panel"><div className="progress-section-title"><div><p className="universe-kicker">INCOMING</p><h2>Friend requests</h2></div><span>{incoming?.length ?? 0} PENDING</span></div>
        {!incoming?.length ? <p className="muted small">No pending requests right now.</p> : incoming.map((r) => <article className="social-player" key={r.id}><div><strong>{senderNames.get(r.sender_id) ?? "NAIJA PLAY player"}</strong><small>Wants to connect</small></div><div className="social-actions"><form action={respondFriendRequestAction}><input type="hidden" name="requestId" value={r.id}/><input type="hidden" name="accept" value="true"/><button className="social-action" type="submit">Accept</button></form><form action={respondFriendRequestAction}><input type="hidden" name="requestId" value={r.id}/><input type="hidden" name="accept" value="false"/><button className="social-action secondary" type="submit">Decline</button></form></div></article>)}
      </section>
      <section className="panel"><div className="progress-section-title"><div><p className="universe-kicker">YOUR SQUAD</p><h2>Friends</h2></div><span>{friends?.length ?? 0} CONNECTED</span></div>
        {!friends?.length ? <p className="muted small">Your squad is waiting. Search for players above and send your first request.</p> : friends.map((f: { friend_id: string; display_name: string; total_xp: number; wins: number }) => <article className="social-player" key={f.friend_id}><div><strong>{f.display_name}</strong><small>{f.total_xp.toLocaleString()} XP · {f.wins} wins</small></div><form action={friendRematchAction}><input type="hidden" name="friendId" value={f.friend_id}/><button className="social-action" type="submit">Invite to rematch</button></form></article>)}
      </section>
    </div>
    <section className="panel social-rivalries"><div className="progress-section-title"><div><p className="universe-kicker">HEAD-TO-HEAD RECORDS</p><h2>Rivalries</h2></div><span>COMPLETED MATCHES</span></div>
      {!rivalries?.length ? <p className="muted small">Your rivalry table appears after you complete a multiplayer match against a connected friend.</p> : <div className="rivalry-table"><div className="rivalry-row rivalry-head"><span>PLAYER</span><span>MATCHES</span><span>YOUR WINS</span><span>THEIR WINS</span><span>DRAWS</span></div>{rivalries.map((r: { friend_id: string; display_name: string; matches_played: number; my_wins: number; their_wins: number; draws: number }) => <div className="rivalry-row" key={r.friend_id}><strong>{r.display_name}</strong><span>{r.matches_played}</span><span>{r.my_wins}</span><span>{r.their_wins}</span><span>{r.draws}</span></div>)}</div>}
    </section>
    <div className="quick-links"><Link className="secondary-button" href="/rooms">Open multiplayer rooms ↗</Link><Link className="secondary-button" href="/leaderboard">Global leaderboard ↗</Link></div>
  </main>;
}
