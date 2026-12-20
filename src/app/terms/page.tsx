import Link from "next/link";

export default function TermsPage() {
  return (
    <main className="shell dashboard">
      <nav className="nav">
        <Link className="brand" href="/">WHO SABI <span>NAIJA</span></Link>
        <Link className="text-button" href="/signup">Create Account ↗</Link>
      </nav>

      <section className="welcome">
        <p className="eyebrow">TERMS OF SERVICE</p>
        <h1>Play fair. <span>Respect the culture.</span></h1>
        <p className="muted">
          Effective December 2026 · Who Sabi Naija / Naija Play Universe.
        </p>
      </section>

      <section className="panel" style={{ display: "grid", gap: "18px", lineHeight: 1.7 }}>
        <div>
          <h2>1. Player Accounts</h2>
          <p className="muted">
            You are responsible for keeping your login credentials confidential and choosing a
            respectful Player ID (2–24 alphanumeric or underscore characters). One account per
            player for competitive leaderboards and tournaments.
          </p>
        </div>

        <div>
          <h2>2. Fair Play &amp; Anti-Cheat</h2>
          <p className="muted">
            Automated bots, score tampering, match-fixing, or exploiting bugs to inflate XP or
            tournament standings are strictly prohibited and may result in XP reset or account
            suspension.
          </p>
        </div>

        <div>
          <h2>3. Notifications &amp; Communications</h2>
          <p className="muted">
            By creating an account, you consent to essential transactional emails including email
            verification, account-creation notifications, and password-recovery messages.
          </p>
        </div>

        <div>
          <h2>4. Contact &amp; Appeals</h2>
          <p className="muted">
            Questions, feedback, or moderation appeals can be submitted through{" "}
            <Link href="/feedback">Feedback</Link> or your <Link href="/account-status">Account Status</Link> page.
          </p>
        </div>
      </section>
    </main>
  );
}
