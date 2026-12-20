"use client";

import { useCallback, useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { createClient } from "@/lib/supabase/client";

type Question = { category: string; prompt: string; options: string[]; explanation: string };
type Score = { player_id: string; score: number; correct_answers: number };
type State = { status: string; question_number: number; total_questions: number; question: Question | null; selected_index: number | null; scores: Score[]; deadline: string | null };
export default function RoomMatch({ roomId, code, userId, hostId }: { roomId: string; code: string; userId: string; hostId: string }) {
  const supabase = useMemo(() => createClient(), []);
  const [game, setGame] = useState<State | null>(null);
  const [seconds, setSeconds] = useState(15);
  const [busy, setBusy] = useState(false);
  const [feedback, setFeedback] = useState<{ correct: boolean; explanation: string } | null>(null);
  const [error, setError] = useState("");
  const isHost = userId === hostId;

  const refresh = useCallback(async () => {
    const { data, error: rpcError } = await supabase.rpc("get_match_state", { p_code: code });
    if (rpcError) { setError(rpcError.message); return; }
    setGame(data as State);
  }, [code, supabase]);

  useEffect(() => {
    void refresh();
    const channel = supabase.channel(`match-${roomId}`)
      .on("postgres_changes", { event: "*", schema: "public", table: "game_rooms", filter: `id=eq.${roomId}` }, () => void refresh())
      .on("postgres_changes", { event: "*", schema: "public", table: "game_match_answers", filter: `room_id=eq.${roomId}` }, () => void refresh())
      .subscribe();
    const poll = window.setInterval(() => void refresh(), 5000);
    return () => { window.clearInterval(poll); void supabase.removeChannel(channel); };
  }, [refresh, supabase, roomId]);

  useEffect(() => {
    if (!game?.deadline || game.status !== "playing") return;
    const tick = () => setSeconds(Math.max(0, Math.ceil((new Date(game.deadline!).getTime() - Date.now()) / 1000)));
    tick();
    const timer = window.setInterval(tick, 250);
    return () => window.clearInterval(timer);
  }, [game?.deadline, game?.status]);

  useEffect(() => {
    if (!isHost || !game || game.status !== "playing" || seconds > 0 || busy) return;
    let cancelled = false;
    setBusy(true);
    supabase.rpc("advance_match_question", { p_code: code }).then(({ error: e }) => {
      if (!cancelled && e) setError(e.message);
      if (!cancelled) { setBusy(false); void refresh(); }
    });
    return () => { cancelled = true; };
  }, [busy, code, game, isHost, refresh, seconds, supabase]);

  async function answer(index: number) {
    if (busy || game?.selected_index !== null || !game?.question || seconds <= 0) return;
    setBusy(true); setError("");
    const { data, error: e } = await supabase.rpc("submit_match_answer", { p_code: code, p_selected_index: index });
    if (e) setError(e.message);
    else setFeedback({ correct: Boolean(data.correct), explanation: data.explanation });
    await refresh(); setBusy(false);
  }

  if (!game) return <section className="panel"><p className="muted">Connecting to live match…</p>{error && <p className="form-message error">{error}</p>}</section>;
  if (game.status === "finished") return <section className="panel"><p className="eyebrow">MATCH COMPLETE</p><h1>Final <span>Leaderboard</span></h1>
    <div className="room-items">{game.scores.map((s,i)=><div className="room-item" key={s.player_id}><strong>#{i+1} · {s.player_id===userId?"YOU":s.player_id.slice(0,8)}</strong><span>{s.score} XP · {s.correct_answers}/10</span></div>)}</div>
    <Link className="primary-button" href="/dashboard">Back to dashboard</Link></section>;
  if (game.status !== "playing" || !game.question) return <section className="panel"><p className="eyebrow">MATCH NOT ACTIVE</p><p className="muted">The host has not started this match yet.</p><Link className="secondary-button" href={`/rooms/${code}`}>Return to lobby</Link></section>;

  return <section className="quiz-card">
    <div className="quiz-heading"><div><p className="eyebrow">LIVE MATCH · {code}</p><p className="muted small">Question {game.question_number} of {game.total_questions}</p></div><div className={`timer ${seconds<=5?"urgent":""}`}>00:{String(seconds).padStart(2,"0")}</div></div>
    <div className="progress-track"><span style={{width:`${game.question_number/game.total_questions*100}%`}}/></div>
    <p className="category-tag">{game.question.category}</p><h2 className="question-text">{game.question.prompt}</h2>
    <div className="answer-list">{game.question.options.map((option,i)=><button key={option} className={`answer-option ${game.selected_index===i?"correct":""}`} disabled={busy||game.selected_index!==null||seconds<=0} onClick={()=>void answer(i)}><span>{String.fromCharCode(65+i)}</span>{option}{game.selected_index===i?" ✓":""}</button>)}</div>
    {feedback && <div className="answer-feedback"><strong>{feedback.correct?"Correct! +100 XP":"Answer submitted"}</strong><p>{feedback.explanation}</p></div>}
    {game.selected_index!==null && <p className="muted">Your answer is locked. Waiting for the round to finish…</p>}
    {seconds===0 && !isHost && <p className="muted">Time is up. Waiting for the host to advance.</p>}
    {error && <p className="form-message error" role="alert">{error}</p>}
    <div className="quiz-footer"><span>SERVER-TIMED ROUND</span><span>NAIJA PLAY</span></div>
  </section>;
}
