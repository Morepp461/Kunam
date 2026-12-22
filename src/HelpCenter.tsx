import { Link } from "react-router-dom";
import { ArrowUpRight, BookOpen, LifeBuoy, Mail, ShieldCheck, CircleHelp, Flag, Wallet, Users } from "lucide-react";
import AdSenseUnit from "./AdSenseUnit";
import "./help-center.css";

const helpTopics = [
  {
    title: "Akun, login, dan Paddock Access",
    description: "CALERIS MASTERS menggunakan Discord untuk autentikasi. Login berhasil tidak otomatis mengaktifkan seluruh fitur. Akun baru perlu menyelesaikan Paddock Access dan menunggu pemeriksaan role jika proses persetujuan diperlukan.",
    steps: ["Gunakan akun Discord milik sendiri dan selesaikan proses login.", "Lengkapi informasi yang diminta pada Paddock Access dengan data yang benar.", "Periksa status pengajuan dan pastikan role yang disetujui sesuai dengan fitur yang ingin digunakan."],
  },
  {
    title: "Role dan akses fitur",
    description: "Driver, Team Owner, FIA, dan Admin memiliki ruang kerja serta hak akses yang berbeda. Menu yang tidak muncul biasanya berkaitan dengan role aktif, status akun, atau akses yang belum diberikan.",
    steps: ["Pastikan Paddock Access telah selesai.", "Periksa role aktif pada akun.", "Jangan mencoba melewati pembatasan akses dengan membuat akun tambahan. Hubungi support jika akses yang seharusnya tersedia belum muncul."],
  },
  {
    title: "Kompetisi, kalender, dan hasil",
    description: "Informasi kompetisi mengikuti kalender dan data resmi yang dikelola oleh CALERIS MASTERS. Jadwal, standings, dan hasil dapat berubah ketika ada konfirmasi, koreksi, atau keputusan resmi.",
    steps: ["Baca Official Rules sebelum mengikuti kompetisi.", "Gunakan halaman kompetisi untuk melihat informasi publik yang telah diterbitkan.", "Laporkan perbedaan data melalui support dengan URL halaman dan konteks yang jelas."],
  },
  {
    title: "Quest, reward, dan wallet",
    description: "Quest mencatat aktivitas yang memenuhi syarat. Progress tidak bertambah hanya karena halaman dibuka. Reward reguler perlu diklaim melalui tindakan yang tersedia dan pembayaran mengikuti status yang ditampilkan sistem.",
    steps: ["Baca deskripsi dan periode Quest sebelum melakukan aktivitas.", "Periksa progress serta status klaim pada kartu Quest.", "Jika klaim tertunda atau gagal, simpan nama Quest, waktu kejadian, dan pesan status untuk laporan."],
  },
  {
    title: "Tim, kontrak, dan aktivitas Driver",
    description: "Fitur kontrak dan pengelolaan tim mengikuti role serta status yang berlaku. Informasi kontrak, roster, dan aktivitas yang bersifat privat hanya tersedia bagi akun dengan izin yang sesuai.",
    steps: ["Pastikan kamu berada pada role yang tepat.", "Gunakan alur resmi pada panel terkait untuk pengajuan atau pengelolaan kontrak.", "Jangan membagikan tangkapan layar yang memuat saldo, data pribadi, atau informasi privat tanpa menyamarkannya."],
  },
  {
    title: "Keamanan dan pelaporan masalah",
    description: "Tim support membutuhkan informasi teknis yang cukup untuk mereproduksi kendala, tetapi tidak pernah membutuhkan password, token, API key, atau kode autentikasi.",
    steps: ["Catat URL halaman, waktu kejadian, perangkat, dan browser.", "Jelaskan langkah yang dilakukan sebelum kendala muncul.", "Lampirkan tangkapan layar yang aman dan hapus informasi sensitif terlebih dahulu."],
  },
];

