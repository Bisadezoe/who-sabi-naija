"use client";

import Link from "next/link";
import { useCallback, useEffect, useState } from "react";

import { drawRound } from "@/lib/draw";
import { BANK_SIZE, type Question } from "@/lib/questions";

const CATEGORIES = [
  ["ALL", "All Nigerian trivia"],
  ["MUSIC", "Music"],
  ["FOOD", "Food & drinks"],
  ["CULTURE", "Culture & traditions"],
  ["LANGUAGE", "Pidgin & languages"],
  ["ENTERTAINMENT", "Nollywood & entertainment"],
  ["SPORTS", "Sports"],
  ["FOOTBALL", "Football"],
  ["HISTORY", "History & heritage"],
  ["GEOGRAPHY", "Geography & tourism"],
  ["BUSINESS", "Business & economy"],
  ["NAIJA LIFE", "Everyday Naija life"]
];

type QuestionResponse = {
  source: "database";
  total: number;
  questions: Question[];
};

export default function NaijaQuiz() {
  const [index, setIndex] = useState(0);
  const [seconds, setSeconds] = useState(15);
  const [score, setScore] = useState(0);
  const [selected, setSelected] = useState<number | null>(null);
  const [finished, setFinished] = useState(false);
  const [started, setStarted] = useState(false);
  const [timedOut, setTimedOut] = useState(false);
  const [questions, setQuestions] = useState<Question[]>([]);
  const [seenCount, setSeenCount] = useState(0);
  const [totalQuestions, setTotalQuestions] = useState(BANK_SIZE);
  const [category, setCategory] = useState("ALL");
  const [loading, setLoading] = useState(false);
  const [bankSource, setBankSource] = useState<"database" | "local">("local");
  const [loadError, setLoadError] = useState("");
  const [syncStatus, setSyncStatus] = useState<"idle" | "syncing" | "synced" | "guest" | "error">("idle");
  const [xpEarned, setXpEarned] = useState<number | null>(null);
  const question = questions[index];

  const advance = useCallback(() => {
    if (index === questions.length - 1) setFinished(true);
    else {
      setIndex(v => v + 1);
      setSeconds(15);
      setSelected(null);
      setTimedOut(false);
    }
  }, [index, questions.length]);

  useEffect(() => {
    if (!started || finished || selected !== null || seconds <= 0) return;
    const timer = window.setTimeout(() => setSeconds(s => s - 1), 1000);
    return () => window.clearTimeout(timer);
  }, [started, finished, selected, seconds]);

  useEffect(() => {
    if (started && seconds === 0 && selected === null && !finished) setTimedOut(true);
  }, [started, seconds, selected, finished]);

  useEffect(() => {
    if (!finished || questions.length === 0 || syncStatus !== "idle") return;
    let active = true;
    setSyncStatus("syncing");
    fetch("/api/solo-result", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ correct: score, total: questions.length }),
    })
      .then(res => res.json())
      .then((payload: { synced?: boolean; reason?: string; result?: { xp_earned?: number } }) => {
        if (!active) return;
        if (payload.synced) {
          setXpEarned(payload.result?.xp_earned ?? null);
          setSyncStatus("synced");
        } else if (payload.reason === "unauthenticated") {
          setSyncStatus("guest");
        } else {
          setSyncStatus("error");
        }
      })
      .catch(() => {
        if (active) setSyncStatus("error");
      });
    return () => {
      active = false;
    };
  }, [finished, questions.length, score, syncStatus]);

  function choose(option: number) {
    if (selected !== null || timedOut || !question) return;
    setSelected(option);
    if (option === question.correct) setScore(s => s + 1);
  }

  async function startRound() {
    setLoading(true);
    setLoadError("");
    try {
      const query = category === "ALL" ? "" : `?category=${encodeURIComponent(category)}`;
      const response = await fetch(`/api/questions${query}`, { cache: "no-store" });
      if (!response.ok) throw new Error("Database unavailable");
      const payload = await response.json() as QuestionResponse;
      if (!payload.questions?.length) throw new Error("No published questions in this category yet.");
      setQuestions(payload.questions);
      setTotalQuestions(payload.total);
      setSeenCount(payload.total);
      setBankSource("database");
    } catch {
      const result = drawRound(10, category === "ALL" ? null : category);
      if (!result.questions.length) {
        setLoadError("There are no local questions in this category yet. Apply the database migration to access the expanded bank.");
        setLoading(false);
        return;
      }
      setQuestions(result.questions);
      setTotalQuestions(result.total);
      setSeenCount(result.seen);
      setBankSource("local");
    }
    setIndex(0);
    setSeconds(15);
    setScore(0);
    setSelected(null);
    setFinished(false);
    setStarted(true);
    setTimedOut(false);
    setSyncStatus("idle");
    setXpEarned(null);
    setLoading(false);
  }

  const restart = startRound;

  if (!started) return (
    <section className="quiz-card quiz-intro">
      <div className="quiz-symbol">₦</div>
      <p className="eyebrow">NAIJA PLAY ORIGINAL · GAME 001</p>
      <h1>WHO SABI <span>NAIJA?</span></h1>
      <p className="muted">Test your knowledge of Nigerian music, food, language, culture, football, entertainment and history.</p>
      <label className="quiz-category-label" htmlFor="naija-category">CHOOSE YOUR TRIVIA CATEGORY</label>
      <select id="naija-category" className="quiz-category-select" value={category} onChange={e => setCategory(e.target.value)}>
        {CATEGORIES.map(([value, label]) => <option key={value} value={value}>{label}</option>)}
      </select>
      <div className="quiz-facts"><span>394+ SEED QUESTIONS</span><span>15 SECONDS EACH</span><span>SOLO CHALLENGE</span></div>
      <button className="primary-button" onClick={startRound} disabled={loading}>
        {loading ? "Loading questions…" : "Start playing"} <span>↗</span>
      </button>
      {loadError && <p className="fine-print" role="alert">{loadError}</p>}
      <p className="fine-print">Database-first question delivery · Local practice fallback when Supabase is not configured.</p>
    </section>
  );

  if (finished) return (
    <section className="quiz-card quiz-result">
      <p className="eyebrow">CHALLENGE COMPLETE</p>
      <div className="result-score">{score}<small>/{questions.length}</small></div>
      <h1>{score >= 8 ? "Correct! You sabi Naija." : score >= 5 ? "You get the vibe!" : "Keep learning, champion."}</h1>
      <p className="muted">You answered {score} out of {questions.length} questions correctly.</p>
      <p className="muted small">Question bank: {totalQuestions.toLocaleString()} available · Delivery: {bankSource === "database" ? "Central database" : "Local fallback"}.</p>
      {syncStatus === "syncing" && <p className="fine-print">Syncing XP to leaderboard…</p>}
      {syncStatus === "synced" && (
        <p className="form-message success">
          {xpEarned ? `+${xpEarned} XP` : "Score"} synced to your profile &amp; leaderboard!
        </p>
      )}
      {syncStatus === "guest" && (
        <p className="fine-print">
          <Link href="/login?next=%2Fgames%2Fwho-sabi-naija">Sign in</Link> to save your XP and appear on the leaderboard.
        </p>
      )}
      <div className="result-actions">
        <button className="primary-button" onClick={restart}>Play again ↻</button>
        <Link className="secondary-button" href="/leaderboard">Leaderboard ↗</Link>
        <Link className="secondary-button" href="/dashboard">Back to dashboard</Link>
      </div>
    </section>
  );

  if (!question) return <section className="quiz-card"><p>Preparing your questions…</p></section>;

  return (
    <section className="quiz-card">
      <div className="quiz-heading">
        <div><p className="eyebrow">WHO SABI NAIJA?</p><p className="muted small">Question {index + 1} of {questions.length} · {bankSource === "database" ? "DATABASE" : "LOCAL"}</p></div>
        <div className={`timer ${seconds <= 5 ? "urgent" : ""}`}>00:{String(seconds).padStart(2, "0")}</div>
      </div>
      <div className="progress-track"><span style={{ width: `${((index + 1) / questions.length) * 100}%` }} /></div>
      <p className="category-tag">{question.category}</p>
      <h2 className="question-text">{question.question}</h2>
      <div className="answer-list">{question.answers.map((answer, i) => (
        <button key={`${question.id}-${i}`} className={`answer-option ${selected !== null && i === question.correct ? "correct" : ""} ${selected === i && i !== question.correct ? "incorrect" : ""}`} disabled={selected !== null || timedOut} onClick={() => choose(i)}>
          <span>{String.fromCharCode(65 + i)}</span>{answer}{selected !== null && i === question.correct ? <b>✓</b> : null}
        </button>
      ))}</div>
      {(selected !== null || timedOut) && <div className="answer-feedback">
        <strong>{timedOut ? "Time's up!" : selected === question.correct ? "Correct!" : "Not quite."}</strong>
        <p>{question.fact}</p>
        <button className="primary-button" onClick={advance}>{index === questions.length - 1 ? "See my result" : "Next question →"}</button>
      </div>}
      <div className="quiz-footer"><span>YOUR SCORE: {score}</span><span>NAIJA PLAY</span></div>
    </section>
  );
}
