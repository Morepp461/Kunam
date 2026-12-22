import { Link } from "react-router-dom";
import { ArrowUpRight, BookOpen, CircleHelp, LifeBuoy, ShieldCheck } from "lucide-react";
import AdSenseUnit from "./AdSenseUnit";
import "./user-guide.css";

const chapters = [
  {
    number: "01",
    title: "Masuk dan membuat akses paddock",
    intro: "Akun CALERIS MASTERS menggunakan Discord untuk autentikasi.",
    steps: [
      "Buka halaman utama lalu pilih Login with Discord.",
      "Masuk menggunakan akun Discord yang ingin dipakai untuk CALERIS MASTERS dan selesaikan persetujuan akses.",
      "Untuk akun baru, lengkapi formulir Paddock Access, termasuk identitas profil, preferensi role, dan persetujuan privasi.",
      "Pengajuan role Driver atau Team Owner akan menunggu pemeriksaan Admin. Akses fitur kompetisi mengikuti status persetujuan dan role yang aktif.",
    ],
  },
  {
    number: "02",
    title: "Memahami halaman dan navigasi",
    intro: "Menu dan halaman yang tersedia mengikuti status akun serta role karakter.",
    steps: [
      "Dashboard menjadi titik awal untuk ringkasan akun dan pintasan aktivitas.",
      "Gunakan menu sesuai role aktif. Beberapa area hanya tersedia untuk Driver, Team Owner, FIA, atau Admin.",
      "Caleris Hub menggabungkan Referral Program, Economy Guide, Support Center, dan About Us untuk anggota yang sudah memiliki akses.",
      "Halaman publik seperti About Us, Help Center, User Guide, Rules, dan informasi kompetisi dapat dibaca tanpa membuka dashboard anggota.",
    ],
  },
  {
    number: "03",
    title: "Driver dan Team Owner",
    intro: "Role menentukan ruang kerja dan aktivitas yang dapat dilakukan.",
    steps: [
      "Driver menggunakan Driver Panel untuk fitur karakter, latihan, pengembangan, kontrak, dan Driver Quest yang tersedia bagi akun tersebut.",
      "Team Owner menggunakan Team Panel untuk pengelolaan tim, roster, kontrak Driver, sponsorship, pengembangan, dan Team Owner Quest.",
      "Jika halaman menampilkan pesan akses tidak tersedia, periksa role aktif dan status Paddock Access sebelum menghubungi Support.",
      "Jangan membuat akun tambahan untuk melewati pembatasan role atau proses pemeriksaan.",
    ],
  },
  {
    number: "04",
    title: "Kompetisi, kalender, dan hasil",
    intro: "Informasi kompetisi resmi mengikuti data dan konfirmasi yang dikelola CALERIS.",
    steps: [
      "Gunakan halaman Global, Premio, dan Zwei untuk menjelajahi informasi kompetisi publik yang tersedia.",
      "Regulasi resmi kompetisi belum dipublikasikan. Periksa pengumuman resmi sebelum mengikuti event dan jangan menganggap ringkasan ini sebagai pengganti regulasi.",
      "Kalender dan hasil dapat berubah mengikuti pembaruan resmi. Gunakan status dan hasil yang ditampilkan pada platform sebagai referensi terbaru.",
      "Jika menemukan hasil yang tampak tidak sesuai, kirim laporan melalui Support Center dengan tautan halaman dan konteks yang relevan.",
    ],
  },
  {
    number: "05",
    title: "Quest dan reward",
    intro: "Quest melacak aktivitas yang memenuhi syarat dan menampilkan status penyelesaian.",
    steps: [
      "Buka Quest dari panel role yang sesuai untuk melihat Daily Quest dan Period Quest.",
      "Progress dihitung berdasarkan aktivitas yang tercatat dan diverifikasi oleh sistem, bukan hanya karena halaman dibuka.",
      "Jika Quest telah selesai, gunakan tombol Klaim Reward yang tersedia. Status pembayaran ditampilkan pada kartu Quest.",
      "Jika klaim tertunda, baca pesan status pada halaman Quest dan ikuti petunjuk yang ditampilkan sebelum mencoba kembali.",
    ],
  },
  {
    number: "06",
    title: "Wallet dan Economy Guide",
    intro: "Economy Guide menjelaskan sistem ekonomi virtual CALERIS MASTERS.",
    steps: [
      "Semua nominal ekonomi dalam game menggunakan Euro (€).",
      "Economy Guide menjelaskan wallet, reward kompetisi, biaya operasional, pajak, valuasi tim, gaji, dan mekanisme ekonomi lain yang dipublikasikan.",
      "Data saldo dan riwayat transaksi individual bersifat pribadi dan hanya tersedia melalui halaman akun yang berwenang.",
      "Jika ada perbedaan saldo atau transaksi, jangan mengirimkan kredensial. Laporkan detail transaksi melalui Support Center.",
    ],
  },
  {
    number: "07",
    title: "Keamanan akun dan dukungan",
    intro: "Lindungi akun dan informasi yang digunakan untuk mengakses platform.",
    steps: [
      "Jangan membagikan password Discord, kode autentikasi, token, API key, atau tautan pemulihan kepada siapa pun.",
      "Gunakan hanya tautan resmi CALERIS MASTERS dan Discord komunitas yang ditampilkan pada platform.",
      "Untuk bug, kendala akun, data yang tidak sesuai, atau pertanyaan penggunaan, buka Help Center dan lanjutkan ke Support Center atau email resmi.",
      "Saat melapor, sertakan halaman yang bermasalah, waktu kejadian, perangkat/browser, dan langkah yang memunculkan kendala. Jangan sertakan rahasia akun.",
    ],
  },
];

