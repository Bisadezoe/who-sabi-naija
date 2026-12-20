import Link from "next/link";
import AuthForm from "@/components/AuthForm";
import { NOTICES } from "@/lib/auth/messages";

export default async function Login({ searchParams }: { searchParams: Promise<{ error?: string }> }) {
  const { error } = await searchParams;
  const notice = error ? NOTICES[error] : undefined;
  return <main className="auth-shell"><Link className="brand" href="/">NAIJA<span>PLAY</span></Link>
    <section className="auth-card"><p className="eyebrow">WELCOME BACK</p><h1>Enter the game.</h1><p className="muted">Sign in to your NAIJA PLAY account.</p>
      <AuthForm mode="login" notice={notice} /><p className="switch">New to the playground? <Link href="/signup">Create an account</Link></p>
      <p className="switch">Just looking? <Link href="/demo">Try the demo ↗</Link></p>
    </section></main>;
}
