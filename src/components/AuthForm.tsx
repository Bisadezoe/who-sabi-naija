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
  const [acceptedPolicies, setAcceptedPolicies] = useState(true);
  const [showPassword, setShowPassword] = useState(false);
  const [needsConfirmation, setNeedsConfirmation] = useState(false);
  const [message, setMessage] = useState<Msg | null>(notice ? { text: notice, kind: "info" } : null);
  const [busy, setBusy] = useState(false);

  const say = (text: string, kind: Msg["kind"]) => setMessage({ text, kind });

  async function resendConfirmation() {
    if (busy) return;
    const trimmedEmail = email.trim();
    if (!trimmedEmail) {
      say("Enter your email address first so we can resend the confirmation link.", "error");
      return;
    }
    setBusy(true);
    try {
      const supabase = createClient();
      const origin = window.location.origin;
      const next = safeNext(new URLSearchParams(window.location.search).get("next"));
      const { error } = await supabase.auth.resend({
        type: "signup",
        email: trimmedEmail,
        options: {
          emailRedirectTo: `${origin}/auth/callback?next=${encodeURIComponent(next)}`,
        },
      });
      if (error) throw error;
      say("Confirmation email resent! Check your inbox and spam folder.", "success");
      setNeedsConfirmation(false);
    } catch (error) {
      say(friendlyAuthError(error), "error");
    } finally {
      setBusy(false);
    }
  }

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (busy) return;
    setBusy(true);
    setMessage(null);
    setNeedsConfirmation(false);
    try {
      const supabase = createClient();
      const origin = window.location.origin;
      const next = safeNext(new URLSearchParams(window.location.search).get("next"));

      if (mode === "signup") {
        if (!acceptedPolicies) {
          say("Please accept the Security & Privacy Policy and Terms of Service to create an account.", "error");
          return;
        }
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
        const trimmedEmail = email.trim().toLowerCase();

        // Try server-side instant signup first (auto-confirms without hitting Supabase's 2/hr default SMTP limit).
        const signupRes = await fetch("/api/auth/signup", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            email: trimmedEmail,
            password,
            displayName: name,
            acceptedPolicies,
          }),
        });
        const signupPayload = (await signupRes.json().catch(() => ({}))) as {
          ok?: boolean;
          fallback?: boolean;
          userId?: string | null;
          error?: string;
        };

        if (!signupRes.ok) {
          say(signupPayload.error || "Could not create your account. Please try again.", "error");
          return;
        }

        let createdUserId: string | null = signupPayload.userId ?? null;

        if (signupPayload.ok) {
          // Account is already confirmed on the server; sign straight in.
          const { error: signInError } = await supabase.auth.signInWithPassword({
            email: trimmedEmail,
            password,
          });
          if (signInError) throw signInError;
        } else {
          // Fallback when SUPABASE_SERVICE_ROLE_KEY is not set: use standard client signup.
          const { data, error } = await supabase.auth.signUp({
            email: trimmedEmail,
            password,
            options: {
              data: { display_name: name },
              emailRedirectTo: `${origin}/auth/callback?next=${encodeURIComponent(next)}`
            }
          });
          if (error) throw error;
          // Supabase hides duplicate emails: it returns a user with no identities and no error.
          if (data.user && data.user.identities && data.user.identities.length === 0) {
            say("An account with this email already exists. Try signing in instead.", "error");
            return;
          }
          createdUserId = data.user?.id ?? null;

          if (!data.session) {
            // If Supabase still has email confirmation enabled, try direct sign-in first; otherwise inform user.
            const { error: directSignInError } = await supabase.auth.signInWithPassword({
              email: trimmedEmail,
              password,
            });
            if (directSignInError) {
              setNeedsConfirmation(true);
              say("Account created! Please check your email to confirm, then sign in.", "success");
              return;
            }
          }
        }

        // Trigger optional welcome notification in the background (non-blocking).
        void fetch("/api/auth/welcome-email", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            email: trimmedEmail,
            displayName: name,
            userId: createdUserId,
          }),
        }).catch(() => {
          // Non-blocking: account creation succeeds even if notification fails.
        });

        window.location.assign(next);
        return;
      } else if (mode === "login") {
        const trimmedEmail = email.trim();
        const { error } = await supabase.auth.signInWithPassword({ email: trimmedEmail, password });
        if (error) {
          if (error.message.toLowerCase().includes("email not confirmed")) {
            setNeedsConfirmation(true);
          }
          throw error;
        }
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
          <div style={{ position: "relative", display: "flex", alignItems: "center" }}>
            <input
              type={showPassword ? "text" : "password"}
              autoComplete={mode === "login" ? "current-password" : "new-password"}
              value={password}
              onChange={e => setPassword(e.target.value)}
              minLength={8}
              maxLength={72}
              placeholder="At least 8 characters"
              style={{ width: "100%", paddingRight: "4.5rem" }}
              required
            />
            <button
              type="button"
              onClick={() => setShowPassword(v => !v)}
              aria-label={showPassword ? "Hide password" : "Show password"}
              style={{
                position: "absolute",
                right: "0.75rem",
                background: "transparent",
                border: 0,
                color: "inherit",
                opacity: 0.75,
                cursor: "pointer",
                fontSize: "0.8rem",
                fontWeight: 600,
              }}
            >
              {showPassword ? "Hide" : "Show"}
            </button>
          </div>
        </label>
      )}
      {mode === "reset" && (
        <label>Confirm new password
          <input type={showPassword ? "text" : "password"} autoComplete="new-password" value={confirm}
            onChange={e => setConfirm(e.target.value)} minLength={8} maxLength={72} required />
        </label>
      )}
      {mode === "signup" && (
        <label style={{ display: "flex", alignItems: "flex-start", gap: "0.55rem", fontSize: "0.82rem", lineHeight: 1.4, cursor: "pointer" }}>
          <input
            type="checkbox"
            checked={acceptedPolicies}
            onChange={e => setAcceptedPolicies(e.target.checked)}
            style={{ width: "auto", marginTop: "0.2rem" }}
            required
          />
          <span>
            I agree to the <Link href="/terms" style={{ textDecoration: "underline" }}>Terms of Service</Link> and{" "}
            <Link href="/security" style={{ textDecoration: "underline" }}>Security &amp; Privacy Policy</Link>, and consent to account-creation email notifications.
          </span>
        </label>
      )}
      {mode === "login" && (
        <Link className="form-link" href="/forgot-password">Forgot your password?</Link>
      )}
      <button className="primary-button" disabled={busy}>{busy ? "Please wait…" : label}</button>
      {needsConfirmation && (
        <button
          type="button"
          className="secondary-button"
          onClick={resendConfirmation}
          disabled={busy}
        >
          Resend confirmation email
        </button>
      )}
      {message && (
        <p className={`form-message ${message.kind}`} role={message.kind === "error" ? "alert" : "status"}>
          {message.text}
        </p>
      )}
    </form>
  );
}
