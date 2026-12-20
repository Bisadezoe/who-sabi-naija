import Link from "next/link";
import {redirect} from "next/navigation";
import {createClient} from "@/lib/supabase/server";
import {createQuestTradeAction,respondQuestTradeAction,cancelQuestTradeAction} from "@/app/actions/naija-quest-trading";
export default async function QuestTradingPage({searchParams}:{searchParams:Promise<{error?:string;sent?:string;updated?:string}>}){
 const p=await searchParams;const db=await createClient();const {data:{user}}=await db.auth.getUser();if(!user)redirect("/login");
 const [{data:items},{data:owned},{data:trades}]=await Promise.all([
  db.from("naija_quest_equipment").select("item_key,name,slot,rarity,description").order("name"),
  db.from("player_quest_inventory").select("item_key,quantity").eq("user_id",user.id).gt("quantity",0),
  db.from("naija_quest_trades").select("id,sender_id,recipient_id,offered_item_key,offered_quantity,requested_item_key,requested_quantity,status,created_at").or(`sender_id.eq.${user.id},recipient_id.eq.${user.id}`).order("created_at",{ascending:false}).limit(30)
 ]);
 const itemMap=new Map((items||[]).map((x:any)=>[x.item_key,x]));const ownedMap=new Map((owned||[]).map((x:any)=>[x.item_key,x.quantity]));
 const itemLabel=(key:string)=>itemMap.get(key)?.name||key;
 return <main className="universe-shell quest-page"><div className="universe-main" style={{maxWidth:1050,margin:"0 auto",width:"100%"}}>
 <header className="universe-topbar"><div><p className="universe-kicker">NAIJA QUEST · PLAYER ECONOMY</p><p className="universe-season">SECURE ITEM EXCHANGE</p></div><Link className="universe-secondary" href="/naija-quest/inventory">← INVENTORY</Link></header>
 <section className="panel quest-inventory-panel"><p className="universe-kicker">PLAYER MARKETPLACE</p><h1 style={{color:"#eafff4"}}>Trade with <span style={{color:"#70e8bb"}}>your squad.</span></h1><p className="muted">Offer items to another adventurer in exchange for items they own. Offered items are held securely until the recipient accepts, declines or you cancel.</p>
 {p.error&&<p className="progress-notice error">{p.error}</p>}{p.sent&&<p className="progress-notice success">Trade offer sent. Your offered items are held in escrow.</p>}{p.updated&&<p className="progress-notice success">Trade status updated.</p>}
 <form action={createQuestTradeAction} className="quest-trade-form"><label>RECIPIENT PLAYER ID<input name="recipientId" required placeholder="Paste the player's account UUID"/></label><p className="muted">The recipient must share their account UUID with you.</p>
 <div className="quest-trade-grid"><label>YOU OFFER<select name="offeredItem" required defaultValue="">{(owned||[]).map((x:any)=><option key={x.item_key} value={x.item_key}>{itemLabel(x.item_key)} · owned {x.quantity}</option>)}</select></label><label>QUANTITY<input name="offeredQuantity" type="number" min="1" max="999" defaultValue="1" required/></label>
 <label>YOU REQUEST<select name="requestedItem" required defaultValue="">{(items||[]).map((x:any)=><option key={x.item_key} value={x.item_key}>{x.name} · {x.rarity}</option>)}</select></label><label>QUANTITY<input name="requestedQuantity" type="number" min="1" max="999" defaultValue="1" required/></label></div>
 <button className="universe-primary" type="submit" disabled={!owned?.length}>CREATE TRADE OFFER</button>{!owned?.length&&<p className="muted">You need at least one item before you can trade.</p>}</form></section>
 <section className="panel quest-inventory-panel" style={{marginTop:18}}><p className="universe-kicker">TRADE LEDGER</p><h2 style={{color:"#eafff4"}}>Recent exchanges</h2>{!trades?.length?<p className="muted">No trades yet. Create your first offer above.</p>:<div className="quest-trade-list">{trades.map((t:any)=>{const incoming=t.recipient_id===user.id;return <article className="quest-item-card" key={t.id}><span className="quest-item-rarity">{incoming?"INCOMING OFFER":"OUTGOING OFFER"} · {t.status.toUpperCase()}</span><h3>{itemLabel(t.offered_item_key)} × {t.offered_quantity} <span className="muted">⇄</span> {itemLabel(t.requested_item_key)} × {t.requested_quantity}</h3><p className="muted">{incoming?"Another player offers you these items.":"You offered these items to another player."}</p>{t.status==="pending"&&<div className="quest-item-footer">{incoming?<form action={respondQuestTradeAction} className="quest-trade-actions"><input type="hidden" name="tradeId" value={t.id}/><button className="universe-primary" name="accept" value="yes">ACCEPT & EXCHANGE</button><button className="universe-secondary" name="accept" value="no">DECLINE</button></form>:<form action={cancelQuestTradeAction}><input type="hidden" name="tradeId" value={t.id}/><button className="universe-secondary">CANCEL OFFER</button></form>}</div>}</article>})}</div>}</section>
 </div></main>;
}
