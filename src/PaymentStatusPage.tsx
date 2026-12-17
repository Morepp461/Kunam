import {ArrowLeft,CheckCircle2,CircleAlert,Clock3,ShieldCheck,ShoppingBag} from "lucide-react";
import {Link,useSearchParams} from "react-router-dom";
import "./payment-status.css";

type PaymentStatusPageProps={status:"success"|"failed"};

export default function PaymentStatusPage({status}:PaymentStatusPageProps){
 const [params]=useSearchParams();
 const orderId=params.get("order_id");
 const isSuccess=status==="success";
 return <main className="payment-status-page">
  <section className="payment-status-card" aria-labelledby="payment-status-title">
   <div className={"payment-status-icon "+(isSuccess?"is-success":"is-failed")}>
    {isSuccess?<CheckCircle2 size={34}/>:<CircleAlert size={34}/>}
   </div>
   <span className="payment-status-eyebrow">CALERIS MASTERS · SECURE CHECKOUT</span>
   <h1 id="payment-status-title">{isSuccess?"Pembayaran diterima":"Pembayaran belum berhasil"}</h1>
   <p className="payment-status-lead">{isSuccess
    ?"Kamu telah kembali dari halaman pembayaran. CALERIS sedang menunggu konfirmasi resmi dari Midtrans."
    :"Transaksi belum tercatat sebagai pembayaran berhasil. Kamu bisa kembali ke Store untuk memeriksa atau mencoba lagi."}</p>
   {orderId&&<div className="payment-status-order"><span>ORDER ID</span><strong>{orderId}</strong></div>}
   <div className="payment-status-notice">
    {isSuccess?<><Clock3 size={18}/><p><strong>Verifikasi sedang berlangsung.</strong> Premium atau item Store hanya akan diberikan setelah server menerima dan memvalidasi notifikasi pembayaran Midtrans. Jangan melakukan pembayaran ulang jika status masih diproses.</p></>
     :<><ShieldCheck size={18}/><p><strong>Tidak ada item yang diberikan.</strong> Jika saldo terpotong tetapi transaksi belum berhasil, simpan Order ID dan hubungi Support CALERIS.</p></>}
   </div>
   <div className="payment-status-actions">
    <Link className="action primary" to="/shop"><ShoppingBag size={16}/> Kembali ke Store</Link>
    <Link className="payment-status-back" to="/dashboard"><ArrowLeft size={15}/> Dashboard</Link>
   </div>
   <p className="payment-status-footnote">Status pada halaman ini bukan bukti pelunasan. Catatan transaksi dan notifikasi server Midtrans tetap menjadi sumber kebenaran.</p>
  </section>
 </main>;
}