const faqs = [
  {
    question: "Saya berhasil login Discord, tetapi belum bisa membuka fitur anggota. Kenapa?",
    answer: "Akun baru perlu menyelesaikan Paddock Access dan menunggu pemeriksaan role jika pengajuan masih berstatus pending. Hak akses fitur mengikuti status akun dan role yang telah aktif.",
  },
  {
    question: "Mengapa menu Driver Panel atau Team Panel tidak muncul?",
    answer: "Menu mengikuti role karakter yang aktif. Driver dan Team Owner memiliki ruang kerja berbeda. Jika role seharusnya sudah aktif tetapi menu belum muncul, muat ulang halaman lalu hubungi Support.",
  },
  {
    question: "Mengapa progress Quest belum bertambah?",
    answer: "Progress berasal dari aktivitas yang tercatat dan memenuhi syarat pada sistem. Periksa deskripsi Quest, pastikan aktivitas dilakukan pada halaman atau periode yang benar, lalu gunakan Refresh.",
  },
  {
    question: "Quest selesai, tetapi reward belum masuk wallet. Apa yang harus dilakukan?",
    answer: "Periksa status klaim pada kartu Quest. Jika statusnya pending, baca alasan yang ditampilkan dan gunakan tindakan klaim ulang hanya jika tersedia. Jika status tetap tidak berubah, kirim laporan ke Support dengan nama Quest dan waktu klaim.",
  },
  {
    question: "Di mana saya bisa melihat aturan kompetisi dan informasi ekonomi?",
    answer: "Regulasi resmi kompetisi belum dipublikasikan. Pantau pengumuman resmi sebelum mengikuti event. Economy Guide menjelaskan sistem ekonomi virtual CALERIS MASTERS.",
  },
  {
    question: "Informasi apa yang harus disertakan saat melaporkan bug?",
    answer: "Sertakan URL halaman, waktu kejadian, perangkat dan browser, langkah yang dilakukan, serta tangkapan layar jika aman. Jangan pernah menyertakan password, token, kode autentikasi, atau API key.",
  },
];

export default function UserGuide({ adsEnabled = true }: { adsEnabled?: boolean }) {
  return (
    <main className="user-guide-page">
      <header className="user-guide-hero">
        <span className="section-eyebrow">CALERIS MASTERS · KNOWLEDGE BASE</span>
        <h1>Panduan Penggunaan</h1>
        <p>Panduan praktis untuk memulai, memahami fitur anggota, menyelesaikan Quest, dan mendapatkan bantuan saat dibutuhkan.</p>
        <div className="user-guide-hero-links">
          <a href="#guide-chapters"><BookOpen size={16}/> Mulai membaca</a>
          <a href="#guide-faq"><CircleHelp size={16}/> Pertanyaan umum</a>
        </div>
      </header>

      <section className="user-guide-chapters" id="guide-chapters" aria-label="Bab panduan">
        {chapters.map((chapter) => (
          <article className="user-guide-chapter" key={chapter.number}>
            <span className="user-guide-chapter-number">{chapter.number}</span>
            <div>
              <h2>{chapter.title}</h2>
              <p>{chapter.intro}</p>
              <ol>{chapter.steps.map((step) => <li key={step}>{step}</li>)}</ol>
            </div>
          </article>
        ))}
      </section>

      {adsEnabled && <AdSenseUnit slot="1235555430" label="User Guide" isAuthenticated={!adsEnabled}/>}

      <section className="user-guide-faq" id="guide-faq">
        <header><span className="section-eyebrow">HELP DESK · FAQ</span><h2>Pertanyaan yang sering diajukan</h2><p>Jawaban singkat untuk kendala penggunaan yang umum.</p></header>
        <div className="user-guide-faq-list">
          {faqs.map((faq) => <details key={faq.question}><summary>{faq.question}</summary><p>{faq.answer}</p></details>)}
        </div>
      </section>

      <section className="user-guide-support">
        <div><span className="section-eyebrow">MASIH MEMBUTUHKAN BANTUAN?</span><h2>Tim support siap menerima laporan.</h2><p>Sertakan informasi yang cukup agar tim dapat memahami kendala tanpa meminta rahasia akun.</p></div>
        <div className="user-guide-support-links">
          <Link to="/help-center"><LifeBuoy size={17}/> Help Center</Link>
          <a href="mailto:support@calerismasters.com"><ShieldCheck size={17}/> Email Support <ArrowUpRight size={15}/></a>
        </div>
      </section>
    </main>
  );
}
