#!/usr/bin/env node
/**
 * NAIJA PLAY question-bank bulk importer.
 * Usage:
 *   node scripts/import-question-bank.mjs data/questions.jsonl --dry-run
 *   node scripts/import-question-bank.mjs data/questions.jsonl
 *
 * Requires SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY in the local environment.
 * Never expose the service-role key in browser code or commit it to Git.
 */
import fs from "node:fs";
import path from "node:path";
import { createClient } from "@supabase/supabase-js";

const input = process.argv[2];
const dryRun = process.argv.includes("--dry-run");
const chunkSize = 250;

if (!input) {
  console.error("Usage: node scripts/import-question-bank.mjs <file.jsonl> [--dry-run]");
  process.exit(1);
}
const url = process.env.SUPABASE_URL;
const serviceKey = process.env.SUPABASE_SERVICE_ROLE_KEY;
if (!dryRun && (!url || !serviceKey)) {
  console.error("Set SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY in your local shell.");
  process.exit(1);
}

const file = path.resolve(input);
const lines = fs.readFileSync(file, "utf8").split(/\r?\n/).filter(line => line.trim());
const errors = [];
const parsed = [];
const localPrompts = new Set();

for (let i = 0; i < lines.length; i++) {
  let q;
  try { q = JSON.parse(lines[i]); }
  catch { errors.push(`Line ${i + 1}: invalid JSON`); continue; }

  const required = ["category", "prompt", "options", "correct_answer", "explanation", "licence"];
  const missing = required.filter(key => q[key] === undefined || q[key] === null || q[key] === "");
  if (missing.length) { errors.push(`Line ${i + 1}: missing ${missing.join(", ")}`); continue; }
  if (!Array.isArray(q.options) || q.options.length !== 4 || q.options.some(v => typeof v !== "string" || !v.trim())) {
    errors.push(`Line ${i + 1}: options must contain exactly four non-empty strings`); continue;
  }
  if (new Set(q.options.map(v => v.trim().toLowerCase())).size !== 4) {
    errors.push(`Line ${i + 1}: answer options must be unique`); continue;
  }
  if (!q.options.includes(q.correct_answer)) {
    errors.push(`Line ${i + 1}: correct_answer must match one option exactly`); continue;
  }
  if (!["original-curated", "CC0", "CC-BY-4.0", "CC-BY-SA-4.0", "licensed"].includes(q.licence)) {
    errors.push(`Line ${i + 1}: unsupported licence label`); continue;
  }
  if (q.licence !== "original-curated" && !q.source_url) {
    errors.push(`Line ${i + 1}: externally sourced questions need source_url`); continue;
  }
  const normalized = q.prompt.trim().replace(/\s+/g, " ").toLowerCase();
  if (localPrompts.has(normalized)) { errors.push(`Line ${i + 1}: duplicate prompt in this file`); continue; }
  localPrompts.add(normalized);
  parsed.push({
    category: String(q.category).trim().toUpperCase(),
    prompt: q.prompt.trim(),
    options: q.options,
    correct_answer: q.correct_answer,
    explanation: q.explanation,
    source_label: q.source_label || "NAIJA PLAY",
    source_url: q.source_url || null,
    licence: q.licence,
    review_status: q.review_status || "needs_review",
    region: q.region || null,
    language: q.language || "en",
    difficulty: q.difficulty || "intermediate",
    tags: Array.isArray(q.tags) ? q.tags : []
  });
}

if (errors.length) {
  console.error(`Validation failed: ${errors.length} issue(s).`);
  errors.slice(0, 100).forEach(e => console.error(`- ${e}`));
  process.exit(1);
}
console.log(`Validated ${parsed.length} question(s).`);
if (dryRun) {
  console.log("Dry run only. No database changes made.");
  process.exit(0);
}

const supabase = createClient(url, serviceKey, { auth: { persistSession: false } });
const existing = new Set();
for (let from = 0; ; from += 1000) {
  const { data, error } = await supabase.from("naija_question_bank").select("prompt").range(from, from + 999);
  if (error) throw error;
  for (const row of data || []) existing.add(row.prompt.trim().replace(/\s+/g, " ").toLowerCase());
  if (!data || data.length < 1000) break;
}
const fresh = parsed.filter(q => !existing.has(q.prompt.trim().replace(/\s+/g, " ").toLowerCase()));
let inserted = 0;
for (let i = 0; i < fresh.length; i += chunkSize) {
  const batch = fresh.slice(i, i + chunkSize);
  const { error } = await supabase.from("naija_question_bank").insert(batch);
  if (error) throw error;
  inserted += batch.length;
  console.log(`Imported ${inserted}/${fresh.length}`);
}
console.log(`Finished. ${inserted} inserted; ${parsed.length - fresh.length} existing prompt(s) skipped.`);
