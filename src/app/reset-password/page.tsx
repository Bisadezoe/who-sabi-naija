import Link from "next/link";
import AuthForm from "@/components/AuthForm";

// Middleware guarantees a session here (created by the emailed recovery link).
export default function ResetPassword() {
  return <main className="auth-shell"><Link className="brand" href="/">NAIJA<span>PLAY</span></Link>
    <section className="auth-card"><p className="eyebrow">ACCOUNT RECOVERY</p><h1>Choose a new password.</h1><p className="muted">Pick something you have not used before.</p>
      <AuthForm mode="reset" />
    </section></main>;
}
