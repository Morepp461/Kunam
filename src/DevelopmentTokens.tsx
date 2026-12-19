import {useCallback,useEffect,useMemo,useState} from "react";
import {ArrowLeft,RefreshCw,Trophy,Wallet,Zap} from "lucide-react";
import {Link} from "react-router-dom";
import type {Session} from "@supabase/supabase-js";
import {supabase} from "./lib/supabase";
import CalerisIntelligence from "./CalerisIntelligence";

type Account={id:string;asset_type:"DDP"|"TDP";balance:number;member_id:string|null;team_id:string|null};
type Member={id:string;role:string|null;team_id:string|null;character_name:string|null;license:string|null};
type Team={id:string;name:string;division_key:string|null};
type CashWallet={id:string;balance:number};
type Attribute={id:string;key:string;value:number;updated_at:string};
type Snapshot={id:string;season_id:string;asset_type:string;snapshot_stage:"season_end"|"season_baseline";attributes:Record<string,number>;created_at:string};
type Season={id:string;title:string;status:string};
type TeamJob={id:string;part_key:string;previous_value:number;new_value:number;point_delta:number;started_at:string;completes_at:string;status:string};
type InventoryUnit={id:string;product_key:string;created_at:string};
const DRIVER=[["race_pace","Race Pace"],["qualifying_pace","Qualifying Pace"],["experience","Experience"],["aggression","Aggression"],["defensive_strength","Defensive Strength"],["overtake_skill","Overtake Skill"],["mistake_rate","Mistake Rate"],["tyre_management","Tyre Management"]] as const;
const TEAM=[["race_pace","Race Pace"],["qualifying_pace","Qualifying Pace"],["engine_power","Engine Power"],["aero_power","Aero Power"],["low_speed_corners","Low Speed Corners"],["high_speed_corners","High Speed Corners"],["traction","Traction"],["mechanical_grip","Mechanical Grip"],["team_tyre_management","Team Tyre Management"],["strategy_quality","Strategy Quality"],["team_morale","Team Morale"],["reliability","Reliability"],["car_tyre_wear","Car Tyre Wear"],["pit_stop_efficiency","Pit Stop Efficiency"],["drs_efficiency","DRS Efficiency"],["ers_efficiency","ERS Efficiency"]] as const;
const money=(n:number)=>"€ "+Number(n||0).toLocaleString("id-ID",{maximumFractionDigits:2});
export default function DevelopmentTokens({session,asset}:{session:Session;asset:"DDP"|"TDP"}){
 const [member,setMember]=useState<Member|null>(null),[team,setTeam]=useState<Team|null>(null);
 const [account,setAccount]=useState<Account|null>(null),[cashWallet,setCashWallet]=useState<CashWallet|null>(null),[resetBonusBalance,setResetBonusBalance]=useState(0);
 const [attributes,setAttributes]=useState<Attribute[]>([]),[prices,setPrices]=useState<Record<string,number>>({});
 const [driverPriceTier,setDriverPriceTier]=useState<string|null>(null),[pitStopBonus,setPitStopBonus]=useState(0),[researchEfficiencyBonus,setResearchEfficiencyBonus]=useState(0),[driverDevelopmentEfficiencyBonus,setDriverDevelopmentEfficiencyBonus]=useState(0);
 const [snapshots,setSnapshots]=useState<Snapshot[]>([]),[seasons,setSeasons]=useState<Season[]>([]),[jobs,setJobs]=useState<TeamJob[]>([]),[inventory,setInventory]=useState<InventoryUnit[]>([]),[now,setNow]=useState(Date.now());
 const [selected,setSelected]=useState(""),[amount,setAmount]=useState("1"),[paymentMethod,setPaymentMethod]=useState<"cash"|"token"|"reset_bonus">("cash");
 const [loading,setLoading]=useState(true),[saving,setSaving]=useState(false),[notice,setNotice]=useState("");
 const definitions=asset==="DDP"?DRIVER:TEAM;
 const refresh=useCallback(async()=>{
  if(!supabase)return;
  setLoading(true);setNotice("");
  const {data:p,error:pe}=await supabase.from("profiles").select("member_id").eq("user_id",session.user.id).maybeSingle();
  if(pe||!p?.member_id){setNotice(pe?.message||"Akun belum terhubung ke member.");setLoading(false);return;}
  const {data:m,error:me}=await supabase.from("members").select("id,role,team_id,character_name,license").eq("id",p.member_id).maybeSingle();
  if(me||!m){setNotice(me?.message||"Member tidak ditemukan.");setLoading(false);return;}
  setMember(m as Member);
  let ownerId=m.id;
  let teamData:Team|null=null;
  if(asset==="TDP"){
   if(!m.team_id){setTeam(null);setAccount(null);setCashWallet(null);setResetBonusBalance(0);setAttributes([]);setLoading(false);setNotice("Member belum memiliki tim untuk mengelola Development mobil.");return;}
   const {data:t,error:te}=await supabase.from("teams").select("id,name,division_key").eq("id",m.team_id).maybeSingle();
   if(te){setNotice(te.message);setLoading(false);return;}
   teamData=t as Team|null;setTeam(teamData);ownerId=m.team_id;
  }else setTeam(null);

  const attrTable=asset==="DDP"?"caleris_driver_development_attributes":"caleris_team_development_parts";
  const keyColumn=asset==="DDP"?"attribute_key":"part_key";
  const ownerColumn=asset==="DDP"?"member_id":"team_id";
  const cashWalletQuery=asset==="DDP"
   ?supabase.from("economy_wallet_accounts").select("id,balance").eq("account_kind","driver").eq("member_id",m.id).eq("is_active",true).maybeSingle()
   :supabase.from("economy_wallet_accounts").select("id,balance").eq("account_kind","team").eq("team_id",ownerId).eq("is_active",true).maybeSingle();
  const devAccountQuery=supabase.from("caleris_development_accounts").select("id,asset_type,balance,member_id,team_id").eq("asset_type",asset).eq(asset==="DDP"?"member_id":"team_id",ownerId).maybeSingle();
  let mappedDriverTier:string|null=null;
  if(asset==="DDP"){
   if(m.license){
    const {data:mapping,error:mappingError}=await supabase.from("caleris_development_license_tier_mapping").select("license_tier").eq("license_label",m.license.trim()).eq("is_active",true).maybeSingle();
    if(mappingError){setNotice(mappingError.message);setLoading(false);return;}
    const normalizedLicense=String(m.license).trim().toLowerCase().replace(/[_-]+/g," ").replace(/\s+/g," ");
    const inferredTier=normalizedLicense.includes("super")?"super":normalizedLicense.includes("gold")?"gold":normalizedLicense.includes("silver")?"silver":normalizedLicense.includes("bronze")?"bronze":null;
    mappedDriverTier=mapping?.license_tier||inferredTier||"bronze";
   }else{
    mappedDriverTier="bronze";
   }
  }
  setDriverPriceTier(mappedDriverTier);
  const hqEffectsQuery=m.team_id
   ?supabase.rpc("member_get_team_hq_development_effects")
   :Promise.resolve({data:null,error:null});
  const priceQuery=asset==="DDP"
   ?supabase.from("caleris_driver_development_tier_pricing").select("attribute_key,cash_eur_per_point").eq("license_tier",mappedDriverTier||"__unmapped__").eq("is_configured",true)
   :supabase.from("caleris_team_development_division_pricing").select("part_key,cash_eur_per_point").eq("division_key",String(teamData?.division_key||"").trim().toLowerCase()).eq("is_configured",true);
  const jobsQuery=asset==="TDP"?supabase.rpc("member_list_team_development_jobs"):Promise.resolve({data:[],error:null});
  const inventoryQuery=supabase.rpc("caleris_shop_my_unused_units");
  const resetBonusQuery=supabase.rpc("member_get_development_reset_bonus",{p_asset_type:asset});
  const [{data:a,error:ae},{data:w,error:we},{data:rows,error:re},{data:priceRows,error:priceError},{data:ss,error:se},{data:seasonRows,error:sre},{data:hqEffects,error:hqEffectsError},{data:jobRows,error:jobError},{data:unitRows,error:unitError},{data:bonusData,error:bonusError}]=await Promise.all([
   devAccountQuery,cashWalletQuery,
   supabase.from(attrTable).select("id,current_value,updated_at,"+keyColumn).eq(ownerColumn,ownerId).order(keyColumn),
   priceQuery,
   supabase.from("caleris_development_season_snapshots").select("id,season_id,asset_type,snapshot_stage,attributes,created_at").eq("asset_type",asset).eq(asset==="DDP"?"member_id":"team_id",ownerId).order("created_at",{ascending:false}).limit(40),
   supabase.from("license_seasons").select("id,title,status"),
   hqEffectsQuery,jobsQuery,inventoryQuery,resetBonusQuery
  ]);
  const errors=[ae,we,re,priceError,se,sre,hqEffectsError,jobError,unitError,bonusError].filter(Boolean);
  if(errors.length){setNotice(errors.map(e=>e?.message).join(" · "));setLoading(false);return;}
  setPitStopBonus(Number(hqEffects?.pit_stop_efficiency_bonus||0));
  setResearchEfficiencyBonus(Number(hqEffects?.research_efficiency_bonus_percent||0));
  setDriverDevelopmentEfficiencyBonus(Number(hqEffects?.driver_development_efficiency_bonus_percent||0));
  setAccount(a as Account|null);setCashWallet(w as CashWallet|null);setResetBonusBalance(Number((bonusData as any)?.balance||0));
  setAttributes((rows||[]).map((r:any)=>({id:r.id,key:r[keyColumn],value:Number(r.current_value),updated_at:r.updated_at})));
  setPrices(Object.fromEntries((priceRows||[]).map((r:any)=>[asset==="DDP"?r.attribute_key:r.part_key,Number(r.cash_eur_per_point)])));
  setSnapshots((ss||[]) as Snapshot[]);setSeasons((seasonRows||[]) as Season[]);setJobs(Array.isArray(jobRows)?jobRows as TeamJob[]:[]);setInventory(Array.isArray(unitRows)?unitRows as InventoryUnit[]:[]);
  setLoading(false);
 },[session.user.id,asset]);
 useEffect(()=>{void refresh()},[refresh]);
 useEffect(()=>{const timer=window.setInterval(()=>setNow(Date.now()),1000);return()=>window.clearInterval(timer)},[]);
 const cashBalance=Number(cashWallet?.balance||0),tokenBalance=Number(account?.balance||0),bonusBalance=Number(resetBonusBalance||0);
 const current=useMemo(()=>Object.fromEntries(attributes.map(a=>[a.key,a.value])),[attributes]);
 const delta=Number(amount||0),oldValue=Number(current[selected]??50),newValue=oldValue+delta;
 const cashRate=Number(prices[selected]||0),baseCashCost=delta*cashRate;
 const pitCrewDiscountActive=asset==="TDP"&&selected==="pit_stop_efficiency"&&paymentMethod==="cash"&&pitStopBonus>0;
 const cashCost=pitCrewDiscountActive?Number((baseCashCost*Math.pow(0.9,pitStopBonus)).toFixed(2)):baseCashCost;
 const tokenEfficiencyBonus=asset==="TDP"?researchEfficiencyBonus:driverDevelopmentEfficiencyBonus;
 const tokenCost=Math.max(0.01,Number((delta*(1-Math.min(50,Math.max(0,tokenEfficiencyBonus))/100)).toFixed(2)));
 const validDelta=Number.isFinite(delta)&&delta>0&&Math.round(delta*100)===delta*100&&newValue<=100;
 const validPayment=paymentMethod==="cash"?cashRate>0&&cashCost<=cashBalance:paymentMethod==="token"?tokenCost<=tokenBalance:tokenCost<=bonusBalance;
 const upgrade=async()=>{
  if(!supabase||!selected||!validDelta||!validPayment){setNotice("Periksa atribut, kenaikan nilai, metode pembayaran, dan saldo yang tersedia.");return;}
  setSaving(true);setNotice("");
  const {data,error}=await supabase.functions.invoke("economy-workflows",{body:{action:"upgrade_development_attribute",scope:asset==="DDP"?"driver":"team",attributeKey:selected,newValue,paymentMethod}});
  setSaving(false);
  if(error||data?.error){setNotice(data?.error||error?.message||"Upgrade gagal.");return;}
  await refresh();
  setAmount("1");
  setNotice(paymentMethod==="reset_bonus"?"Upgrade instan berhasil menggunakan bonus Global Reset. Tidak ada timer Development.":asset==="TDP"?"Pekerjaan Team Development dimulai. Durasi dasar 3 jam per poin; saldo sudah diproses dan atribut berubah setelah timer selesai.":paymentMethod==="cash"?"Upgrade berhasil. Saldo wallet dipotong dan Development Treasury menerima pembayaran.":"Upgrade berhasil menggunakan token race reward gratis.");
 };
 const completeJob=async(job:TeamJob)=>{if(!supabase||saving||new Date(job.completes_at).getTime()>now)return;setSaving(true);setNotice("");const {data,error}=await supabase.rpc("member_complete_team_development_job",{p_job_id:job.id});setSaving(false);if(error||data?.error){setNotice(error?.message||data?.error||"Pekerjaan belum dapat diselesaikan.");return;}await refresh();setNotice("Team Development selesai. Atribut dan riwayat sudah diperbarui.");};
 const applyJobMultiplier=async(job:TeamJob,unit:InventoryUnit)=>{if(!supabase||saving)return;setSaving(true);setNotice("");const {data,error}=await supabase.rpc("member_apply_shop_multiplier",{p_inventory_unit_id:unit.id,p_target_type:"team_development_job",p_target_id:job.id});setSaving(false);if(error||data?.error){setNotice(error?.message||data?.error||"Multiplier gagal digunakan.");return;}await refresh();setNotice("Multiplier Team Development berhasil digunakan. Satu item dikonsumsi.");};
 const jobMultiplierUnits=inventory.filter(unit=>unit.product_key==="team_development_multiplier");
 const history=[...snapshots].sort((a,b)=>new Date(b.created_at).getTime()-new Date(a.created_at).getTime());
 const seasonName=(id:string)=>seasons.find(s=>s.id===id)?.title||"Season";
 const latestEnd=history.find(s=>s.snapshot_stage==="season_end");
 const latestBaseline=history.find(s=>s.snapshot_stage==="season_baseline");
 return <section className="workspace development-token-workspace">
  <div className="development-page-actions"><Link className="back-link" to="/dashboard"><ArrowLeft size={16}/> Dashboard</Link></div>
  <header className="page-heading"><span className="section-eyebrow">DEVELOPMENT ECONOMY</span><h1 className="page-title">{asset==="DDP"?"Driver Development":"Team Car Development"}</h1><p className="page-description">{asset==="DDP"?"Development delapan atribut pribadi Driver. Tier harga: "+(member?.license||"belum ditetapkan")+(driverPriceTier?" · "+driverPriceTier.toUpperCase():" · harga default "+(driverPriceTier||"BRONZE").toUpperCase())+".":"Development enam belas part mobil milik tim. Divisi: "+(team?.division_key||"belum ditetapkan")+"."} Upgrade tersedia melalui Wallet Cash, Race Reward Token, atau Global Reset Bonus yang memberi upgrade instan tanpa timer. Token race reward tidak memiliki harga tunai.</p></header>
  {loading?<div className="workspace-card">Memuat data Development...</div>:<>
   <div className="development-balance-grid">
    <article className="development-token-hero"><div><span className="section-eyebrow">WALLET CASH</span><strong>{money(cashBalance)}</strong><small>{asset==="DDP"?member?.character_name||"Driver":team?.name||"Team"}</small></div><span className="development-token-icon"><Wallet size={27}/></span></article>
    <article className="development-token-hero development-reward-balance"><div><span className="section-eyebrow">{asset==="DDP"?"RACE REWARD · DDP":"RACE REWARD · TDP"}</span><strong>{Number(tokenBalance).toLocaleString("id-ID",{maximumFractionDigits:2})}</strong><small>Token race reward · tidak bisa dibeli</small></div><span className="development-token-icon"><Trophy size={27}/></span></article>
     <article className="development-token-hero development-reward-balance"><div><span className="section-eyebrow">GLOBAL RESET BONUS · {asset}</span><strong>{Number(bonusBalance).toLocaleString("id-ID",{maximumFractionDigits:2})}</strong><small>Bonus terpisah · upgrade instan tanpa timer</small></div><span className="development-token-icon"><Zap size={27}/></span></article>
   </div>
   <section className="workspace-card development-panel-card"><div className="section-title-row"><div><span className="section-eyebrow">01 · ATTRIBUTE PREVIEW</span><h2>Preview Atribut</h2></div><button className="economy-secondary-button" onClick={()=>void refresh()}><RefreshCw size={15}/> Refresh</button></div>
    <div className="development-attribute-grid">{definitions.map(([key,label])=>{const value=Number(current[key]??50);return <article className="development-attribute-card" key={key}><div><strong>{label}</strong><b>{value}/100</b></div><div className="development-attribute-track"><i style={{width:Math.max(0,Math.min(100,value))+"%"}}/></div></article>})}</div>
   </section>
   {asset==="TDP"&&<section className="workspace-card development-panel-card"><div className="section-title-row"><div><span className="section-eyebrow">02 · ACTIVE DEVELOPMENT JOBS</span><h2>Pekerjaan Berjalan</h2></div><span>{jobMultiplierUnits.length} multiplier tersedia</span></div>{jobs.length===0?<p className="muted">Belum ada pekerjaan Team Development yang berjalan.</p>:jobs.map(job=>{const seconds=Math.max(0,Math.ceil((new Date(job.completes_at).getTime()-now)/1000));const h=Math.floor(seconds/3600),m=Math.floor(seconds%3600/60),s=seconds%60;return <article className="workspace-card" key={job.id} style={{marginTop:10}}><div className="section-title-row"><div><strong>{definitions.find(([key])=>key===job.part_key)?.[1]||job.part_key}</strong><p className="muted">{job.previous_value} → {job.new_value} · {job.point_delta} poin · 3 jam/poin</p></div><strong>{h}j {m}m {s}d</strong></div><div className="development-upgrade-form">{jobMultiplierUnits.length>0&&seconds>0&&<button className="economy-secondary-button" disabled={saving} onClick={()=>void applyJobMultiplier(job,jobMultiplierUnits[0])}>Gunakan 1 Multiplier · −1 jam</button>}<button className="economy-primary-button" disabled={saving||seconds>0} onClick={()=>void completeJob(job)}>{seconds>0?"Menunggu timer":"Selesaikan Development"}</button></div></article>})}</section>}
   <section className="workspace-card development-panel-card"><div className="section-title-row"><div><span className="section-eyebrow">03 · ATTRIBUTE UPGRADE</span><h2>Upgrade Atribut</h2></div><strong className="development-token-balance">{money(cashBalance)}</strong></div>
    <div className="development-upgrade-form"><label>Atribut<select value={selected} onChange={e=>setSelected(e.target.value)}><option value="">Pilih atribut</option>{definitions.map(([key,label])=><option key={key} value={key}>{label} · {Number(current[key]??50)}/100 · {money(prices[key]||0)}/poin</option>)}</select></label><label>Kenaikan poin<input type="number" min="0.01" step="0.01" max={Math.max(0,100-oldValue)} value={amount} onChange={e=>setAmount(e.target.value)}/></label></div>
    <label className="development-payment-method">Metode pembayaran<select value={paymentMethod} onChange={e=>setPaymentMethod(e.target.value as "cash"|"token"|"reset_bonus")}><option value="cash">Wallet Cash · {money(cashBalance)}</option><option value="token">Race Reward Token · {Number(tokenBalance).toLocaleString("id-ID")} tersedia</option><option value="reset_bonus">Global Reset Bonus · {Number(bonusBalance).toLocaleString("id-ID")} tersedia · Instan</option></select></label>
    {selected&&<div className="development-cost-preview"><p><span>Hasil atribut</span><strong>{oldValue} → {newValue}/100</strong></p><p><span>Harga cash per poin</span><strong>{money(cashRate)}</strong></p>{paymentMethod==="cash"&&pitCrewDiscountActive&&<p><span>Diskon Pit Crew Training Center · efek aktif</span><strong>{((1-Math.pow(0.9,pitStopBonus))*100).toLocaleString("id-ID",{maximumFractionDigits:2})}%</strong></p>}{paymentMethod!=="cash"&&tokenEfficiencyBonus>0&&<p><span>Efisiensi HQ · {asset==="TDP"?"R&D Center":"Driver Development Center"}</span><strong>{Math.min(50,tokenEfficiencyBonus).toLocaleString("id-ID",{maximumFractionDigits:2})}%</strong></p>}{paymentMethod==="cash"?<p><span>Total pembayaran</span><strong>{money(cashCost)}</strong></p>:<p><span>{paymentMethod==="reset_bonus"?"Bonus Global Reset digunakan":"Token gratis digunakan"}</span><strong>{tokenCost.toLocaleString("id-ID",{maximumFractionDigits:2})} {asset}</strong></p>}<p><span>Sisa wallet setelah upgrade</span><strong>{paymentMethod==="cash"?money(Math.max(0,cashBalance-cashCost)):money(cashBalance)}</strong></p>{paymentMethod==="token"&&<p><span>Sisa token</span><strong>{Math.max(0,tokenBalance-tokenCost).toLocaleString("id-ID",{maximumFractionDigits:2})} {asset}</strong></p>}{paymentMethod==="reset_bonus"&&<p><span>Sisa Global Reset Bonus</span><strong>{Math.max(0,bonusBalance-tokenCost).toLocaleString("id-ID",{maximumFractionDigits:2})} {asset}</strong></p>}</div>}
    <p className="economy-form-hint">Nilai maksimum atribut 100. Cash dibayar dari wallet Driver/Team ke Development Treasury. Diskon Pit Crew Training Center hanya berlaku untuk cash pada atribut Pit Stop Efficiency dan mengikuti level serta condition fasilitas. Efisiensi R&D Center/Driver Development Center mengurangi token yang dibutuhkan sesuai efek aktif. Token race reward hanya berasal dari hasil race. Global Reset Bonus dicatat di ledger terpisah dan dapat dipakai untuk upgrade instan tanpa durasi.</p>
    
    {asset==="TDP"&&!["premio","zwei"].includes(String(team?.division_key||"").toLowerCase())&&<p className="economy-form-hint">Divisi tim belum ditetapkan ke Caleris Premio atau Caleris Zwei. Upgrade cash belum tersedia.</p>}
    <button className="economy-primary-button" disabled={saving||!selected||!validDelta||!validPayment} onClick={()=>void upgrade()}>{saving?"Memproses...":paymentMethod==="cash"?"Konfirmasi Upgrade & Bayar":paymentMethod==="reset_bonus"?"Upgrade Instan dengan Global Reset Bonus":"Upgrade Gratis dengan Race Token"}</button>
   </section>
   <section className="workspace-card development-panel-card"><div className="section-title-row"><div><span className="section-eyebrow">03 · SEASON ATTRIBUTE HISTORY</span><h2>Riwayat Development</h2></div></div>
    {latestEnd||latestBaseline?<div className="development-snapshot-comparison"><article><span>Snapshot akhir · {latestEnd?seasonName(latestEnd.season_id):"—"}</span>{definitions.map(([key,label])=><p key={key}><b>{label}</b><strong>{latestEnd?.attributes?.[key]??"—"}</strong></p>)}</article><article><span>Baseline awal · {latestBaseline?seasonName(latestBaseline.season_id):"—"}</span>{definitions.map(([key,label])=><p key={key}><b>{label}</b><strong>{latestBaseline?.attributes?.[key]??"—"}</strong></p>)}</article></div>:<p className="muted">Belum ada snapshot season. Snapshot pertama akan muncul setelah Admin menutup season.</p>}
    <div className="development-snapshot-list">{history.map(s=><article key={s.id}><div><strong>{seasonName(s.season_id)} · {s.snapshot_stage==="season_end"?"Akhir Season":"Baseline Season"}</strong><small>{new Date(s.created_at).toLocaleString("id-ID")}</small></div><span>{Object.keys(s.attributes||{}).length} atribut</span></article>)}</div>
   </section>
  </>}
  {asset==="DDP"&&<CalerisIntelligence session={session} scope="roadmap"/>}
  {notice&&<div className="license-notice" role="status">{notice}</div>}
 </section>;
}
