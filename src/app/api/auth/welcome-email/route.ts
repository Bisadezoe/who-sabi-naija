import { NextRequest, NextResponse } from "next/server";
import { createClient as createSupabaseAdmin } from "@supabase/supabase-js";
import { sendAccountCreatedEmail } from "@/lib/email/notifications";

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const NAME_RE = /^[A-Za-z0-9_]{2,24}$/;

export async function POST(request: NextRequest) {
  try {
    const body = (await request.json()) as {
      email?: unknown;
      displayName?: unknown;
      userId?: unknown;
    };

    const email = typeof body.email === "string" ? body.email.trim() : "";
    const displayName = typeof body.displayName === "string" ? body.displayName.trim() : "";
    const userId = typeof body.userId === "string" ? body.userId.trim() : null;

    if (!EMAIL_RE.test(email) || !NAME_RE.test(displayName)) {
      return NextResponse.json({ error: "Invalid account payload." }, { status: 400 });
    }

    const siteUrl =
      process.env.NEXT_PUBLIC_SITE_URL ||
      new URL(request.url).origin;

    const emailResult = await sendAccountCreatedEmail({
      to: email,
      displayName,
      siteUrl,
    });

    // Record security/notification audit event if service role is configured.
    const supabaseUrl = process.env.NEXT_PUBLIC_SUPABASE_URL;
    const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY;
    if (supabaseUrl && serviceRoleKey && userId) {
      const admin = createSupabaseAdmin(supabaseUrl, serviceRoleKey, {
        auth: { autoRefreshToken: false, persistSession: false },
      });
      await admin.from("account_security_events").insert({
        user_id: userId,
        event_type: "account_created",
        detail: emailResult.sent
          ? `Welcome notification sent via ${emailResult.provider}`
          : `Welcome notification skipped (${emailResult.reason || "provider unconfigured"})`,
      });
    }

    return NextResponse.json({
      ok: true,
      emailSent: emailResult.sent,
      provider: emailResult.provider,
    });
  } catch {
    return NextResponse.json({ ok: false }, { status: 500 });
  }
}