const faqs = [
  ["Saya berhasil login Discord, tetapi fitur anggota belum terbuka. Mengapa?", "Login hanya memverifikasi identitas akun. Selesaikan Paddock Access dan tunggu pemeriksaan role jika pengajuan masih pending."],
  ["Mengapa Driver Panel, Team Panel, atau FIA Control tidak muncul?", "Navigasi mengikuti role dan izin akun. Jika role sudah aktif tetapi panel belum tersedia, muat ulang halaman lalu hubungi support dengan URL dan waktu kejadian."],
  ["Mengapa progress Quest tidak bertambah?", "Progress dihitung dari aktivitas yang tercatat dan memenuhi syarat Quest. Periksa target, periode, dan halaman aktivitas yang diminta."],
  ["Reward Quest belum masuk ke wallet. Apa yang harus dilakukan?", "Periksa status klaim pada kartu Quest. Jika pending atau gagal, jangan mengulang tindakan di luar tombol yang tersedia. Laporkan nama Quest, waktu klaim, dan pesan status."],
  ["Di mana saya membaca aturan kompetisi?", "Buka halaman Official Rules dan regulasi event yang berlaku. Informasi di halaman ringkasan tidak menggantikan ketentuan resmi."],
  ["Informasi apa yang harus disertakan saat melapor?", "Sertakan URL, waktu kejadian, jenis perangkat, browser, langkah reproduksi, dan tangkapan layar yang sudah disamarkan. Jangan kirim kredensial."],
];

export default function HelpCenter({ adsEnabled = true }: { adsEnabled?: boolean }) {
  return (
    <main className="help-center-page">
      <header className="help-center-heading">
        <span className="section-eyebrow">CALERIS MASTERS · SUPPORT</span>
        <h1>Pusat Bantuan</h1>
        <p>Pusat referensi penggunaan CALERIS MASTERS: akun dan Paddock Access, role, kompetisi, Quest, wallet, kontrak, serta cara melaporkan kendala dengan aman.</p>
      </header>

      <section className="help-center-links" aria-label="Pusat referensi">
        <h2>Referensi utama</h2>
        <Link to="/user-guide"><BookOpen size={18}/> Panduan Penggunaan <ArrowUpRight size={15}/></Link>
        <Link to="/rules"><Flag size={18}/> Official Rules <ArrowUpRight size={15}/></Link>
        <Link to="/economy-guide"><Wallet size={18}/> Economy Guide <ArrowUpRight size={15}/></Link>
        <a href="mailto:support@calerismasters.com"><Mail size={18}/> support@calerismasters.com <ArrowUpRight size={15}/></a>
        <p className="help-center-support-note"><LifeBuoy size={16}/> Untuk kendala akun atau data pribadi, hubungi tim support dari alamat email yang terhubung dengan akun. Jangan kirim password, token, kode autentikasi, atau API key.</p>
      </section>

      <section className="help-center-topics" aria-label="Panduan penyelesaian kendala">
        <header><span className="section-eyebrow">SUPPORT KNOWLEDGE BASE</span><h2>Panduan berdasarkan topik</h2><p>Ikuti pemeriksaan dasar berikut sebelum mengirim laporan agar kendala dapat ditangani dengan konteks yang cukup.</p></header>
        <div className="help-center-topic-grid">
          {helpTopics.map((topic) => <article key={topic.title}>
            <h3>{topic.title}</h3><p>{topic.description}</p>
            <ol>{topic.steps.map(step => <li key={step}>{step}</li>)}</ol>
          </article>)}
        </div>
      </section>

      {adsEnabled && <AdSenseUnit slot="1235555430" label="Help Center" isAuthenticated={!adsEnabled}/>}

      <section className="help-center-faq" aria-label="Pertanyaan umum">
        <header><span className="section-eyebrow">QUICK ANSWERS</span><h2>Pertanyaan yang sering diajukan</h2></header>
        <div>{faqs.map(([question, answer]) => <details key={question}><summary><CircleHelp size={16}/>{question}</summary><p>{answer}</p></details>)}</div>
      </section>

      <section className="help-center-contact">
        <ShieldCheck size={22}/><div><h2>Hubungi tim support</h2><p>Untuk laporan yang memerlukan pemeriksaan akun, kirim email dari alamat yang terhubung dengan akun ke <a href="mailto:support@calerismasters.com">support@calerismasters.com</a>. Sertakan informasi teknis yang relevan, bukan rahasia akun.</p></div>
        <Users size={20}/>
      </section>
    </main>
  );
}
