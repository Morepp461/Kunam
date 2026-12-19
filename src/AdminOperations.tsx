import {useCallback,useEffect,useState} from "react";
import type {FormEvent} from "react";
import {ArrowLeft,Coins,Fingerprint,Handshake,History,Layers,RefreshCw,Save,ShieldCheck,Trash2,Wallet} from "lucide-react";
import {Link} from "react-router-dom";
import type {Session} from "@supabase/supabase-js";
import {supabase} from "./lib/supabase";
import {TeamProfileLink} from "./EntityProfileLink";
import TeamMerchandise from "./TeamMerchandise";
import AdminEngineMarket from "./AdminEngineMarket";

type TaxRule={id:string;tax_type:"wealth";tax_scope:"member"|"team";label:string;minimum_base:number;rate_percent:number;is_active:boolean;sort_order:number};
type WealthAssessment={id:string;season_id:string;target_kind:"member"|"team";member_id:string|null;team_id:string|null;wallet_balance_snapshot:number;applied_rate:number;tax_amount:number;status:string;assessed_at:string};
type Division={id:string;season_id:string;division_key:string;division_name:string;season?:{title:string}};
type Team={id:string;name:string;division_key:string|null;base_valuation:number|null;is_ai?:boolean};
type Valuation={id:string;team_id:string;base_valuation:number|null;team_score:number|null;score_breakdown:Record<string,any>|null;total_valuation:number;assessed_at:string;team?:{name:string}};
type Tab="tax"|"sponsors"|"valuation"|"divisions"|"personality"|"ai-stage4";
const money=(n:number)=>"€ "+Number(n||0).toLocaleString("id-ID",{maximumFractionDigits:2});
const number=(v:string)=>v.trim()===""?0:Number(v);
export default function AdminOperations({session}:{session:Session}){
 const [tab,setTab]=useState<Tab>("tax"),[loading,setLoading]=useState(false),[saving,setSaving]=useState(false),[notice,setNotice]=useState("");
 const [taxRules,setTaxRules]=useState<TaxRule[]>([]),[divisions,setDivisions]=useState<Division[]>([]),[assessments,setAssessments]=useState<WealthAssessment[]>([]);
 const [isOffSeason,setIsOffSeason]=useState(false),[offSeasonLabel,setOffSeasonLabel]=useState("Memeriksa kalender season...");
 const [teams,setTeams]=useState<Team[]>([]),[valuations,setValuations]=useState<Valuation[]>([]),[valuationTeamId,setValuationTeamId]=useState(""),[valuationBase,setValuationBase]=useState("");
 const [personalityDrivers,setPersonalityDrivers]=useState<Array<{id:string;character_name:string|null;member_code:string|null}>>([]),[personalityDriverId,setPersonalityDriverId]=useState(""),[personalityAudit,setPersonalityAudit]=useState<Record<string,any>|null>(null),[personalityReason,setPersonalityReason]=useState(""),[personalitySnapshotId,setPersonalitySnapshotId]=useState("");
 const [stage4SeasonId,setStage4SeasonId]=useState(""),[stage4Result,setStage4Result]=useState<Record<string,any>|null>(null),[stage4ActiveSeasonId,setStage4ActiveSeasonId]=useState(""),[simulationResult,setSimulationResult]=useState<Record<string,any>|null>(null);
 const [taxType,setTaxType]=useState<"wealth">("wealth"),[taxScope,setTaxScope]=useState<"member"|"team">("member"),[taxLabel,setTaxLabel]=useState(""),[taxMinimum,setTaxMinimum]=useState(""),[taxRate,setTaxRate]=useState(""),[taxActive,setTaxActive]=useState(true),[editingTax,setEditingTax]=useState<string|null>(null),[wealthSeasonId,setWealthSeasonId]=useState("");

 const refresh=useCallback(async()=>{
  if(!supabase)return;setLoading(true);setNotice("");
  const [tax,division,team,valuation,assessment,drivers,aiTeams,aiDrivers]=await Promise.all([
   supabase.from("caleris_tax_rules").select("*").eq("tax_type","wealth").order("tax_type").order("minimum_base",{ascending:true}),
   supabase.from("license_season_divisions").select("id,season_id,division_key,division_name,license_seasons(title)").order("created_at",{ascending:false}),
   supabase.from("teams").select("id,name,division_key,base_valuation").order("name"),
   supabase.from("caleris_team_valuations").select("*,teams(name)").order("assessed_at",{ascending:false}).limit(100),
   supabase.from("caleris_wealth_tax_assessments_v2").select("*").order("assessed_at",{ascending:false}).limit(100),
   supabase.from("members").select("id,character_name,member_code").eq("role","Driver").order("created_at",{ascending:false}).limit(100),
   supabase.from("caleris_ai_teams").select("team_id"),
   supabase.from("caleris_ai_drivers").select("member_id"),
  ]);
  const activeSeason=await supabase.from("license_seasons").select("id,title,status").eq("status","active").maybeSingle();
  setStage4ActiveSeasonId(activeSeason.data?.id||"");
  let offSeason=false,periodLabel="Tidak ada Off Season aktif saat ini.";
  if(activeSeason.data){
   const calendar=await supabase.from("season_calendar_periods").select("title,starts_on,ends_on").eq("season_id",activeSeason.data.id).eq("period_type","off_season").maybeSingle();
   if(calendar.data){
    const jakartaDate=new Intl.DateTimeFormat("en-CA",{timeZone:"Asia/Jakarta",year:"numeric",month:"2-digit",day:"2-digit"}).format(new Date());
    offSeason=jakartaDate>=calendar.data.starts_on&&jakartaDate<=calendar.data.ends_on;
    periodLabel=offSeason?`Off Season · ${activeSeason.data.title}`:`Season ${activeSeason.data.title} sedang berjalan di luar Off Season.`;
   }else{periodLabel=`${activeSeason.data.title} belum memiliki periode Off Season.`}
  }
  setIsOffSeason(offSeason);setOffSeasonLabel(periodLabel);
  const err=[tax.error,division.error,team.error,valuation.error,assessment.error,drivers.error,aiTeams.error,aiDrivers.error,activeSeason.error].find(Boolean);
  if(err)setNotice(err.message);
  setTaxRules((tax.data||[]) as TaxRule[]);
  const nextDivisions=(division.data||[]).map((x:any)=>({...x,season:x.license_seasons})) as Division[];
  setDivisions(nextDivisions);setWealthSeasonId(current=>current||nextDivisions[0]?.season_id||"");
  setAssessments((assessment.data||[]) as WealthAssessment[]);
  const aiTeamIds=new Set((aiTeams.data||[]).map((row:any)=>String(row.team_id)));const aiDriverIds=new Set((aiDrivers.data||[]).map((row:any)=>String(row.member_id)));setTeams(((team.data||[]) as Team[]).map(row=>({...row,is_ai:aiTeamIds.has(row.id)})));
  setPersonalityDrivers(((drivers.data||[]) as Array<{id:string;character_name:string|null;member_code:string|null}>).map(row=>({...row,is_ai:aiDriverIds.has(row.id)})));setPersonalityDriverId(current=>current||drivers.data?.[0]?.id||"");
  setValuations((valuation.data||[]).map((x:any)=>({...x,team:x.teams})) as Valuation[]);
  setLoading(false);
 },[]);
 useEffect(()=>{void refresh()},[refresh]);

 const saveTax=async(e:FormEvent)=>{
  e.preventDefault();if(!supabase)return;
  const minimum=number(taxMinimum),rate=number(taxRate);
  if(!taxLabel.trim()||!Number.isFinite(minimum)||minimum<0||!Number.isFinite(rate)||rate<0||rate>100){setNotice("Periksa nama, ambang saldo, dan tarif pajak.");return}
  const scopeCount=taxRules.filter(r=>r.tax_type==="wealth"&&r.tax_scope===taxScope&&r.id!==editingTax).length;
  if(taxType==="wealth"&&scopeCount>=3){setNotice("Setiap kategori Wealth Tax hanya memiliki 3 tingkat. Edit atau hapus aturan yang ada.");return}
  setSaving(true);
  const payload={tax_type:taxType,tax_scope:taxType==="wealth"?taxScope:"member",label:taxLabel.trim(),minimum_base:minimum,rate_percent:rate,is_active:taxActive,updated_by:session.user.id,updated_at:new Date().toISOString()};
  const result=editingTax?await supabase.from("caleris_tax_rules").update(payload).eq("id",editingTax):await supabase.from("caleris_tax_rules").insert({...payload,created_by:session.user.id});
  setSaving(false);if(result.error){setNotice(result.error.message);return}
  setNotice("Aturan pajak tersimpan.");resetTax();await refresh();
 };
 const resetTax=()=>{setEditingTax(null);setTaxScope("member");setTaxLabel("");setTaxMinimum("");setTaxRate("");setTaxActive(true)};

 const editTax=(r:TaxRule)=>{setEditingTax(r.id);setTaxType(r.tax_type);setTaxScope(r.tax_scope||"member");setTaxLabel(r.label);setTaxMinimum(String(r.minimum_base));setTaxRate(String(r.rate_percent));setTaxActive(r.is_active)};
 const deleteTax=async(id:string)=>{if(!supabase||!window.confirm("Hapus aturan pajak ini?"))return;const {error}=await supabase.from("caleris_tax_rules").delete().eq("id",id);setNotice(error?.message||"Aturan dihapus.");await refresh()};


 const seasonOptions=Array.from(new Map(divisions.map(d=>[d.season_id,{id:d.season_id,title:d.season?.title||"Season"}])).values());
 const isValidWealthTierSet=(scope:"member"|"team")=>{
  const rows=taxRules.filter(r=>r.tax_type==="wealth"&&r.tax_scope===scope&&r.is_active).sort((x,y)=>x.minimum_base-y.minimum_base);
  return rows.length===3&&rows[0].rate_percent>0&&rows[1].rate_percent>rows[0].rate_percent&&rows[2].rate_percent>rows[1].rate_percent;
 };
 const wealthTaxReady=isValidWealthTierSet("member")&&isValidWealthTierSet("team");
 const runAIStage4Simulation=async()=>{
  if(!supabase||!stage4ActiveSeasonId)return;
  setSaving(true);setNotice("");setSimulationResult(null);
  const {data,error}=await supabase.rpc("admin_run_ai_population_simulation",{p_season_id:stage4ActiveSeasonId});
  setSaving(false);
  if(error){setNotice(error.message);return;}
  setSimulationResult(data as Record<string,any>);
  setNotice("AI Simulation selesai. Keputusan dan aktivitas tersimpan dalam audit.");
 };
 const runStage4SeasonReset=async()=>{
  if(!supabase||!stage4SeasonId)return;
  setSaving(true);setNotice("");setStage4Result(null);
  const {data,error}=await supabase.rpc("admin_run_ai_stage4_season_reset",{p_season_id:stage4SeasonId});
  setSaving(false);
  if(error){setNotice(error.message);return;}
  setStage4Result(data as Record<string,any>);
  setNotice("Season Reset berhasil diproses. Hasil tersimpan dengan idempotency per season.");
  await refresh();
 };
 const runWealthTax=async(action:"wealth_tax_assess"|"wealth_tax_collect")=>{
  if(!supabase||!wealthSeasonId)return;
  if(action==="wealth_tax_assess"&&!wealthTaxReady){setNotice("Aktifkan tepat 3 tingkat pada Member dan Team, dengan tarif yang meningkat pada setiap ambang.");return}
  setSaving(true);setNotice("");
  const {data,error}=await supabase.functions.invoke("economy-engine",{body:{action,seasonId:wealthSeasonId}});
  setSaving(false);
  if(error){setNotice(error.message);return}
  const result=(data as {result?:Record<string,unknown>})?.result||{};
  const message=action==="wealth_tax_assess"
   ? "Assessment dibuat: "+String(result.member_assessments_created??0)+" member, "+String(result.team_assessments_created??0)+" tim."
   : "Penagihan selesai: "+String(result.paid??0)+" lunas, "+String(result.insufficient_balance??0)+" saldo belum cukup, "+String(result.skipped??0)+" dilewati.";
  await refresh();
  setNotice(message);
 };

 const selectValuationTeam=(id:string)=>{setValuationTeamId(id);const team=teams.find(item=>item.id===id);setValuationBase(team?.base_valuation==null?"":String(team.base_valuation));};
 const saveBaseValuation=async()=>{
  if(!supabase||!valuationTeamId)return;
  const base=number(valuationBase);
  if(!Number.isFinite(base)||base<=0||Math.round(base*100)!==base*100){setNotice("Base Valuation harus lebih besar dari nol dan maksimal dua angka desimal.");return;}
  setSaving(true);setNotice("");
  const {error}=await supabase.rpc("admin_assess_team_valuation",{p_team_id:valuationTeamId,p_base_valuation:base,p_notes:"Admin-configured team base valuation"});
  setSaving(false);if(error){setNotice(error.message);return;}
  setNotice("Base Valuation disimpan dan snapshot terbaru dibuat · "+money(base));
  await refresh();
 };
 const recalculateValuation=async()=>{
  if(!supabase||!valuationTeamId)return;
  setSaving(true);setNotice("");
  const {data,error}=await supabase.rpc("admin_recalculate_team_valuation",{p_team_id:valuationTeamId,p_notes:"Admin-triggered system valuation refresh"});
  setSaving(false);
  if(error){setNotice(error.message);return;}
  const result=data as {team_score?:number;total_valuation?:number};
  setNotice("Valuasi sistem diperbarui · Score "+Number(result.team_score||0).toFixed(2)+"/100 · Final "+money(Number(result.total_valuation||0)));
  await refresh();
 };
 const loadPersonalityAudit=async()=>{
  if(!supabase||!personalityDriverId)return;
  setSaving(true);setNotice("");
  const {data,error}=await supabase.rpc("admin_get_personality_audit",{p_member_id:personalityDriverId});
  setSaving(false);
  if(error){setNotice(error.message);return;}
  setPersonalityAudit(data as Record<string,any>);setPersonalitySnapshotId("");
 };
 const recalculatePersonality=async()=>{
  if(!supabase||!personalityDriverId||!personalityReason.trim()){setNotice("Pilih Driver dan isi alasan recalculation.");return;}
  setSaving(true);setNotice("");
  const {data,error}=await supabase.rpc("admin_recalculate_personality",{p_member_id:personalityDriverId,p_reason:personalityReason.trim()});
  setSaving(false);
  if(error){setNotice(error.message);return;}
  await loadPersonalityAudit();
  setNotice("Personality berhasil dievaluasi ulang · "+String(data?.available?"Profil tersedia":"Profil tetap menunggu bukti minimum"));
 };
 const restorePersonality=async()=>{
  if(!supabase||!personalityDriverId||!personalitySnapshotId||!personalityReason.trim()){setNotice("Pilih snapshot dan isi alasan restore.");return;}
  setSaving(true);setNotice("");
  const {data,error}=await supabase.rpc("admin_restore_personality_snapshot",{p_member_id:personalityDriverId,p_snapshot_id:personalitySnapshotId,p_reason:personalityReason.trim()});
  setSaving(false);
  if(error){setNotice(error.message);return;}
  await loadPersonalityAudit();
  setNotice("Snapshot Personality dipulihkan · "+String(data?.evaluation_version||""));
 };
 const personalityStateHistory=(personalityAudit?.state_history||[]).filter((item:any)=>item.action==="updated"&&item.new_state&&item.evaluation_version==="personality-v1.0.0");
 const personalityProfile=personalityAudit?.profile||null;
 const personalityState=personalityAudit?.state||null;
 const personalityReadiness=personalityAudit?.readiness||{};
 const personalityCandidateEvidence=personalityAudit?.candidate_evidence||personalityAudit?.evidence||[];
 const personalityTraits=(personalityProfile?.traits||personalityState?.current_traits||personalityReadiness?.traits||{}) as Record<string,unknown>;
 const personalityReadinessReasons:Record<string,string>={
  minimum_data_not_met:"Belum memenuhi 5 race rounds atau 10 aktivitas terverifikasi.",
  insufficient_trait_coverage:"Belum ada minimal lima trait dengan tiga bukti masing-masing.",
  insufficient_source_diversity:"Bukti belum berasal dari minimal dua kelompok sumber.",
  low_evidence_confidence:"Tingkat keyakinan bukti masih di bawah batas minimum."
 };
 const personalityReadinessReason=personalityReadinessReasons[String(personalityReadiness?.unavailable_reason||"")]||"Belum ada hasil evaluasi.";
 const personalityTraitLabels:Record<string,string>={
  leadership:"Kepemimpinan (Leadership)",teamwork:"Kerja Sama (Teamwork)",ambition:"Ambisi (Ambition)",
  competitiveness:"Daya Saing (Competitiveness)",discipline:"Disiplin (Discipline)",
  professionalism:"Profesionalisme (Professionalism)",communication:"Komunikasi (Communication)",
  social_interaction:"Interaksi Sosial (Social Interaction)"
 };

 const divisionOptions=Array.from(new Map(divisions.map(d=>[d.division_key,d.division_name])).entries());
 const assignTeamTier=async(id:string,key:string)=>{if(!supabase)return;setSaving(true);const {error}=await supabase.rpc("admin_set_team_division",{p_team_id:id,p_division_key:key||null});setSaving(false);setNotice(error?.message||"Tier tim diperbarui.");await refresh()};
 return <section className="workspace ops-workspace">
  <Link className="back-link" to="/dashboard"><ArrowLeft size={16}/> Dashboard</Link>
  <header className="economy-heading"><div><span className="section-eyebrow">ADMIN CONTROL · OPERATIONS</span><h1>Operations Suite</h1><p>Konfigurasi Wealth Tax, sponsorship, valuasi, dan penetapan divisi tim.</p><div className="ops-admin-links"><Link className="text-link" to="/admin/operations-intelligence">Buka Operations Intelligence →</Link><Link className="text-link" to="/fia-panel/appeal-room">Buka Admin Appeal Room →</Link></div></div><span className="economy-admin-mark"><ShieldCheck size={16}/> ADMIN ONLY</span></header>
  <nav className="ops-tabs" aria-label="Operations modules">
   <button className={tab==="tax"?"active":""} onClick={()=>setTab("tax")}><Wallet size={16}/> Tax Rules</button>
   <button className={tab==="sponsors"?"active":""} onClick={()=>setTab("sponsors")}><Handshake size={16}/> Sponsor Pool</button>
   <button className={tab==="valuation"?"active":""} onClick={()=>setTab("valuation")}><Coins size={16}/> Team Valuation</button>
   <button className={tab==="divisions"?"active":""} onClick={()=>setTab("divisions")}><Layers size={16}/> Team Divisions</button>
   <button className={tab==="personality"?"active":""} onClick={()=>setTab("personality")}><Fingerprint size={16}/> Personality Audit</button>
   <button className={tab==="ai-stage4"?"active":""} onClick={()=>setTab("ai-stage4")}><RefreshCw size={16}/> AI Stage 4</button>
   <button className="ops-refresh" onClick={()=>void refresh()} disabled={loading}><RefreshCw size={15}/></button>
  </nav>
  {tab==="tax"&&<div className="ops-grid">
   <section className="economy-panel"><div className="economy-panel-heading"><div><span className="section-eyebrow">CONFIGURABLE TAX</span><h2>{editingTax?"Edit tax rule":"Tambah tax rule"}</h2></div></div>
    <form className="economy-form" onSubmit={saveTax}>
     <label>Jenis pajak<select value={taxType} onChange={()=>setTaxType("wealth")}><option value="wealth">Wealth Tax · saldo wallet</option></select></label>
     {taxType==="wealth"&&<label>Kategori Wealth Tax<select value={taxScope} onChange={e=>setTaxScope(e.target.value as "member"|"team")}><option value="member">Member · gabungan wallet personal</option><option value="team">Team · Team Wallet</option></select></label>}
     <label>Nama aturan<input value={taxLabel} onChange={e=>setTaxLabel(e.target.value)} required maxLength={100}/></label>
     <label>Ambang minimum (€)<input type="number" min="0" step="0.01" value={taxMinimum} onChange={e=>setTaxMinimum(e.target.value)} required/></label>
     <label>Tarif flat (%)<input type="number" min="0" max="100" step="0.0001" value={taxRate} onChange={e=>setTaxRate(e.target.value)} required/></label>
     <label className="economy-toggle"><input type="checkbox" checked={taxActive} onChange={e=>setTaxActive(e.target.checked)}/> Aktif</label>
     <p className="economy-form-hint">Tarif flat: sistem memilih satu tarif tertinggi dari ambang yang terlampaui dan menerapkannya ke seluruh saldo. Ambang Member dan Team berdiri sendiri; penagihan tidak menggabungkan wallet tim dengan wallet personal.</p>
     <div className="ops-actions"><button className="economy-primary-button" disabled={saving}><Save size={15}/> Simpan aturan</button>{editingTax&&<button type="button" className="economy-secondary-button" onClick={resetTax}>Batal</button>}</div>
    </form>
   </section>
   <section className="economy-panel"><div className="economy-panel-heading"><div><span className="section-eyebrow">TAX TABLE</span><h2>Aturan tersimpan</h2></div></div>
    {loading?"Memuat...":taxRules.length===0?<p className="economy-empty">Belum ada aturan. Tidak ada pajak otomatis sebelum Admin membuat dan mengaktifkan konfigurasi.</p>:<div className="ops-record-list">{taxRules.map(r=><article key={r.id}><div><strong>{r.label}</strong><small>{"Wealth Tax · "+(r.tax_scope==="team"?"Team":"Member")} · Ambang {money(r.minimum_base)} · Tarif {r.rate_percent}% · {r.is_active?"Aktif":"Nonaktif"}</small></div><div className="ops-record-actions"><button onClick={()=>editTax(r)}>Edit</button><button onClick={()=>void deleteTax(r.id)} aria-label="Hapus aturan"><Trash2 size={14}/></button></div></article>)}</div>}
    <p className="economy-form-hint">Ambang Member dan Team dikonfigurasi terpisah. Driver Transfer Tax sudah dihapus dari proses transfer.</p>
   </section>
   <section className="economy-panel"><div className="economy-panel-heading"><div><span className="section-eyebrow">WEALTH TAX PROCESSING</span><h2>Assessment & collection</h2></div></div>
    <div className="economy-form">
     <label>Season<select value={wealthSeasonId} onChange={e=>setWealthSeasonId(e.target.value)} required><option value="">Pilih season</option>{seasonOptions.map(s=><option key={s.id} value={s.id}>{s.title}</option>)}</select></label>
     <div className="ops-actions"><button type="button" className="economy-primary-button" disabled={saving||!wealthSeasonId||!wealthTaxReady} onClick={()=>void runWealthTax("wealth_tax_assess")}>Generate assessment</button><button type="button" className="economy-secondary-button" disabled={saving||!wealthSeasonId||!assessments.some(a=>a.season_id===wealthSeasonId&&a.status==="assessed")} onClick={()=>void runWealthTax("wealth_tax_collect")}>Collect tax</button></div>
     <p className="economy-form-hint">Tier aktif: Member {taxRules.filter(r=>r.tax_type==="wealth"&&r.tax_scope==="member"&&r.is_active).length}/3 · Team {taxRules.filter(r=>r.tax_type==="wealth"&&r.tax_scope==="team"&&r.is_active).length}/3. Setiap kategori harus memiliki tepat 3 tingkat aktif dan tarif meningkat sesuai ambang. Nilai ambang dan tarif tetap sepenuhnya editable. Assessment menyimpan snapshot saldo saat dijalankan. Collection hanya menagih assessment berstatus assessed dan tidak akan membuat saldo wallet negatif. Member dapat ditagih dari beberapa wallet personal secara berurutan.</p>
    </div>
    {assessments.filter(a=>!wealthSeasonId||a.season_id===wealthSeasonId).length===0?<p className="economy-empty">Belum ada assessment untuk season ini.</p>:<div className="ops-record-list">{assessments.filter(a=>!wealthSeasonId||a.season_id===wealthSeasonId).map(a=><article key={a.id}><div><strong>{a.target_kind==="member"?"Member":"Team"} · {(a.member_id||a.team_id||"").slice(0,8)}</strong><small>Saldo snapshot {money(a.wallet_balance_snapshot)} · Tarif {a.applied_rate}% · Pajak {money(a.tax_amount)} · {a.status.toUpperCase()}</small></div></article>)}</div>}
   </section>
  </div>}
  {tab==="sponsors"&&<div className="ops-grid">
   <section className="economy-panel">
    <div className="economy-panel-heading"><div><span className="section-eyebrow">CANONICAL SPONSOR MANAGEMENT</span><h2>Sponsor Management Center</h2></div></div>
    <p className="economy-form-hint">Pengelolaan Sponsor Pool, sponsor tier, budget, offer band, negosiasi, dan konfigurasi Brand Ecosystem dipusatkan di satu modul agar tidak ada jalur CRUD yang saling berbeda.</p>
    <div className="ops-actions"><Link className="economy-primary-button" to="/admin/sponsorship">Buka Sponsor Management Center</Link></div>
   </section>
   <section className="economy-panel">
    <div className="economy-panel-heading"><div><span className="section-eyebrow">READ-ONLY MONITORING</span><h2>Brand Ecosystem Monitoring</h2></div></div>
    <p className="economy-form-hint">Pantau status otomatisasi reputasi, fanbase, penawaran, kontrak, target, dan pembayaran tanpa membuat konfigurasi sponsor duplikat.</p>
    <div className="ops-actions"><Link className="economy-secondary-button" to="/admin/brand-ecosystem">Buka Brand Ecosystem Monitoring</Link></div>
   </section>
  </div>}
  {tab==="valuation"&&<div className="ops-grid">
   <section className="economy-panel"><div className="economy-panel-heading"><div><span className="section-eyebrow">SYSTEM VALUATION</span><h2>Base valuation otomatis</h2></div></div><p className="economy-form-hint">Base default Premio €120 juta dan Zwei €45 juta. Admin dapat menetapkan Base Valuation per tim; kalkulasi ulang berikutnya memakai nilai tersimpan. Snapshot historis tidak diubah.</p><div className="economy-form"><label>Team<select value={valuationTeamId} onChange={e=>selectValuationTeam(e.target.value)}><option value="">Pilih team</option>{teams.map(t=><option key={t.id} value={t.id}>{t.name}{t.is_ai?" · AI":""} · {t.division_key||"Unassigned"}</option>)}</select></label><label>Base Valuation (€)<input type="number" min="0.01" step="0.01" value={valuationBase} onChange={e=>setValuationBase(e.target.value)} placeholder="Masukkan base valuation" required/></label><div className="ops-actions"><button type="button" className="economy-primary-button" disabled={saving||!valuationTeamId} onClick={()=>void saveBaseValuation()}>Simpan Base Valuation</button><button type="button" className="economy-secondary-button" disabled={saving||!valuationTeamId} onClick={()=>void recalculateValuation()}>Recalculate saved valuation</button></div></div></section>
   
   <section className="economy-panel"><div className="economy-panel-heading"><div><span className="section-eyebrow">VALUATION HISTORY</span><h2>Snapshot valuasi</h2></div></div>
    {valuations.length===0?<p className="economy-empty">Belum ada penilaian tim.</p>:<div className="ops-record-list">{valuations.map(v=><article key={v.id}><div><strong><TeamProfileLink teamId={v.team_id} isAI={Boolean(teams.find(t=>t.id===v.team_id)?.is_ai)}>{v.team?.name||"Team"}</TeamProfileLink> · {money(v.total_valuation)}</strong><small>Base {money(Number(v.base_valuation||0))} · Score {Number(v.team_score||0).toFixed(2)}/100</small><small>{v.score_breakdown?"Komponen: "+Object.entries(v.score_breakdown).filter(([k])=>k!=="weights_normalized_from").map(([k,val]:[string,any])=>k.replaceAll("_"," ")+": "+(val?.score!=null?Number(val.score).toFixed(1)+"/100":money(Number(val?.amount||0)))).join(" · "):"Legacy snapshot · data historis dipertahankan"}</small></div><time>{new Date(v.assessed_at).toLocaleDateString("id-ID")}</time></article>)}</div>}
   </section>
  </div>}
  {tab==="divisions"&&<div className="ops-grid">
   <section className="economy-panel">
    <div className="economy-panel-heading"><div><span className="section-eyebrow">TEAM DIVISION CONTROL</span><h2>Penetapan divisi tim</h2></div><span className="economy-admin-mark"><ShieldCheck size={14}/> ADMIN ONLY</span></div>
    <p className="economy-form-hint">Tetapkan tier/division key global untuk setiap tim. Fitur ini hanya aktif selama Off Season. Selama Pre Season, seluruh Race Period, Break Balancing, dan End Season, perubahan divisi dikunci. Pilihan berasal dari divisi yang sudah dikonfigurasi di License Scoring Engine. Perubahan memperbarui <code>teams.division_key</code>; registrasi season tetap mengikuti workflow season yang berlaku.</p>
    {!isOffSeason&&<p className="economy-form-hint" role="status">{offSeasonLabel} Penetapan divisi hanya tersedia pada Off Season.</p>}
    {divisionOptions.length===0?<p className="economy-empty">Belum ada division key. Buat konfigurasi divisi terlebih dahulu di License Scoring Engine.</p>:<div className="ops-record-list">{teams.map(t=><article key={t.id}><div><strong><TeamProfileLink teamId={t.id} isAI={Boolean(t.is_ai)}>{t.name}</TeamProfileLink></strong><small>Divisi saat ini: {t.division_key||"Belum ditetapkan"}</small></div><select aria-label={`Divisi untuk ${t.name}`} value={t.division_key||""} onChange={e=>void assignTeamTier(t.id,e.target.value)} disabled={saving||!isOffSeason}><option value="">Belum ditetapkan</option>{divisionOptions.map(([key,name])=><option key={key} value={key}>{name} · {key}</option>)}</select></article>)}</div>}
    <p className="economy-form-hint">Perubahan disimpan melalui RPC admin terproteksi yang memvalidasi Off Season di database. Mengosongkan pilihan akan menghapus penetapan divisi global tim. Tidak ada data hasil, standings, atau kontrak yang diubah oleh kontrol ini.</p>
   </section>
  </div>}
  {tab==="personality"&&<div className="ops-grid">
   <section className="economy-panel">
    <div className="economy-panel-heading"><div><span className="section-eyebrow">PERSONALITY SYSTEM · ADMIN ONLY</span><h2>Driver audit & controls</h2></div><span className="economy-admin-mark"><ShieldCheck size={14}/> ADMIN ONLY</span></div>
    <div className="economy-form">
     <label>Driver<select value={personalityDriverId} onChange={e=>{setPersonalityDriverId(e.target.value);setPersonalityAudit(null);setPersonalitySnapshotId("");}}><option value="">Pilih Driver</option>{personalityDrivers.map(d=><option key={d.id} value={d.id}>{d.character_name||d.member_code||d.id}{(d as any).is_ai?" · AI":""} · {d.member_code||d.id.slice(0,8)}</option>)}</select></label>
     <div className="ops-actions"><button type="button" className="economy-primary-button" disabled={saving||!personalityDriverId} onClick={()=>void loadPersonalityAudit()}><History size={15}/> Muat audit</button></div>
     <label>Alasan recalculation / restore<textarea value={personalityReason} onChange={e=>setPersonalityReason(e.target.value)} rows={3} maxLength={500} placeholder="Wajib diisi untuk setiap tindakan Admin."/></label>
     <div className="ops-actions"><button type="button" className="economy-secondary-button" disabled={saving||!personalityDriverId||!personalityReason.trim()} onClick={()=>void recalculatePersonality()}>Recalculate dari sumber resmi</button></div>
     <label>Snapshot state untuk dipulihkan<select value={personalitySnapshotId} onChange={e=>setPersonalitySnapshotId(e.target.value)}><option value="">Pilih snapshot sebelumnya</option>{personalityStateHistory.map((item:any)=><option key={item.id} value={item.id}>{new Date(item.created_at).toLocaleString("id-ID")} · {item.action} · {item.evaluation_version}</option>)}</select></label>
     <div className="ops-actions"><button type="button" className="economy-secondary-button" disabled={saving||!personalityDriverId||!personalitySnapshotId||!personalityReason.trim()} onClick={()=>void restorePersonality()}>Restore snapshot</button></div>
     <p className="economy-form-hint">Admin dapat melihat bukti, meminta evaluasi ulang, dan memulihkan snapshot. Skor/archetype tidak dapat diedit manual. Setiap tindakan wajib memiliki alasan dan tercatat di audit.</p>
    </div>
   </section>
   <section className="economy-panel">
    <div className="economy-panel-heading"><div><span className="section-eyebrow">CURRENT PERSONALITY</span><h2>{personalityProfile?.archetype||"Belum tersedia"}</h2></div></div>
    {!personalityAudit?<p className="economy-empty">Pilih Driver lalu muat audit untuk melihat status dan bukti.</p>:<>
     <p className="economy-form-hint">Formula {personalityProfile?.evaluation_version||personalityState?.evaluation_version||personalityReadiness?.formula_version||"personality-v1.0.0"} · Confidence {personalityProfile?.confidence_score??personalityState?.confidence_score??personalityReadiness?.confidence_score??0}% · Trait coverage {personalityState?.trait_coverage??personalityReadiness?.trait_coverage??0}/8 · Evidence {personalityState?.evidence_count??personalityReadiness?.evidence_count??0} · Source groups {personalityState?.source_group_count??personalityReadiness?.source_group_count??0}</p>
     <p className="economy-form-hint">Readiness: {personalityReadiness?.available===true?"Siap dipublikasikan":personalityReadinessReason} · Candidate archetype: {String(personalityReadiness?.archetype||"Undetermined")}</p>
     <p className="economy-form-hint">Eligibility: {personalityReadiness?.verified_race_rounds??0}/5 race rounds · {personalityReadiness?.verified_career_activities??0}/10 aktivitas terverifikasi.</p>
     <p className="economy-form-hint">Active Traits: {(personalityProfile?.active_traits||[]).map((key:string)=>personalityTraitLabels[key]||key).join(", ")||"Belum dipublikasikan."}</p>
     <p className="economy-form-hint">{personalityProfile?"Skor profil aktif":"Skor kandidat internal, belum dipublikasikan."}</p>
     <div className="ops-record-list">{Object.entries(personalityTraits).map(([key,value])=><article key={key}><div><strong>{personalityTraitLabels[key]||key}</strong><small>Score {Number(value||0).toFixed(2)}/100</small></div></article>)}</div>
     <div className="economy-panel-heading"><div><span className="section-eyebrow">VERIFIED CANDIDATE EVIDENCE</span><h2>{personalityCandidateEvidence.length} evidence records</h2></div></div>
     {personalityCandidateEvidence.length===0?<p className="economy-empty">Belum ada evidence yang memenuhi aturan sumber resmi.</p>:<div className="ops-record-list">{personalityCandidateEvidence.slice(0,30).map((item:any)=><article key={item.trait_key+"-"+item.source_type+"-"+item.source_ref}><div><strong>{item.trait_key.replaceAll("_"," ")} · {item.evidence_score}/100</strong><small>{item.source_type} · {item.source_group} · {new Date(item.occurred_at).toLocaleDateString("id-ID")}</small></div></article>)}</div>}
     <p className="economy-form-hint">Rules: {(personalityAudit.evidence_rules||[]).length} · Archetype weights: {(personalityAudit.archetype_weights||[]).length} · State snapshots: {(personalityAudit.state_history||[]).length} · Evidence audit events: {(personalityAudit.evidence_audit||[]).length}</p>
    </>}
   </section>
  </div>}
  {tab==="ai-stage4"&&<div className="ops-grid">
   <section className="economy-panel">
    <div className="economy-panel-heading"><div><span className="section-eyebrow">AI POPULATION · STAGE 4</span><h2>Season Reset Control</h2></div><span className="economy-admin-mark"><ShieldCheck size={14}/> ADMIN ONLY</span></div>
    <p className="economy-form-hint">Seasonal Reset dan Global Reset dijalankan satu kali per season, hanya pada Off Season. Setiap season kelima otomatis memakai Global Reset. Proses mengunci season, mencatat perubahan atribut, dan mencegah bonus Development Points terduplikasi.</p>
    <div className="economy-form">
     <label>Season<select value={stage4SeasonId} onChange={e=>{setStage4SeasonId(e.target.value);setStage4Result(null)}}><option value="">Pilih season</option>{seasonOptions.map(s=><option key={s.id} value={s.id}>{s.title}</option>)}</select></label>
     <div className="ops-actions"><button type="button" className="economy-primary-button" disabled={saving||!stage4SeasonId} onClick={()=>void runStage4SeasonReset()}><RefreshCw size={15}/> Jalankan Season Reset</button></div>
     <p className="economy-form-hint">Season 1–4 dan kelipatannya selain 5: Seasonal Reset. Season 5, 10, 15, dan seterusnya: Global Reset, atribut kembali ke 50 dan setiap Team/Driver menerima +20 Development Points.</p>
    <div className="economy-panel-heading"><div><span className="section-eyebrow">ADMIN AI SIMULATION</span><h2>Run due activities</h2></div></div>
    <p className="economy-form-hint">Satu kali eksekusi memproses seluruh aktivitas AI yang sudah jatuh tempo, tanpa memajukan kalender. Interval dihitung dari activity weight dan trait personality masing-masing entitas. Aktivitas yang belum memiliki executor AI tervalidasi dicatat sebagai skipped, bukan dipaksakan lewat akun Human.</p>
    <div className="ops-actions"><button type="button" className="economy-secondary-button" disabled={saving||!stage4ActiveSeasonId} onClick={()=>void runAIStage4Simulation()}><RefreshCw size={15}/> Run AI Simulation</button></div>
    {simulationResult&&<div className="ops-record-list"><article><div><strong>SIMULATION · {String(simulationResult.phase||"").toUpperCase()}</strong><small>Decisions {String(simulationResult.decisions??0)} · Training started {String(simulationResult.training_started??0)} · Training completed {String(simulationResult.training_completed??0)} · Activities completed {String(simulationResult.activities_completed??0)} · Driver instant upgrades {String(simulationResult.driver_bonus_upgrades??0)} · Team instant upgrades {String(simulationResult.team_bonus_upgrades??0)} · AI Team recruitments {String(simulationResult.team_recruitments??0)} · Skipped {String(simulationResult.skipped??0)}</small></div></article></div>}
    </div>
    {stage4Result&&<div className="ops-record-list"><article><div><strong>{String(stage4Result.reset_mode||"").toUpperCase()} RESET · Season {String(stage4Result.season_number||"")}</strong><small>Team {String(stage4Result.teams_reset??0)} · Driver {String(stage4Result.drivers_reset??0)} · DP account awarded {String(stage4Result.development_point_accounts_awarded??0)} · +{String(stage4Result.development_points_per_entity??0)} DP/entity</small></div></article></div>}
   </section>
  </div>}
  {notice&&<div className="license-notice" role="status">{notice}</div>}
  <TeamMerchandise teamId={null} isOwner={false} isAdmin={true} />
  <AdminEngineMarket/>
  <div className="economy-security-note"><ShieldCheck size={17}/><p>Semua nilai disimpan sebagai konfigurasi/data operasional. Modul ini tidak mengaktifkan pungutan atau payout otomatis dan tidak mengubah ledger sampai workflow transaksinya disahkan.</p></div>
 </section>;
}
