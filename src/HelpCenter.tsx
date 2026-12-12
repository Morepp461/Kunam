import { Link } from "react-router-dom";
import { ArrowUpRight, BookOpen, LifeBuoy, Mail } from "lucide-react";
import "./help-center.css";

export default function HelpCenter() {
  return (
    <main className="help-center-page">
      <header className="help-center-heading">
        <span className="section-eyebrow">CALERIS MASTERS · SUPPORT</span>
        <h1>Pusat Bantuan</h1>
        <p>Temukan panduan lengkap penggunaan CALERIS MASTERS, jawaban pertanyaan umum, dan langkah awal untuk menyelesaikan kendala.</p>
      </header>
      <section className="help-center-links" aria-label="Pusat referensi">
        <h2>Butuh bantuan?</h2>
        <Link to="/user-guide"><BookOpen size={18}/> Buka Panduan Penggunaan <ArrowUpRight size={15}/></Link>
        <Link to="/rules"><BookOpen size={18}/> Baca Official Rules <ArrowUpRight size={15}/></Link>
        <a href="mailto:support@calerismasters.com"><Mail size={18}/> support@calerismasters.com <ArrowUpRight size={15}/></a>
        <p className="help-center-support-note"><LifeBuoy size={16}/> Untuk kendala akun atau data pribadi, hubungi tim support dari alamat email yang terhubung dengan akun. Jangan kirim password, token, atau API key.</p>
      </section>
    </main>
  );
}
