import Link from "next/link";

export default function SecurityPolicyPage() {
  return (
    <main className="shell dashboard">
      <nav className="nav">
        <Link className="brand" href="/">WHO SABI <span>NAIJA</span></Link>
        <Link className="text-button" href="/signup">Create Account ↗</Link>
      </nav>

      <section className="welcome">
        <p className="eyebrow">SECURITY &amp; PRIVACY POLICY</p>
        <h1>How we protect <span>your account.</span></h1>
        <p className="muted">
          Effective December 2026 · Applies to Web, PWA, and the Who Sabi Naija Android app.
        </p>
      </section>

      <section className="panel" style={{ display: "grid", gap: "18px", lineHeight: 1.7 }}>
        <div>
          <h2>1. Authentication &amp; Password Security</h2>
          <p className="muted">
            Accounts are secured with Supabase Auth. Passwords must be at least 8 characters and are
            hashed server-side—never stored or logged in plain text. Email verification and
            password recovery use short-lived PKCE / token-hash links.
          </p>
        </div>

        <div>
          <h2>2. Account-Creation &amp; Security Email Notifications</h2>
          <p className="muted">
            When you register a new Player ID, we send a confirmation link and account-creation
            notification to your email address. If you ever receive a sign-up or password-reset
            email you did not request, do not click the link and report it immediately.
          </p>
        </div>

        <div>
          <h2>3. Database Row-Level Security (RLS) &amp; Fair Play</h2>
          <p className="muted">
            Player XP, match wins, wallet balances, and leaderboard rankings are protected by
            PostgreSQL Row-Level Security and server-authoritative RPC functions. Clients cannot
            directly edit XP, wins, or match outcomes.
          </p>
        </div>

        <div>
          <h2>4. Transport &amp; Browser Security Headers</h2>
          <p className="muted">
            All traffic is served over HTTPS with Strict-Transport-Security (HSTS),
            X-Frame-Options: DENY, X-Content-Type-Options: nosniff, and strict Referrer-Policy
            and Permissions-Policy protections.
          </p>
        </div>

        <div>
          <h2>5. Data &amp; Moderation</h2>
          <p className="muted">
            We store only what is needed to run your Player ID, match history, and leaderboard
            standing. You can report abusive players via <Link href="/report-player">Report Player</Link>{" "}
            or contact the team via <Link href="/feedback">Feedback</Link>.
          </p>
        </div>
      </section>
    </main>
  );
}
