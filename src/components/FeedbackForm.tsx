"use client";
import { useEffect, useState } from "react";
import { submitAppFeedbackAction } from "@/app/actions/feedback";

const RATINGS = [
  { value: 1, label: "Needs work" },
  { value: 2, label: "Fair" },
  { value: 3, label: "Good" },
  { value: 4, label: "Great" },
  { value: 5, label: "Fire!" },
];

export default function FeedbackForm() {
  const [rating, setRating] = useState(5);
  const [platform, setPlatform] = useState<"web" | "pwa" | "apk">("web");
  const [messageLen, setMessageLen] = useState(0);

  useEffect(() => {
    if (typeof window === "undefined") return;
    const ua = navigator.userAgent || "";
    const isCapacitor =
      "Capacitor" in (window as unknown as Record<string, unknown>) ||
      ua.includes("Capacitor");
    const isStandalone =
      window.matchMedia?.("(display-mode: standalone)").matches ||
      Boolean((navigator as Navigator & { standalone?: boolean }).standalone);
    if (isCapacitor) setPlatform("apk");
    else if (isStandalone) setPlatform("pwa");
    else setPlatform("web");
  }, []);

  const currentLabel = RATINGS.find((r) => r.value === rating)?.label || "";

  return (
    <form action={submitAppFeedbackAction} className="quest-form feedback-form">
      <input type="hidden" name="platform" value={platform} />
      <input type="hidden" name="pagePath" value="/feedback" />

      <fieldset className="rating-fieldset">
        <legend>Overall rating</legend>
        <div className="star-row" role="radiogroup" aria-label="Star rating">
          {RATINGS.map((item) => {
            const active = item.value <= rating;
            return (
              <label
                key={item.value}
                className={`star-chip ${active ? "active" : ""}`}
                title={`${item.value} star${item.value > 1 ? "s" : ""} — ${item.label}`}
              >
                <input
                  type="radio"
                  name="rating"
                  value={item.value}
                  checked={rating === item.value}
                  onChange={() => setRating(item.value)}
                />
                <span aria-hidden="true">★</span>
                <small>{item.value}</small>
              </label>
            );
          })}
          <span className="rating-caption">{currentLabel}</span>
        </div>
      </fieldset>

      <div className="feedback-meta-row">
        <div>
          <label htmlFor="category">Feedback category</label>
          <select id="category" name="category" required defaultValue="general">
            <option value="general">General review</option>
            <option value="gameplay">Gameplay &amp; questions</option>
            <option value="ui_ux">Design &amp; usability</option>
            <option value="feature_request">Feature idea</option>
            <option value="performance">Speed &amp; loading</option>
            <option value="bug">Bug report</option>
          </select>
        </div>
        <div>
          <label htmlFor="platformDisplay">Detected app version</label>
          <input
            id="platformDisplay"
            type="text"
            readOnly
            value={
              platform === "apk"
                ? "Android APK"
                : platform === "pwa"
                ? "Installed PWA"
                : "Web browser"
            }
          />
        </div>
      </div>

      <div>
        <label htmlFor="title">Review headline (3–120 characters)</label>
        <input
          id="title"
          name="title"
          type="text"
          minLength={3}
          maxLength={120}
          required
          placeholder="e.g. Love the State Wars mode, add more Edo questions!"
        />
      </div>

      <div>
        <div className="feedback-label-line">
          <label htmlFor="message">Your review or feedback (10–2,000 characters)</label>
          <small>{messageLen} / 2000</small>
        </div>
        <textarea
          id="message"
          name="message"
          minLength={10}
          maxLength={2000}
          rows={6}
          required
          onChange={(e) => setMessageLen(e.target.value.length)}
          placeholder="Tell us what you enjoyed, anything confusing, or bugs you noticed while playing."
        />
      </div>

      <button className="universe-primary" type="submit">
        SUBMIT REVIEW ↗
      </button>
    </form>
  );
}
