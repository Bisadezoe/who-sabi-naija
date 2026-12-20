"use client";

import Link from "next/link";
import { FormEvent, useState } from "react";
import { createClient } from "@/lib/supabase/client";
import { friendlyAuthError } from "@/lib/auth/messages";
import { safeNext } from "@/lib/auth/safe-next";

type Mode = "login" | "signup" | "forgot" | "reset";
type Msg = { text: string; kind: "info" | "error" | "success" };

const NAME_RE = /^[A-Za-z0-9_]{2,24}$/;

export default function AuthForm({ mode, notice }: { mode: Mode; notice?: string }) {
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [confirm, setConfirm] = useState("");
  const [displayName, setDisplayName] = useState("");
  const [message, setMessage] = useState<Msg | null>(notice ? { text: notice, kind: "info" } : null);
  const [busy, setBusy] = useState(false);

  const say = (text: string, kind: Msg["kind"]) => setMessage({ text, kind });

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (busy) return;
    setBusy(true);
    setMessage(null);
    try {
      const supabase = createClient();
      const origin = window.location.origin;

      if (mode === "signup") {
        const name = displayName.trim();
        if (!NAME_RE.test(name)) {
          say("Player name must be 2–24 characters: letters, numbers or underscore only.", "error");
          return;
        }
        // Friendly duplicate-name check (the database unique index is the real enforcement).
        const { data: available, error: checkError } = await supabase.rpc("is_display_name_available", { name });
        if (!checkError && available === false) {
          say("That player name is taken. Try another one.", "error");
          return;
        }
        const { data, error } = await supabase.auth.signUp({
          email: email.trim(),
          password,
          options: {
            data: { display_name: name },
            emailRedirectTo: `${origin}/auth/callback?next=/dashboard`
          }
        });
        if (error) throw error;
        // Supabase hides duplicate emails: it returns a user with no identities and no error.
        if (data.user && data.user.identities && data.user.identities.length === 0) {
          say("An account with this email already exists. Try signing in instead.", "error");
          return;
        }
        if (data.session) {
          window.location.assign("/dashboard"); // email confirmation is switched off
          return;
        }
        say("Almost there! We sent a confirmation link to your email. Open it, then sign in.", "success");
      } else if (mode === "login") {
        const { error } = await supabase.auth.signInWithPassword({ email: email.trim(), password });
        if (error) throw error;
        const next = safeNext(new URLSearchParams(window.location.search).get("next"));
        window.location.assign(next);
      } else if (mode === "forgot") {
        const { error } = await supabase.auth.resetPasswordForEmail(email.trim(), {
          redirectTo: `${origin}/auth/callback?next=/reset-password`
        });
        if (error) throw error;
        // Same message whether or not the email exists (prevents account enumeration).
        say("If an account exists for that email, a reset link is on its way.", "success");
      } else {
        if (password !== confirm) {
          say("Passwords do not match.", "error");
          return;
        }
        const { error } = await supabase.auth.updateUser({ password });
        if (error) throw error;
        say("Password updated. Taking you to your dashboard…", "success");
        setTimeout(() => window.location.assign("/dashboard"), 900);
      }
    } catch (error) {
      say(friendlyAuthError(error), "error");
    } finally {
      setBusy(false);
    }
  }

  const label = {
    login: "Sign in",
    signup: "Create account",
    forgot: "Send reset link",
    reset: "Update password"
  }[mode];

  return (
    <form className="auth-form" onSubmit={submit} noValidate={false}>
      {mode === "signup" && (
        <label>Player name
          <input value={displayName} onChange={e => setDisplayName(e.target.value)}
            placeholder="e.g. LagosLegend" minLength={2} maxLength={24}
            pattern="[A-Za-z0-9_]{2,24}" title="Letters, numbers and underscore only"
            autoComplete="nickname" autoCapitalize="none" spellCheck={false} required />
        </label>
      )}
      {mode !== "reset" && (
        <label>Email address
          <input type="email" autoComplete="email" inputMode="email" autoCapitalize="none" value={email}
            onChange={e => setEmail(e.target.value)} placeholder="you@example.com" required />
        </label>
      )}
      {mode !== "forgot" && (
        <label>{mode === "reset" ? "New password" : "Password"}
          <input type="password"
            autoComplete={mode === "login" ? "current-password" : "new-password"}
            value={password} onChange={e => setPassword(e.target.value)}
            minLength={8} maxLength={72} placeholder="At least 8 characters" required />
        </label>
      )}
      {mode === "reset" && (
        <label>Confirm new password
          <input type="password" autoComplete="new-password" value={confirm}
            onChange={e => setConfirm(e.target.value)} minLength={8} maxLength={72} required />
        </label>
      )}
      {mode === "login" && (
        <Link className="form-link" href="/forgot-password">Forgot your password?</Link>
      )}
      <button className="primary-button" disabled={busy}>{busy ? "Please wait…" : label}</button>
      {message && (
        <p className={`form-message ${message.kind}`} role={message.kind === "error" ? "alert" : "status"}>
          {message.text}
        </p>
      )}
    </form>
  );
}
