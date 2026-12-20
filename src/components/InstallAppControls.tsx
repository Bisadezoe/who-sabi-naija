"use client";
import { useEffect, useState } from "react";

interface BeforeInstallPromptEvent extends Event {
  prompt: () => Promise<void>;
  userChoice: Promise<{ outcome: "accepted" | "dismissed" }>;
}

export default function InstallAppControls({ apkUrl }: { apkUrl: string }) {
  const [deferredPrompt, setDeferredPrompt] = useState<BeforeInstallPromptEvent | null>(null);
  const [installed, setInstalled] = useState(false);
  const [status, setStatus] = useState("");

  useEffect(() => {
    if (typeof window === "undefined") return;
    if (window.matchMedia?.("(display-mode: standalone)").matches) {
      setInstalled(true);
    }

    const onBeforeInstall = (event: Event) => {
      event.preventDefault();
      setDeferredPrompt(event as BeforeInstallPromptEvent);
    };
    const onInstalled = () => {
      setInstalled(true);
      setDeferredPrompt(null);
      setStatus("Who Sabi Naija has been installed on your device.");
    };

    window.addEventListener("beforeinstallprompt", onBeforeInstall);
    window.addEventListener("appinstalled", onInstalled);
    return () => {
      window.removeEventListener("beforeinstallprompt", onBeforeInstall);
      window.removeEventListener("appinstalled", onInstalled);
    };
  }, []);

  const handleInstall = async () => {
    if (!deferredPrompt) return;
    await deferredPrompt.prompt();
    const choice = await deferredPrompt.userChoice;
    if (choice.outcome === "accepted") {
      setStatus("Installing Who Sabi Naija...");
    }
    setDeferredPrompt(null);
  };

  return (
    <div className="install-grid">
      <article className="panel quest-inventory-panel">
        <p className="universe-kicker">RECOMMENDED · ALL DEVICES</p>
        <h2>Install as PWA</h2>
        <p className="muted">
          Works on Android, iPhone, iPad, and desktop with full-screen gameplay, home-screen icon,
          and instant updates — no app store wait.
        </p>

        {installed ? (
          <p className="progress-notice success">App is already installed on this device.</p>
        ) : deferredPrompt ? (
          <button className="universe-primary" type="button" onClick={handleInstall}>
            INSTALL WHO SABI NAIJA ↗
          </button>
        ) : (
          <ul className="install-steps">
            <li>
              <strong>Android (Chrome / Edge):</strong> Tap menu (⋮) →{" "}
              <em>Install app</em> or <em>Add to Home screen</em>.
            </li>
            <li>
              <strong>iPhone / iPad (Safari):</strong> Tap Share →{" "}
              <em>Add to Home Screen</em>.
            </li>
            <li>
              <strong>Desktop (Chrome / Edge):</strong> Click the install icon in the address bar.
            </li>
          </ul>
        )}
        {status && <p className="progress-notice success">{status}</p>}
      </article>

      <article className="panel quest-inventory-panel">
        <p className="universe-kicker">ANDROID PACKAGE</p>
        <h2>Download APK</h2>
        <p className="muted">
          Prefer a standalone Android APK? It wraps the live Who Sabi Naija web app with a native
          launcher icon and offline retry screen.
        </p>
        {apkUrl ? (
          <>
            <a className="universe-primary" href={apkUrl} target="_blank" rel="noreferrer">
              DOWNLOAD ANDROID APK ↗
            </a>
            <p className="muted" style={{ marginTop: 12, fontSize: ".8rem" }}>
              On Android, allow installing from your browser/files app if prompted.
            </p>
          </>
        ) : (
          <div className="install-steps">
            <p className="muted">
              No public APK download link is configured yet. Build one from GitHub Actions:
            </p>
            <ol>
              <li>Open the repo&apos;s <strong>Actions → Build Android APK</strong> workflow.</li>
              <li>Enter your live <code>https://</code> site URL and run the workflow.</li>
              <li>Download <code>who-sabi-naija-android-apk</code> and host it (or upload to GitHub Releases).</li>
              <li>Set <code>NEXT_PUBLIC_APK_DOWNLOAD_URL</code> in your host to enable the button here.</li>
            </ol>
          </div>
        )}
      </article>
    </div>
  );
}
