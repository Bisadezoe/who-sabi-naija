import Link from "next/link";
import InstallAppControls from "@/components/InstallAppControls";

export const metadata = {
  title: "Install App (PWA & APK)",
  description: "Install Who Sabi Naija on Android, iPhone, or desktop as a PWA or Android APK.",
};

export default function InstallPage() {
  const apkUrl = process.env.NEXT_PUBLIC_APK_DOWNLOAD_URL || "";

  return (
    <main className="universe-shell quest-page">
      <div className="universe-main" style={{ maxWidth: 960, margin: "0 auto", width: "100%" }}>
        <header className="universe-topbar">
          <div>
            <p className="universe-kicker">WHO SABI NAIJA · MOBILE &amp; DESKTOP</p>
            <p className="universe-season">PWA &amp; ANDROID APK</p>
          </div>
          <div className="topbar-actions">
            <Link className="universe-secondary" href="/feedback">
              FEEDBACK
            </Link>
            <Link className="universe-secondary" href="/">
              ← HOME
            </Link>
          </div>
        </header>

        <section className="quest-hero" style={{ minHeight: 190 }}>
          <div className="quest-hero-copy">
            <p className="universe-kicker">PLAY ANYWHERE · FAST &amp; LIGHTWEIGHT</p>
            <h1>
              Get Who Sabi <span>Naija.</span>
            </h1>
            <p>
              Install directly from your browser as a Progressive Web App (PWA) or download the
              Android APK package.
            </p>
          </div>
        </section>

        <section style={{ marginTop: 20 }}>
          <InstallAppControls apkUrl={apkUrl} />
        </section>
      </div>
    </main>
  );
}
