import Link from "next/link";
import AuthForm from "@/components/AuthForm";
export default function Signup() {
  return <main className="auth-shell"><Link className="brand" href="/">NAIJA<span>PLAY</span></Link>
    <section className="auth-card"><p className="eyebrow">CLAIM YOUR PLAYER TAG</p><h1>Join the playground.</h1><p className="muted">Create your account and get ready to represent.</p>
      <AuthForm mode="signup" /><p className="switch">Already registered? <Link href="/login">Sign in</Link></p>
      <p className="switch">Just looking? <Link href="/demo">Try the demo ↗</Link></p>
    </section></main>;
}
