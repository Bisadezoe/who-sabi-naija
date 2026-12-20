import Link from "next/link";
import { createClient } from "@/lib/supabase/server";
import FeedbackForm from "@/components/FeedbackForm";

export const metadata = {
  title: "Feedback & Reviews",
  description: "Share your review, bug reports, and ideas for Who Sabi Naija.",
};

type Props = { searchParams: Promise<{ error?: string; sent?: string }> };

type FeedbackItem = {
  id: string;
  rating: number;
  category: string;
  platform: string;
  title: string;
  message: string;
  status: string;
  admin_note: string | null;
  created_at: string;
};

export default async function FeedbackPage({ searchParams }: Props) {
  const params = await searchParams;
  const isConfigured = Boolean(
    process.env.NEXT_PUBLIC_SUPABASE_URL && process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY
  );

  let user: { id: string } | null = null;
  let myReviews: FeedbackItem[] = [];
  let tableUnavailable = false;

  if (isConfigured) {
    try {
      const db = await createClient();
      const { data: userData } = await db.auth.getUser();
      user = userData.user;
      if (user) {
        const { data, error } = await db
          .from("naija_app_feedback")
          .select("id,rating,category,platform,title,message,status,admin_note,created_at")
          .eq("user_id", user.id)
          .order("created_at", { ascending: false })
          .limit(20);
        if (error) {
          tableUnavailable = true;
        } else {
          myReviews = (data as FeedbackItem[]) || [];
        }
      }
    } catch {
      tableUnavailable = true;
    }
  }

  return (
    <main className="universe-shell quest-page">
      <div className="universe-main" style={{ maxWidth: 840, margin: "0 auto", width: "100%" }}>
        <header className="universe-topbar">
          <div>
            <p className="universe-kicker">WHO SABI NAIJA · PLAYER VOICE</p>
            <p className="universe-season">REVIEWS &amp; FEEDBACK</p>
          </div>
          <div className="topbar-actions">
            <Link className="universe-secondary" href="/install">
              GET APP
            </Link>
            <Link className="universe-secondary" href={user ? "/dashboard" : "/"}>
              ← {user ? "UNIVERSE" : "HOME"}
            </Link>
          </div>
        </header>

        <section className="quest-hero" style={{ minHeight: 190 }}>
          <div className="quest-hero-copy">
            <p className="universe-kicker">BETA REVIEWS · IDEAS · BUG REPORTS</p>
            <h1>
              Tell us how it <span>plays.</span>
            </h1>
            <p>
              Rate Who Sabi Naija, suggest new Nigerian trivia categories, or flag any issue you
              spot on Web, PWA, or Android APK.
            </p>
          </div>
        </section>

        {params.error && <p className="progress-notice error">{params.error}</p>}
        {params.sent && (
          <p className="progress-notice success">
            Thank you! Your review has been saved for the Who Sabi Naija team.
          </p>
        )}

        <section className="panel quest-inventory-panel" style={{ marginTop: 20 }}>
          {!isConfigured ? (
            <div className="feedback-gate">
              <h2>Connect Supabase to save reviews</h2>
              <p className="muted">
                This deployment is running without database credentials yet. Once Supabase is
                connected and migration <code>039_app_feedback.sql</code> is applied, signed-in
                players can submit reviews right here and moderators can triage them in{" "}
                <code>/admin</code>.
              </p>
              <Link className="universe-primary" href="/games/who-sabi-naija">
                PLAY SOLO ARENA ↗
              </Link>
            </div>
          ) : !user ? (
            <div className="feedback-gate">
              <h2>Sign in to leave a review</h2>
              <p className="muted">
                Reviews are tied to your player account to prevent spam and let you track team
                responses.
              </p>
              <div className="welcome-ctas">
                <Link className="universe-primary" href="/login?next=%2Ffeedback">
                  SIGN IN TO REVIEW ↗
                </Link>
                <Link className="universe-secondary" href="/signup?next=%2Ffeedback">
                  CREATE PLAYER ID
                </Link>
              </div>
            </div>
          ) : (
            <>
              <FeedbackForm />
              {tableUnavailable && (
                <p className="progress-notice error" style={{ marginTop: 14 }}>
                  Feedback storage is not initialized yet. Apply{" "}
                  <code>supabase/migrations/039_app_feedback.sql</code> before collecting live
                  reviews.
                </p>
              )}
              <p className="muted" style={{ marginTop: 14 }}>
                Players can submit up to 5 reviews every 24 hours. Feedback is visible to you and
                authorised administrators in the Control Centre.
              </p>
            </>
          )}
        </section>

        {user && myReviews.length > 0 && (
          <section className="panel quest-inventory-panel" style={{ marginTop: 20 }}>
            <div className="section-heading compact">
              <div>
                <p className="universe-kicker">YOUR SUBMISSIONS</p>
                <h2>Previous reviews</h2>
              </div>
              <span>{myReviews.length}</span>
            </div>
            <div className="state-ranking-list">
              {myReviews.map((item) => (
                <article
                  className="state-ranking-row"
                  key={item.id}
                  style={{ gridTemplateColumns: "minmax(0,1fr)" }}
                >
                  <div className="feedback-item-head">
                    <b>
                      {"★".repeat(item.rating)}
                      {"☆".repeat(5 - item.rating)} · {item.title}
                    </b>
                    <span className="feedback-status-pill">{item.status.toUpperCase()}</span>
                  </div>
                  <small className="muted">
                    {item.category.replaceAll("_", " ").toUpperCase()} ·{" "}
                    {item.platform.toUpperCase()} ·{" "}
                    {new Date(item.created_at).toLocaleDateString("en-NG")}
                  </small>
                  <p className="muted" style={{ margin: "8px 0 0" }}>
                    {item.message}
                  </p>
                  {item.admin_note && (
                    <p className="feedback-admin-reply">
                      <strong>Team note:</strong> {item.admin_note}
                    </p>
                  )}
                </article>
              ))}
            </div>
          </section>
        )}
      </div>
    </main>
  );
}
