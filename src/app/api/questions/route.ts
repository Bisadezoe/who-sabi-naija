import { NextRequest, NextResponse } from "next/server";
import { createClient } from "@/lib/supabase/server";

export const dynamic = "force-dynamic";

export async function GET(request: NextRequest) {
  const categoryParam = request.nextUrl.searchParams.get("category");
  const category = categoryParam && categoryParam !== "ALL" ? categoryParam : null;
  const allowed = new Set([
    "MUSIC", "FOOD", "CULTURE", "LANGUAGE", "ENTERTAINMENT", "SPORTS",
    "FOOTBALL", "HISTORY", "GEOGRAPHY", "BUSINESS", "NAIJA LIFE",
    "SCIENCE", "EDUCATION", "FASHION", "TECHNOLOGY"
  ]);
  if (category && !allowed.has(category)) {
    return NextResponse.json({ error: "Unknown question category." }, { status: 400 });
  }

  try {
    const supabase = await createClient();
    const { data, error } = await supabase.rpc("get_solo_quiz_questions", {
      p_limit: 10,
      p_category: category
    });
    if (error) throw error;

    let countQuery = supabase.from("naija_question_bank")
      .select("id", { count: "exact", head: true })
      .eq("review_status", "published");
    if (category) countQuery = countQuery.eq("category", category);
    const { count } = await countQuery;

    return NextResponse.json({
      source: "database",
      total: count ?? data?.length ?? 0,
      questions: (data ?? []).map((q: {
        id: number; category: string; prompt: string; options: string[];
        correct_index: number; explanation: string;
      }) => ({
        id: q.id,
        category: q.category,
        question: q.prompt,
        answers: q.options,
        correct: q.correct_index,
        fact: q.explanation
      }))
    }, { headers: { "Cache-Control": "no-store" } });
  } catch (error) {
    return NextResponse.json({
      error: "The central question bank is not available yet. Apply migration 007 and configure Supabase.",
      detail: error instanceof Error ? error.message : "Unknown database error."
    }, { status: 503 });
  }
}
