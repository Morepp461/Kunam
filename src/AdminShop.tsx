import {useCallback,useEffect,useState} from "react";
import {ArrowLeft,Check,RefreshCw,Save,X,ShoppingBag,Receipt,IdCard} from "lucide-react";
import {Link} from "react-router-dom";
import type {Session} from "@supabase/supabase-js";
import {supabase} from "./lib/supabase";
import "./premium-experience.css";
type Product={product_key:string;product_name:string;description:string;category:string;price_idr:number;is_listed:boolean;checkout_enabled:boolean;sort_order:number};
type Request={id:string;member_id:string;member_name:string|null;current_member_code:string;requested_member_id:string;status:string;created_at:string;reviewed_at:string|null;rejection_reason:string|null};
type Order={order_id:string;member_name:string|null;product_key:string;amount_idr:number;quantity:number;status:string;billing_mode:string|null;created_at:string;paid_at:string|null};
type PaymentSettings={provider:string;environment:string;is_configured:boolean;webhook_verified:boolean;recurring_enabled:boolean;updated_at:string};
const money=(v:number)=>"Rp "+Number(v||0).toLocaleString("id-ID");
export default function AdminShop({session}:{session:Session}){
 const [products,setProducts]=useState<Product[]>([]),[requests,setRequests]=useState<Request[]>([]),[orders,setOrders]=useState<Order[]>([]),[paymentSettings,setPaymentSettings]=useState<PaymentSettings|null>(null);
 const [loading,setLoading]=useState(true),[saving,setSaving]=useState<string|null>(null),[message,setMessage]=useState(""),[error,setError]=useState("");
 const load=useCallback(async()=>{if(!supabase)return;setLoading(true);setError("");const [p,r,o,s]=await Promise.all([
  supabase.rpc("admin_get_shop_catalog"),supabase.rpc("admin_list_premium_custom_id_requests"),supabase.rpc("admin_list_shop_orders"),supabase.rpc("admin_get_shop_payment_settings")
 ]);const e=[p.error,r.error,o.error,s.error].find(Boolean);if(e){setError(e.message);setLoading(false);return}
  setProducts(Array.isArray(p.data)?p.data as Product[]:[]);setRequests(Array.isArray(r.data)?r.data as Request[]:[]);setOrders(Array.isArray(o.data)?o.data as Order[]:[]);setPaymentSettings(s.data as PaymentSettings);setLoading(false);
 },[session.user.id]);
 useEffect(()=>{void load()},[load]);
 const patchProduct=(key:string,patch:Partial<Product>)=>setProducts(rows=>rows.map(row=>row.product_key===key?{...row,...patch}:row));
 const saveProduct=async(product:Product)=>{if(!supabase||saving)return;setSaving(product.product_key);setMessage("");setError("");const {error:saveError}=await supabase.rpc("admin_set_shop_catalog_item",{p_product_key:product.product_key,p_price_idr:Number(product.price_idr),p_is_listed:product.is_listed,p_checkout_enabled:product.checkout_enabled});setSaving(null);if(saveError){setError(saveError.message);return;}setMessage(product.product_name+" berhasil diperbarui.");await load();};
 const review=async(request:Request,approve:boolean)=>{if(!supabase||saving)return;setSaving(request.id);setMessage("");setError("");const {error:reviewError}=await supabase.rpc("admin_review_premium_custom_id",{p_request_id:request.id,p_approve:approve,p_rejection_reason:approve?null:"Ditolak oleh Admin."});setSaving(null);if(reviewError){setError(reviewError.message);return;}setMessage("Pengajuan "+request.requested_member_id+" "+(approve?"disetujui.":"ditolak."));await load();};
 return <section className="workspace admin-shop-page"><Link className="back-link" to="/admin/configuration"><ArrowLeft size={16}/> Configuration Center</Link>
  <header className="page-heading"><span className="section-eyebrow">ADMIN CONTROL · COMMERCE</span><h1 className="page-title">Shop & Premium Management</h1><p className="page-description">Kelola katalog, aktivasi checkout, order, dan pengajuan Custom Member ID. Aktivasi pembayaran hanya dilakukan setelah konfigurasi Midtrans terverifikasi.</p></header>
  {error&&<div className="workspace-card team-hq-error" role="alert">{error}</div>}{message&&<div className="workspace-card" role="status">{message}</div>}
  {loading?<div className="workspace-card">Memuat Shop administration...</div>:<>
   <section className="workspace-card premium-payment-config"><div><span className="section-eyebrow">PAYMENT GATE</span><h2>Midtrans merchant status</h2><p>Checkout hanya bisa diaktifkan setelah credential dan webhook diverifikasi.</p></div><div className="premium-payment-config-status"><span className={paymentSettings?.is_configured?"premium-admin-status approved":"premium-admin-status pending"}>{paymentSettings?.is_configured?"CREDENTIALS CONFIGURED":"CREDENTIALS PENDING"}</span><span className={paymentSettings?.webhook_verified?"premium-admin-status approved":"premium-admin-status pending"}>{paymentSettings?.webhook_verified?"WEBHOOK VERIFIED":"WEBHOOK PENDING"}</span><span className={paymentSettings?.recurring_enabled?"premium-admin-status approved":"premium-admin-status pending"}>{paymentSettings?.recurring_enabled?"RECURRING ENABLED":"RECURRING NOT ENABLED"}</span></div></section>
   <section className="premium-admin-section"><div className="premium-intel-section-title"><span><ShoppingBag size={18}/></span><div><span className="section-eyebrow">01 · PRODUCT CATALOG</span><h2>Produk dan harga</h2><p>Checkout tetap nonaktif sampai merchant dan webhook siap.</p></div></div>
    <div className="premium-admin-products">{products.map(product=><article className="workspace-card premium-admin-product" key={product.product_key}>
     <div><strong>{product.product_name}</strong><small>{product.product_key} · {product.category}</small></div>
     <label>Harga IDR<input type="number" min="1" step="1" value={product.price_idr} onChange={e=>patchProduct(product.product_key,{price_idr:Number(e.target.value)})}/></label>
     <label className="premium-admin-check"><input type="checkbox" checked={product.is_listed} onChange={e=>patchProduct(product.product_key,{is_listed:e.target.checked})}/> Tampilkan</label>
     <label className="premium-admin-check"><input type="checkbox" checked={product.checkout_enabled} onChange={e=>patchProduct(product.product_key,{checkout_enabled:e.target.checked})}/> Checkout aktif</label>
     <button className="economy-primary-button" disabled={saving===product.product_key||product.price_idr<1} onClick={()=>void saveProduct(product)}>{saving===product.product_key?"Menyimpan...":<><Save size={14}/> Simpan</>}</button>
    </article>)}</div>
   </section>
   <section className="premium-admin-section"><div className="premium-intel-section-title"><span><IdCard size={18}/></span><div><span className="section-eyebrow">02 · CUSTOM MEMBER ID</span><h2>Review pengajuan</h2><p>Satu pengajuan per pembelian Premium. Approval Admin wajib.</p></div></div>
    {requests.length===0?<p className="muted">Belum ada pengajuan Custom Member ID.</p>:<div className="premium-admin-list">{requests.map(request=><article className="workspace-card premium-admin-request" key={request.id}><div><strong>{request.requested_member_id}</strong><small>{request.member_name||request.member_id} · ID sekarang: {request.current_member_code}</small><small>{new Date(request.created_at).toLocaleString("id-ID")}</small></div><span className={"premium-admin-status "+request.status}>{request.status.toUpperCase()}</span>{request.status==="pending"&&<div className="premium-admin-actions"><button className="economy-primary-button" disabled={saving===request.id} onClick={()=>void review(request,true)}><Check size={14}/> Approve</button><button className="economy-secondary-button" disabled={saving===request.id} onClick={()=>void review(request,false)}><X size={14}/> Reject</button></div>}</article>)}</div>}
   </section>
   <section className="premium-admin-section"><div className="premium-intel-section-title"><span><Receipt size={18}/></span><div><span className="section-eyebrow">03 · ORDER MONITOR</span><h2>Order terakhir</h2></div><button className="economy-secondary-button" onClick={()=>void load()}><RefreshCw size={14}/> Refresh</button></div>
    {orders.length===0?<p className="muted">Belum ada transaksi Shop.</p>:<div className="premium-admin-list">{orders.slice(0,40).map(order=><article className="workspace-card premium-admin-order" key={order.order_id}><div><strong>{order.product_key}</strong><small>{order.member_name||"Member"} · {order.order_id}</small></div><strong>{money(order.amount_idr)}</strong><span className={"premium-admin-status "+order.status}>{order.status.toUpperCase()}</span></article>)}</div>}
   </section>
  </>}
 </section>;
}