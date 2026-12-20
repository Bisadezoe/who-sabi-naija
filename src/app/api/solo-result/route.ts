import { NextRequest, NextResponse } from "next/server";
import { createClient } from "@/lib/supabase/server";

export const dynamic = "force-dynamic";

export async function POST(request: NextRequest) {
  try {
    const body = (await request.json()) as {
      correct?: unknown;
      total?: unknown;
    };

    const correct = typeof body.correct === "number" ? Math.trunc(body.correct) : -1;
    const total = typeof body.total === "number" ? Math.trunc(body.total) : -1;

    if (total < 1 || total > 20 || correct < 0 || correct > total) {
      return NextResponse.json({ error: "Invalid round score." }, { status: 400 });
    }

    const supabase = await createClient();
    const {
      data: { user },
    } = await supabase.auth.getUser();

    if (!user) {
      return NextResponse.json({ synced: false, reason: "unauthenticated" }, { status: 200 });
    }

    const { data, error } = await supabase.rpc("record_solo_quiz_result", {
      p_correct: correct,
      p_total: total,
    });

    if (error) {
      return NextResponse.json(
        { synced: false, error: error.message },
        { status: 400 }
      );
    }

    return NextResponse.json(
      { synced: true, result: data },
      { headers: { "Cache-Control": "no-store" } }
    );
  } catch (error) {
    return NextResponse.json(
      {
        synced: false,
        error: error instanceof Error ? error.message : "Could not sync score.",
      },
      { status: 500 }
    );
  }
}
