import Link from "next/link";
import AuthForm from "@/components/AuthForm";

export default function ForgotPassword() {
  return <main className="auth-shell"><Link className="brand" href="/">NAIJA<span>PLAY</span></Link>
    <section className="auth-card"><p className="eyebrow">ACCOUNT RECOVERY</p><h1>Reset password.</h1><p className="muted">Enter your email and we will send you a reset link.</p>
      <AuthForm mode="forgot" /><p className="switch">Remembered it? <Link href="/login">Back to sign in</Link></p>
    </section></main>;
}
