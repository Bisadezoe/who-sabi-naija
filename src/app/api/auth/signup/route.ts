import { NextRequest, NextResponse } from "next/server";
import { createClient as createSupabaseAdmin } from "@supabase/supabase-js";

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const NAME_RE = /^[A-Za-z0-9_]{2,24}$/;

export async function POST(request: NextRequest) {
  try {
    const supabaseUrl = process.env.NEXT_PUBLIC_SUPABASE_URL;
    const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY;

    // If the server service role key is not configured, let the client fall back
    // to standard supabase.auth.signUp() (works instantly when Confirm Email is OFF).
    if (!supabaseUrl || !serviceRoleKey) {
      return NextResponse.json({ fallback: true }, { status: 200 });
    }

    const body = (await request.json()) as {
      email?: unknown;
      password?: unknown;
      displayName?: unknown;
      acceptedPolicies?: unknown;
    };

    const email = typeof body.email === "string" ? body.email.trim().toLowerCase() : "";
    const password = typeof body.password === "string" ? body.password : "";
    const displayName = typeof body.displayName === "string" ? body.displayName.trim() : "";
    const acceptedPolicies = body.acceptedPolicies === true;

    if (!acceptedPolicies) {
      return NextResponse.json(
        { error: "Please accept the Security & Privacy Policy and Terms of Service to create an account." },
        { status: 400 }
      );
    }

    if (!NAME_RE.test(displayName)) {
      return NextResponse.json(
        { error: "Player name must be 2–24 characters: letters, numbers or underscore only." },
        { status: 400 }
      );
    }

    if (!EMAIL_RE.test(email)) {
      return NextResponse.json(
        { error: "Please enter a valid email address." },
        { status: 400 }
      );
    }

    if (password.length < 8 || password.length > 72) {
      return NextResponse.json(
        { error: "Password must be between 8 and 72 characters." },
        { status: 400 }
      );
    }

    const admin = createSupabaseAdmin(supabaseUrl, serviceRoleKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });

    const { data: available, error: checkError } = await admin.rpc("is_display_name_available", {
      name: displayName,
    });
    if (!checkError && available === false) {
      return NextResponse.json(
        { error: "That player name is taken. Try another one." },
        { status: 409 }
      );
    }

    // Creates an immediately confirmed user without invoking Supabase's 2/hr default SMTP.
    const { data, error } = await admin.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
      user_metadata: { display_name: displayName },
    });

    if (error) {
      const m = error.message.toLowerCase();
      if (m.includes("already") || m.includes("exists") || m.includes("registered")) {
        return NextResponse.json(
          { error: "An account with this email already exists. Try signing in instead." },
          { status: 409 }
        );
      }
      return NextResponse.json({ error: error.message }, { status: 400 });
    }

    return NextResponse.json({
      ok: true,
      userId: data.user?.id ?? null,
    });
  } catch {
    return NextResponse.json(
      { error: "Could not create your account right now. Please try again." },
      { status: 500 }
    );
  }
}
