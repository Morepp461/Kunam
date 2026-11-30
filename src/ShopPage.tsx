import {useCallback,useEffect,useState} from "react";
import {ArrowLeft,ShoppingBag,Lock,CheckCircle2,RefreshCw,Crown,Zap,Wallet,Users,ShieldCheck,Minus,Plus} from "lucide-react";
import {Link} from "react-router-dom";
import type {Session} from "@supabase/supabase-js";
import {supabase} from "./lib/supabase";
import "./team-hq.css";
import "./premium-experience.css";
type Capacity={base_limit:number;factory_bonus:number;shop_bonus:number;active_projects:number;max_projects:number;shop_item_owned:boolean};
type ShopStatus={item_name:string;price_idr:number;currency:string;payment_provider:string;is_active:boolean};
type Product={product_key:string;product_name:string;description:string;category:string;price_idr:number;checkout_enabled:boolean;fulfillment:Record<string,unknown>};
type InventorySummary={product_key:string;owned:number;unused:number;used:number};
type PremiumStatus={is_active:boolean;ends_at:string|null;billing_mode:string|null;custom_id_request_available:boolean};
const rupiah=(value:number)=>"Rp "+Number(value||0).toLocaleString("id-ID",{maximumFractionDigits:0});
const categoryLabel:Record<string,string>={premium:"PREMIUM MEMBERSHIP",multiplier:"GAMEPLAY BOOSTER",personal_cash:"PERSONAL WALLET",team_cash:"TEAM WALLET",bundle:"EXCLUSIVE BUNDLE"};
const icons:Record<string,typeof Crown>={premium:Crown,multiplier:Zap,personal_cash:Wallet,team_cash:Users,bundle:ShieldCheck};
export default function ShopPage({session}:{session:Session}){
 const [products,setProducts]=useState<Product[]>([]),[capacity,setCapacity]=useState<Capacity|null>(null),[shopStatus,setShopStatus]=useState<ShopStatus|null>(null);
 const [teamId,setTeamId]=useState<string|null>(null),[isOwner,setIsOwner]=useState(false),[loading,setLoading]=useState(true),[saving,setSaving]=useState(false),[error,setError]=useState(""),[notice,setNotice]=useState("");
 const [inventory,setInventory]=useState<InventorySummary[]>([]),[premiumStatus,setPremiumStatus]=useState<PremiumStatus|null>(null),[quantities,setQuantities]=useState<Record<string,number>>({}),[billingMode,setBillingMode]=useState<"manual"|"auto">("manual");
 const paymentReturn=typeof window!=="undefined"&&new URLSearchParams(window.location.search).get("payment")==="processing";
 const load=useCallback(async()=>{
  if(!supabase){setError("Supabase belum terhubung.");setLoading(false);return}
  setLoading(true);setError("");
  const [{data:catalog,error:catalogError},{data:status,error:statusError},{data:profile,error:profileError},{data:inventoryData,error:inventoryError},{data:premiumData,error:premiumError}]=await Promise.all([
   supabase.rpc("caleris_shop_catalog_public"),supabase.rpc("caleris_midtrans_shop_item_status"),
   supabase.from("profiles").select("member_id").eq("user_id",session.user.id).maybeSingle(),
   supabase.rpc("caleris_shop_my_inventory"),supabase.rpc("caleris_premium_my_status")
  ]);
  if(catalogError||statusError||profileError||inventoryError||premiumError){setError(catalogError?.message||statusError?.message||profileError?.message||inventoryError?.message||premiumError?.message||"Katalog Shop gagal dimuat.");setLoading(false);return}
  setProducts(Array.isArray(catalog)?catalog as Product[]:[]);setShopStatus(status as ShopStatus);setInventory(Array.isArray(inventoryData)?inventoryData as InventorySummary[]:[]);setPremiumStatus(premiumData as PremiumStatus);
  if(profile?.member_id){
   const {data:member,error:memberError}=await supabase.from("members").select("role,team_id").eq("id",profile.member_id).maybeSingle();
   if(memberError){setError(memberError.message);setLoading(false);return}
   const owner=member?.role==="Owner",currentTeamId=member?.team_id??null;setIsOwner(owner);setTeamId(currentTeamId);
   if(currentTeamId){const {data,error:capacityError}=await supabase.rpc("member_get_team_hq_project_capacity");if(capacityError){setError(capacityError.message);setLoading(false);return}setCapacity(data as Capacity)}else setCapacity(null);
  }else{setIsOwner(false);setTeamId(null);setCapacity(null)}
  setLoading(false);
 },[session.user.id]);
 useEffect(()=>{void load()},[load]);
 useEffect(()=>{if(paymentReturn)setNotice("Pembayaran sedang diverifikasi oleh server Midtrans. Hak akses hanya diberikan setelah notifikasi pembayaran valid diterima.")},[paymentReturn]);
 const purchase=async(product:Product)=>{if(!supabase||saving)return;const quantity=product.category==="multiplier"?Math.max(1,Math.min(20,quantities[product.product_key]||1)):1;if(product.category==="team_cash"&&(!isOwner||!teamId)){setError("Team Cash hanya dapat dibeli oleh Owner untuk tim miliknya.");return;}if(product.category==="premium"&&billingMode==="auto"){setError("Auto-renew akan dibuka setelah recurring Midtrans dikonfigurasi dan diverifikasi.");return;}setSaving(true);setError("");setNotice("");const {data,error:checkoutError}=await supabase.functions.invoke("caleris-shop",{body:{action:"create_order",product_key:product.product_key,quantity,team_id:product.category==="team_cash"?teamId:null,billing_mode:product.category==="premium"?billingMode:null,request_key:crypto.randomUUID()}});setSaving(false);if(checkoutError||data?.error){setError(data?.error||checkoutError?.message||"Checkout gagal dibuat.");return;}if(typeof data?.redirect_url==="string"&&data.redirect_url.startsWith("https://")){window.location.assign(data.redirect_url);return;}setNotice(data?.status==="paid"?"Order sudah dibayar dan sedang disinkronkan.":"Checkout belum dapat dibuka. Periksa status konfigurasi pembayaran.");};
 const purchaseHqSlot=async()=>{if(!supabase||saving||!teamId)return;setSaving(true);setError("");const {data,error}=await supabase.functions.invoke("midtrans-hq-shop",{body:{action:"create_order",team_id:teamId,request_key:crypto.randomUUID()}});setSaving(false);if(error||data?.error){setError(data?.error||error?.message||"Checkout HQ gagal dibuat.");return;}if(typeof data?.redirect_url==="string"&&data.redirect_url.startsWith("https://"))window.location.assign(data.redirect_url);else setNotice("Order HQ sedang diproses.");};
 const itemOwned=Boolean(capacity?.shop_item_owned),itemActive=Boolean(shopStatus?.is_active),itemPrice=shopStatus?.price_idr??29900;
 return <section className="workspace development-shop-page premium-shop-page">
  <Link className="back-link" to="/dashboard"><ArrowLeft size={16}/> Dashboard</Link>
  <header className="page-heading"><span className="section-eyebrow">CALERIS PAID ITEMS</span><h1 className="page-title">Shop</h1><p className="page-description">Upgrade pengalaman CALERIS, percepat pengembangan, dan kelola saldo game. Semua harga dan pembayaran Rupiah ditampilkan transparan sebelum checkout diaktifkan.</p><Link className="action" to="/caleris-intelligence">CALERIS Intelligence</Link></header>
  {premiumStatus?.is_active&&<div className="premium-intel-meta"><span>PREMIUM ACTIVE</span><span>Berlaku sampai {premiumStatus.ends_at?new Date(premiumStatus.ends_at).toLocaleString("id-ID",{dateStyle:"medium",timeStyle:"short"}):"—"}</span><span>{premiumStatus.custom_id_request_available?"Custom ID request tersedia":"Custom ID request sudah digunakan"}</span></div>}
  {inventory.length>0&&<section className="workspace-card premium-inventory-summary"><span className="section-eyebrow">MY SHOP INVENTORY</span><div className="premium-inventory-grid">{inventory.map(item=><div key={item.product_key}><strong>{item.unused}</strong><span>{item.product_key.replaceAll("_"," ")}</span><small>{item.used} used · {item.owned} total</small></div>)}</div></section>}
  {error&&<p className="team-hq-error" role="alert">{error}</p>}{notice&&<p className="team-hq-notice" role="status">{notice}</p>}
  {loading?<section className="workspace-card shop-upcoming-card">Memuat katalog Shop...</section>:<>
   <section className="premium-shop-grid">{products.map(product=>{const Icon=icons[product.category]||ShoppingBag;return <article className={"workspace-card premium-product-card "+(product.category==="premium"?"premium-product-featured":"")} key={product.product_key}>
    <div className="premium-product-top"><span className="premium-product-icon"><Icon size={21}/></span><span className="section-eyebrow">{categoryLabel[product.category]||"CALERIS ITEM"}</span></div>
    <h2>{product.product_name}</h2><p>{product.description}</p><div className="premium-product-price">{rupiah(product.price_idr)}{product.category==="premium"&&<small>/ bulan</small>}</div>
    {product.category==="premium"&&<label className="premium-billing-mode">Perpanjangan<select value={billingMode} onChange={event=>setBillingMode(event.target.value as "manual"|"auto")}><option value="manual">Manual renewal</option><option value="auto" disabled>Auto-renew · menunggu recurring Midtrans</option></select></label>}
    {product.category==="multiplier"&&<div className="premium-billing-mode"><span>Jumlah unit</span><div className="premium-quantity-stepper"><button type="button" aria-label={"Kurangi "+product.product_name} disabled={(quantities[product.product_key]||1)<=1} onClick={()=>setQuantities(value=>({...value,[product.product_key]:Math.max(1,(value[product.product_key]||1)-1)}))}><Minus size={16}/></button><output aria-live="polite">{quantities[product.product_key]||1}</output><button type="button" aria-label={"Tambah "+product.product_name} disabled={(quantities[product.product_key]||1)>=20} onClick={()=>setQuantities(value=>({...value,[product.product_key]:Math.min(20,(value[product.product_key]||1)+1)}))}><Plus size={16}/></button></div></div>}
    <button type="button" className="premium-product-button" disabled={!product.checkout_enabled||saving||(product.category==="team_cash"&&(!isOwner||!teamId))} onClick={()=>void purchase(product)}>{saving?"Memproses...":product.checkout_enabled?"Beli sekarang":"Segera tersedia"}</button>
    {!product.checkout_enabled&&<small className="premium-product-lock"><Lock size={12}/> Menunggu aktivasi pembayaran Midtrans.</small>}
   </article>})}</section>
   <article className="workspace-card hq-slot-shop-card"><div className="hq-slot-shop-icon"><ShoppingBag size={24}/></div><div className="hq-slot-shop-copy"><span className="section-eyebrow">TEAM HQ · PERMANENT UPGRADE</span><h2>Additional HQ Project Slot</h2><p>Menambah satu proyek upgrade Team HQ yang dapat berjalan bersamaan. Berlaku permanen untuk tim yang membeli.</p><div className="hq-slot-shop-meta"><span>+1 Active Project</span><span>Midtrans · IDR</span><span>Pembelian satu kali</span></div></div>
    <div className="hq-slot-shop-action"><strong>{rupiah(itemPrice)}</strong>{itemOwned?<span className="hq-slot-owned"><CheckCircle2 size={15}/> Owned</span>:<button type="button" disabled={!isOwner||!teamId||!itemActive||saving} onClick={()=>void purchaseHqSlot()}>{saving?"Memproses...":itemActive?"Bayar via Midtrans":"Belum tersedia"}</button>}{!itemActive&&!itemOwned&&<small><Lock size={12}/> Menunggu konfigurasi merchant dan verifikasi Sandbox.</small>}</div></article>
   {capacity&&<section className="workspace-card hq-slot-capacity-card"><div><span className="section-eyebrow">TEAM UPGRADE CAPACITY</span><h3>Kapasitas proyek aktif</h3></div><strong>{capacity.max_projects} slot</strong><p>Base 2{capacity.factory_bonus?" + Factory LV6: 1":""}{capacity.shop_bonus?" + Shop item: 1":""}. Maksimal 4 proyek berjalan bersamaan.</p></section>}
   {!teamId&&<section className="workspace-card shop-upcoming-card"><span className="section-eyebrow">TEAM ITEM</span><p>Item Team Cash dan Additional HQ Project Slot mengikuti validasi kepemilikan tim di server.</p></section>}
   <footer className="hq-slot-payment-note"><RefreshCw size={14}/> Harga dan katalog ditampilkan dari database. Checkout tetap terkunci sampai konfigurasi merchant, webhook, dan verifikasi Midtrans selesai.</footer>
  </>}
 </section>;
}