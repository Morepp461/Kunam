import {useState} from "react";
import {BrainCircuit,CheckCircle2,RefreshCw,Sparkles} from "lucide-react";
import {supabase} from "./lib/supabase";

type Circuit={id:string;name:string;country_code:string};
type Change={round_number:number;period_number:number;day_number:number;race_date:string;previous_circuit:string;recommended_circuit:string;country_code:string};
type Recommendation={assistant:string;source_season_title:string|null;target_start_date:string|null;is_initial_schedule:boolean;changed_circuits:number;preserved_circuits:number;schedule:Array<{period_number:number;circuits:string[]}>;changes:Change[];recommendation_basis:string};

type Props={startDate:string;onApply?:(schedule:string[][])=>void};

const todayJakarta=()=>new Intl.DateTimeFormat("en-CA",{timeZone:"Asia/Jakarta",year:"numeric",month:"2-digit",day:"2-digit"}).format(new Date());

export default function FIAAiScheduleAssistant({startDate,onApply}:Props){
 const [changeCount,setChangeCount]=useState("2");
 const [busy,setBusy]=useState(false);
 const [notice,setNotice]=useState("");
 const [recommendation,setRecommendation]=useState<Recommendation|null>(null);
 const [circuits,setCircuits]=useState<Circuit[]>([]);
 const run=async()=>{
  if(!supabase)return;
  setBusy(true);setNotice("");setRecommendation(null);
  const [result,pool]=await Promise.all([
   supabase.rpc("fia_recommend_caleris_schedule",{p_start_date:startDate||todayJakarta(),p_change_count:Number(changeCount)}),
   supabase.from("caleris_circuits").select("id,name,country_code").order("name")
  ]);
  setBusy(false);
  if(result.error){setNotice(result.error.message);return}
  if(pool.error){setNotice(pool.error.message);return}
  setRecommendation(result.data as Recommendation);
  setCircuits((pool.data||[]) as Circuit[]);
 };
 const nameOf=(id:string)=>{const circuit=circuits.find(x=>x.id===id);return circuit?circuit.name+" · "+circuit.country_code:id};
 const apply=()=>{
  if(!recommendation||!onApply)return;
  onApply(recommendation.schedule.sort((a,b)=>a.period_number-b.period_number).map(x=>x.circuits));
  setNotice("Rekomendasi diterapkan ke draft jadwal. Periksa kembali 25 sirkuit sebelum membuat season.");
 };
 return <section className="workspace-card fia-ai-schedule-assistant">
  <div className="section-title-row"><div><span className="section-eyebrow">FIA INTELLIGENCE</span><h2><BrainCircuit size={19}/> FIA AI Schedule Assistant</h2></div><Sparkles size={20}/></div>
  <p className="license-muted">Menganalisis Circuit Pool dan kesinambungan jadwal. Untuk season pertama, AI menyusun baseline 25 sirkuit unik. Untuk season berikutnya, AI mempertahankan jadwal sebelumnya dan hanya menawarkan penggantian 1–3 sirkuit. FIA tetap memegang keputusan akhir.</p>
  <div className="fia-ai-schedule-controls">
   <label>Jumlah sirkuit yang boleh diganti
    <select value={changeCount} onChange={e=>setChangeCount(e.target.value)}>
     <option value="1">1 sirkuit</option><option value="2">2 sirkuit</option><option value="3">3 sirkuit</option>
    </select>
   </label>
   <button className="action primary" type="button" onClick={()=>void run()} disabled={busy||!startDate}>
    {busy?<><RefreshCw size={15}/> Menganalisis Circuit Pool...</>:<><Sparkles size={15}/> Buat rekomendasi jadwal</>}
   </button>
  </div>
  {notice&&<div className={"license-notice "+(notice.startsWith("Rekomendasi")?"success":"error")}>{notice}</div>}
  {recommendation&&<>
   <div className="fia-ai-schedule-summary">
    <span><strong>{recommendation.schedule.reduce((n,p)=>n+p.circuits.length,0)}</strong> sirkuit</span>
    <span><strong>{recommendation.is_initial_schedule?"—":recommendation.preserved_circuits}</strong> dipertahankan</span>
    <span><strong>{recommendation.changed_circuits}</strong> diganti</span>
    <span><strong>{recommendation.schedule.length}</strong> Race Period</span>
   </div>
   {recommendation.is_initial_schedule?<p className="license-muted">Baseline season pertama. Belum ada jadwal sebelumnya yang perlu dipertahankan.</p>:<div className="fia-ai-schedule-changes">
    <strong>Perubahan yang direkomendasikan</strong>
    {recommendation.changes.map(change=><div key={change.round_number}><span>R{String(change.round_number).padStart(2,"0")} · {change.race_date}</span><span>{change.previous_circuit} <b>→</b> {change.recommended_circuit} · {change.country_code}</span></div>)}
   </div>}
   <div className="fia-ai-schedule-periods">
    {recommendation.schedule.map(period=><div key={period.period_number}><strong>Race Period {period.period_number}</strong><span>{period.circuits.map(nameOf).join(" · ")}</span></div>)}
   </div>
   <p className="license-muted">{recommendation.recommendation_basis}</p>
   {onApply&&<button className="action primary" type="button" onClick={apply}><CheckCircle2 size={15}/> Terapkan rekomendasi ke draft jadwal</button>}
  </>}
 </section>;
}
