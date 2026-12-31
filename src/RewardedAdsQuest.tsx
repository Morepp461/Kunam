import {useCallback,useEffect,useRef,useState} from "react";
import {CalendarClock,CheckCircle2,Clock3,PlayCircle,ShieldCheck} from "lucide-react";
import {supabase} from "./lib/supabase";
import {showGAMRewardedAd} from "./lib/gamRewardedAds";

type Milestone={ads:number;reward:number;claimed:boolean};
type Board={enabled:boolean;provider:string;timezone:string;daily_limit:number;ads_watched:number;milestones:Milestone[];date:string;ready_for_ads:boolean;gam_ad_unit_path?:string|null};
const money=(v:number)=>"€ "+Number(v||0).toLocaleString("id-ID",{maximumFractionDigits:2});

export default function RewardedAdsQuest(){
 const [board,setBoard]=useState<Board|null>(null);
 const [loading,setLoading]=useState(true);
 const [error,setError]=useState("");
 const [consent,setConsent]=useState(false);
 const [adBusy,setAdBusy]=useState(false);
 const [adMessage,setAdMessage]=useState("");
 const activeRef=useRef(false);
 const load=useCallback(async()=>{
  if(!supabase){setError("Koneksi database belum tersedia.");setLoading(false);return;}
  setLoading(true);setError("");
  const {data,error:requestError}=await supabase.rpc("member_get_rewarded_ads_board");
  if(requestError||!data){setBoard(null);setError(requestError?.message||"Rewarded Ads Quest belum dapat dimuat.");setLoading(false);return;}
  setBoard(data as Board);setLoading(false);
 },[]);
 useEffect(()=>{void load()},[load]);
 const count=board?.ads_watched??0;
 const canWatch=Boolean(board?.enabled&&board.ready_for_ads&&board.gam_ad_unit_path&&count<board.daily_limit);
 const startAd=async()=>{
  if(!canWatch||!board?.gam_ad_unit_path||activeRef.current)return;
  activeRef.current=true;setAdBusy(true);setAdMessage("Menyiapkan iklan...");
  try{
   const result=await showGAMRewardedAd(board.gam_ad_unit_path,()=>setAdMessage("Iklan selesai. Reward akan dihitung setelah verifikasi server Google."));
   if(result==="closed")setAdMessage("Iklan ditutup sebelum selesai. Tidak ada reward yang diberikan.");
   if(result==="unsupported")setAdMessage("Browser atau halaman ini tidak mendukung rewarded web. Gunakan browser terbaru dengan zoom normal.");
   if(result==="no_fill")setAdMessage("GAM menerima request, tetapi tidak ada iklan yang mengisi slot (no-fill).");
   if(result==="timeout")setAdMessage("GAM tidak mengirim respons iklan dalam 30 detik. Periksa koneksi atau pemblokir iklan.");
   if(result==="display_failed")setAdMessage("Iklan tersedia, tetapi browser gagal menampilkannya.");
   if(result==="granted")setAdMessage("Iklan selesai. Menunggu verifikasi server, bukan kredit instan.");
  }catch(e){setAdMessage(e instanceof Error?e.message:"Iklan gagal dimuat.");}
  finally{activeRef.current=false;setAdBusy(false);setConsent(false);}
 };
 return <section className="rewarded-ads-card">
  <div className="rewarded-ads-header">
   <div><span className="section-eyebrow">DAILY BONUS · REWARDED ADS</span><h2>Rewarded Ads Quest</h2><p>Bonus opsional terpisah dari tiga Daily Quest reguler. Maksimal lima iklan valid per hari.</p></div>
   <span className="rewarded-ads-icon"><PlayCircle size={22}/></span>
  </div>
  {loading?<div className="rewarded-ads-state">Memuat progress iklan...</div>:error?<div className="rewarded-ads-state is-error">{error}</div>:board&&<>
   <div className="rewarded-ads-progress"><div><span>Iklan terverifikasi hari ini</span><strong>{count} / {board.daily_limit}</strong></div><div className="rewarded-ads-track"><i style={{width:(count/Math.max(1,board.daily_limit)*100)+"%"}}/></div></div>
   <div className="rewarded-ads-milestones">{board.milestones.map(item=><article key={item.ads} className={item.claimed?"is-claimed":count>=item.ads?"is-reached":""}>
    <div><span>Milestone {item.ads} iklan</span><strong>{money(item.reward)}</strong></div>
    <small>{item.claimed?<><CheckCircle2 size={13}/> Sudah dibayarkan</>:count>=item.ads?"Menunggu pembayaran terverifikasi":"Belum tercapai"}</small>
   </article>)}</div>
   <div className="rewarded-ads-note"><ShieldCheck size={16}/><span>{canWatch?"Tonton iklan secara sukarela untuk memperoleh progres bonus game.":"Iklan belum aktif atau konfigurasi verifikasi server belum lengkap."}</span></div>
   {canWatch&&<div className="rewarded-ads-actions">
    {!consent?<button type="button" className="btn-secondary" disabled={adBusy} onClick={()=>{setConsent(true);setAdMessage("");}}>Tonton iklan bonus</button>:<div className="rewarded-ads-consent">
     <p>Dengan melanjutkan, Anda memilih menonton satu iklan reward. Hadiah berupa saldo virtual untuk digunakan hanya di dalam game Caleris Masters. Tidak dapat diuangkan, ditransfer, ditukar, atau digunakan untuk membeli barang/jasa di dunia nyata. Menolak tidak membatasi penggunaan aplikasi.</p>
     <button type="button" disabled={adBusy} onClick={()=>void startAd()}>{adBusy?"Memuat iklan...":"Saya setuju dan tonton iklan"}</button>
     <button type="button" className="btn-secondary" disabled={adBusy} onClick={()=>setConsent(false)}>Batal</button>
    </div>}
    {adMessage&&<p role="status" className="rewarded-ads-state">{adMessage}</p>}
   </div>}
   <div className="rewarded-ads-reset"><CalendarClock size={14}/> Reset setiap hari pukul 00.00 WIB <span>·</span><Clock3 size={14}/> {board.date}</div>
  </>}
 </section>;
}
