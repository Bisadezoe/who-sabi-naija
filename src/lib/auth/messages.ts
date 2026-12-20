// Turns raw Supabase/network errors into friendly, non-leaky messages.
export function friendlyAuthError(error: unknown): string {
  const raw = error instanceof Error ? error.message : String(error ?? "");
  const m = raw.toLowerCase();

  if (m.includes("environment variables")) return "Sign-in is not available yet. The app is not connected to its database.";
  if (m.includes("invalid login credentials")) return "Email or password is incorrect.";
  if (m.includes("email not confirmed")) return "Please confirm your email first. Check your inbox (and spam folder) for the link.";
  if (m.includes("already registered") || m.includes("already been registered")) return "An account with this email already exists. Try signing in instead.";
  if (m.includes("database error saving new user")) return "That player name could not be used. Please choose a different one.";
  if (m.includes("over_email_send_rate_limit") || m.includes("email rate limit")) return "Sign-up emails are temporarily rate-limited. Please try again in a few minutes.";
  if (m.includes("rate limit") || m.includes("too many")) return "Too many attempts. Please wait a few minutes and try again.";
  if (m.includes("password should be") || m.includes("weak password")) return "Password is too weak. Use at least 8 characters with a mix of letters and numbers.";
  if (m.includes("same password")) return "Choose a password different from your current one.";
  if (m.includes("failed to fetch") || m.includes("network")) return "Network problem. Check your connection and try again.";
  if (m.includes("session") && m.includes("missing")) return "Your reset link has expired. Request a new one.";
  return "Something went wrong. Please try again.";
}

export const NOTICES: Record<string, string> = {
  not_configured: "The app is not connected to Supabase yet. Add the environment variables and redeploy.",
  auth_callback: "That confirmation link is invalid or has expired. Sign in, or request a new link.",
  session_expired: "Please sign in to continue.",
  confirmed: "Email confirmed. You can sign in now."
};
