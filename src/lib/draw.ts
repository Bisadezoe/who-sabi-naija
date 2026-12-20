import { BANK, BANK_SIZE, type Question } from "./questions";

const KEY = "naija-play-seen-v1";
const MAX_PER_CATEGORY = 3;

function shuffle<T>(arr: T[]): T[] {
  const a = [...arr];
  for (let i = a.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [a[i], a[j]] = [a[j], a[i]];
  }
  return a;
}

function loadSeen(): Set<number> {
  try {
    const raw = window.localStorage.getItem(KEY);
    const ids = raw ? (JSON.parse(raw) as number[]) : [];
    return new Set(ids.filter(n => Number.isInteger(n) && n >= 0 && n < BANK_SIZE));
  } catch { return new Set(); }
}
function saveSeen(seen: Set<number>) {
  try { window.localStorage.setItem(KEY, JSON.stringify([...seen])); } catch { /* storage unavailable */ }
}

// Picks `count` questions the player has not seen yet, mixes the categories, and shuffles the answer order.
// When the player has seen (almost) everything, the history resets so play can continue without a dead end.
export function drawRound(count = 10, category: string | null = null): { questions: Question[]; seen: number; total: number } {
  let seen = loadSeen();
  const categoryBank = category ? BANK.filter(q => q.category === category) : BANK;
  let pool = categoryBank.filter(q => !seen.has(q.id));
  let picked: Question[] = [];

  if (pool.length < count) {
    picked = shuffle(pool);              // use up whatever is left first
    seen = new Set(picked.map(q => q.id)); // then start a fresh cycle
    pool = categoryBank.filter(q => !seen.has(q.id));
  }

  const counts = new Map<string, number>();
  picked.forEach(q => counts.set(q.category, (counts.get(q.category) || 0) + 1));
  const shuffled = shuffle(pool);
  for (const q of shuffled) {
    if (picked.length >= count) break;
    if ((counts.get(q.category) || 0) >= MAX_PER_CATEGORY) continue;
    picked.push(q); counts.set(q.category, (counts.get(q.category) || 0) + 1);
  }
  for (const q of shuffled) { // top up if the category cap left gaps
    if (picked.length >= count) break;
    if (!picked.includes(q)) picked.push(q);
  }

  picked.forEach(q => seen.add(q.id));
  saveSeen(seen);

  const questions = shuffle(picked).map(q => {
    const order = shuffle(q.answers.map((text, i) => ({ text, ok: i === q.correct })));
    return { ...q, answers: order.map(o => o.text), correct: order.findIndex(o => o.ok) };
  });
  return { questions, seen: seen.size, total: categoryBank.length };
}
