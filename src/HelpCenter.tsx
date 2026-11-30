import { Link } from "react-router-dom";
import { ArrowUpRight, BookOpen, CircleHelp, Coins, Flag, LifeBuoy, Mail, MessageCircle, ShieldCheck } from "lucide-react";
import AdSenseUnit from "./AdSenseUnit";
import "./help-center.css";

const topics = [
  { icon: <ShieldCheck/>, title: "Akun dan akses", body: "CALERIS MASTERS menggunakan Discord untuk autentikasi. Setelah masuk, lengkapi profil dan ikuti proses Paddock Access apabila akun belum memiliki role kompetisi." },
  { icon: <Flag/>, title: "Divisi dan kompetisi", body: "Premio dan Zwei memiliki kalender, klasemen, serta hasil kompetisi masing-masing. Peraturan teknis dan ketentuan partisipasi tersedia di halaman Official Rules." },
  { icon: <Coins/>, title: "Wallet dan ekonomi", body: "Saldo, reward, pajak, valuasi, dan mekanisme transaksi dijelaskan pada Economy Guide. Riwayat saldo individual hanya tersedia setelah masuk ke akun." },
  { icon: <CircleHelp/>, title: "Quest dan reward", body: "Quest memiliki ketentuan dan periode klaim masing-masing. Reward hanya diberikan setelah penyelesaian diverifikasi oleh sistem. Quest Video dapat memiliki batas penayangan harian." },
  { icon: <LifeBuoy/>, title: "Melaporkan kendala", body: "Untuk bug, saran fitur, atau pertanyaan akun, masuk ke CALERIS MASTERS lalu buka Support Center. Jangan pernah mengirimkan password, token, atau API key." },
];

export default function HelpCenter() {
  return <main className="help-center-page">
    <header className="help-center-heading">
      <span className="section-eyebrow">CALERIS MASTERS · SUPPORT</span>
      <h1>Pusat Bantuan</h1>
      <p>Panduan awal untuk akun, kompetisi, ekonomi, quest, dan dukungan teknis CALERIS MASTERS.</p>
    </header>
    <section className="help-center-topics" aria-label="Topik bantuan">
      {topics.map((topic) => <article className="help-center-card" key={topic.title}>
        <span className="help-center-icon">{topic.icon}</span>
        <h2>{topic.title}</h2>
        <p>{topic.body}</p>
      </article>)}
    </section>
    <AdSenseUnit slot="3670145985" label="Help Center"/>
    <section className="help-center-links">
      <h2>Referensi dan dukungan</h2>
      <Link to="/rules"><BookOpen size={17}/> Baca Official Rules <ArrowUpRight size={14}/></Link>
      <Link to="/economy-guide"><Coins size={17}/> Buka Economy Guide <ArrowUpRight size={14}/></Link>
      <Link to="/support"><MessageCircle size={17}/> Masuk ke Support Center <ArrowUpRight size={14}/></Link>
      <a href="mailto:support@calerismasters.com"><Mail size={17}/> support@calerismasters.com <ArrowUpRight size={14}/></a>
    </section>
  </main>;
}
