import Link from "next/link";
import NaijaQuiz from "@/components/NaijaQuiz";
export default function WhoSabiNaijaPage() {
  return <main className="shell game-shell"><nav className="nav"><Link className="brand" href="/">WHO SABI <span>NAIJA</span></Link><Link className="text-button" href="/dashboard">← Dashboard</Link></nav><NaijaQuiz /><footer><span>© 2026 WHO SABI NAIJA</span><span className="footer-links"><Link href="/feedback">Send Review</Link><Link href="/install">Get App</Link></span></footer></main>;
}
