type AccountCreatedEmailParams = {
  to: string;
  displayName: string;
  siteUrl: string;
};

type EmailSendResult = {
  sent: boolean;
  provider: "resend" | "none";
  reason?: string;
};

function escapeHtml(value: string): string {
  return value
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#39;");
}

export async function sendAccountCreatedEmail(
  params: AccountCreatedEmailParams
): Promise<EmailSendResult> {
  const apiKey = process.env.RESEND_API_KEY;
  if (!apiKey) {
    return { sent: false, provider: "none", reason: "RESEND_API_KEY is not configured" };
  }

  const from = process.env.EMAIL_FROM || "Who Sabi Naija <onboarding@resend.dev>";
  const siteUrl = params.siteUrl.replace(/\/$/, "");
  const safeName = escapeHtml(params.displayName);

  const html = `
    <div style="font-family:system-ui,-apple-system,Segoe UI,Roboto,sans-serif;max-width:560px;margin:0 auto;padding:24px;background:#07130f;color:#ebfff8;border-radius:14px;border:1px solid #1f5c47;">
      <p style="font-size:12px;letter-spacing:0.12em;color:#63f1c7;margin:0 0 8px;">WHO SABI NAIJA · ACCOUNT SECURITY</p>
      <h1 style="margin:0 0 12px;font-size:22px;color:#ffffff;">Welcome to the arena, ${safeName}!</h1>
      <p style="line-height:1.6;color:#c2ddd3;margin:0 0 16px;">
        Your Who Sabi Naija player account was just created. Confirm your email using the verification link sent by our authentication service, then sign in to sync your XP and climb the national leaderboard.
      </p>
      <div style="padding:14px 16px;background:#0c221b;border:1px solid #1f5c47;border-radius:10px;margin:0 0 18px;">
        <strong style="display:block;margin-bottom:6px;color:#8af5d8;">Security reminders</strong>
        <ul style="margin:0;padding-left:18px;color:#c2ddd3;line-height:1.6;font-size:14px;">
          <li>Never share your password or confirmation links with anyone.</li>
          <li>If you did not create this account, reset your password or contact our team immediately.</li>
          <li>Review our <a href="${siteUrl}/security" style="color:#63f1c7;">Security &amp; Privacy Policy</a> anytime.</li>
        </ul>
      </div>
      <a href="${siteUrl}/login" style="display:inline-block;padding:12px 20px;background:#49e9bd;color:#03251a;font-weight:700;text-decoration:none;border-radius:8px;">Sign in to Who Sabi Naija ↗</a>
      <p style="margin:20px 0 0;font-size:12px;color:#82a89a;">© 2026 Who Sabi Naija · Built for the culture.</p>
    </div>
  `.trim();

  const text = [
    `Welcome to Who Sabi Naija, ${params.displayName}!`,
    "",
    "Your player account was just created. Please confirm your email using the verification link sent by our authentication service, then sign in to sync your XP to the leaderboard.",
    "",
    `Sign in: ${siteUrl}/login`,
    `Security & Privacy Policy: ${siteUrl}/security`,
    "",
    "If you did not create this account, please ignore the verification link or contact support.",
  ].join("\n");

  const response = await fetch("https://api.resend.com/emails", {
    method: "POST",
    headers: {
      Authorization: `Bearer ${apiKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      from,
      to: [params.to],
      subject: `Welcome to Who Sabi Naija, ${params.displayName}!`,
      html,
      text,
    }),
  });

  if (!response.ok) {
    const errText = await response.text().catch(() => "Unknown Resend error");
    return { sent: false, provider: "resend", reason: `HTTP ${response.status}: ${errText}` };
  }

  const adminEmail = process.env.ADMIN_NOTIFICATION_EMAIL;
  if (adminEmail) {
    void fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${apiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        from,
        to: [adminEmail],
        subject: `[Who Sabi Naija] New player registered: ${params.displayName}`,
        text: `New player account created.\nPlayer: ${params.displayName}\nEmail: ${params.to}\nTime: ${new Date().toISOString()}`,
      }),
    }).catch(() => {
      // Non-blocking admin alert
    });
  }

  return { sent: true, provider: "resend" };
}
