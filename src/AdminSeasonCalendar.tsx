import {useCallback,useEffect,useMemo,useState} from "react";
import {CalendarDays,RefreshCw,ShieldCheck} from "lucide-react";
import FullCalendar from "@fullcalendar/react";
import dayGridPlugin from "@fullcalendar/react/daygrid";
import timeGridPlugin from "@fullcalendar/react/timegrid";
import listPlugin from "@fullcalendar/react/list";
import interactionPlugin from "@fullcalendar/react/interaction";
import {supabase} from "./lib/supabase";
import FIAAiScheduleAssistant from "./FIAAiScheduleAssistant";
import "./season-calendar.css";

type Season={id:string;season_key:string;title:string;status:string;starts_on:string;ends_on:string};
type Division={id:string;season_id:string;division_name:string};
type Round={id:string;season_division_id:string;round_number:number;title:string;status:string;circuit_name:string|null;circuit_country_code:string|null};
type Period={id:string;season_id:string;period_type:string;period_number:number|null;title:string;starts_on:string;ends_on:string;sort_order:number};
type Mapping={id:string;period_id:string;season_division_id:string;round_id:string};
const labels:Record<string,string>={off_season:"Off Season",pre_season:"Pre Season",race_period:"Race Period",race_break:"Break Balancing",end_season:"End Season"};
const sequence=["pre_season","race_period","race_break","race_period","race_break","race_period","race_break","race_period","race_break","race_period","end_season","off_season"];
const addDays=(date:string,days:number)=>{const d=new Date(date+"T00:00:00Z");d.setUTCDate(d.getUTCDate()+days);return d.toISOString().slice(0,10)};
const todayJakarta=()=>new Intl.DateTimeFormat("en-CA",{timeZone:"Asia/Jakarta",year:"numeric",month:"2-digit",day:"2-digit"}).format(new Date());

export default function AdminSeasonCalendar(){
 const [seasons,setSeasons]=useState<Season[]>([]),[divisions,setDivisions]=useState<Division[]>([]);
 const [rounds,setRounds]=useState<Round[]>([]),[periods,setPeriods]=useState<Period[]>([]),[allPeriods,setAllPeriods]=useState<Period[]>([]),[mappings,setMappings]=useState<Mapping[]>([]);
 const [seasonId,setSeasonId]=useState(""),[rescheduleStart,setRescheduleStart]=useState("");
 const [showReschedule,setShowReschedule]=useState(false),[busy,setBusy]=useState(false),[loading,setLoading]=useState(true);
 const [notice,setNotice]=useState<{kind:"success"|"error";text:string}|null>(null);
 const load=useCallback(async()=>{
  if(!supabase){setLoading(false);return}
  setLoading(true);
  const [s,d,r]=await Promise.all([
   supabase.from("license_seasons").select("id,season_key,title,status,starts_on,ends_on").order("created_at",{ascending:false}),
   supabase.from("license_season_divisions").select("id,season_id,division_name").order("created_at"),
   supabase.from("license_rounds").select("id,season_division_id,round_number,title,status,circuit_name,circuit_country_code").order("round_number")
  ]);
  const error=s.error||d.error||r.error;if(error)setNotice({kind:"error",text:error.message});
  setSeasons((s.data||[]) as Season[]);setDivisions((d.data||[]) as Division[]);setRounds((r.data||[]) as Round[]);
  const next=seasonId||s.data?.find(x=>x.status==="active")?.id||s.data?.find(x=>x.status==="draft")?.id||s.data?.[0]?.id||"";
  if(!seasonId&&next)setSeasonId(next);
  if(next){
   const [p,m]=await Promise.all([
    supabase.from("season_calendar_periods").select("id,season_id,period_type,period_number,title,starts_on,ends_on,sort_order").order("sort_order"),
    supabase.from("season_period_rounds").select("id,period_id,season_division_id,round_id")
   ]);
   if(p.error||m.error)setNotice({kind:"error",text:p.error?.message||m.error?.message||"Gagal memuat kalender."});
   setAllPeriods((p.data||[]) as Period[]);
   setPeriods(((p.data||[]) as Period[]).filter(period=>period.season_id===next));
   setMappings((m.data||[]) as Mapping[]);
   setRescheduleStart(s.data?.find(x=>x.id===next)?.starts_on||"");
  }else{setPeriods([]);setMappings([]);setRescheduleStart("")}
  setLoading(false);
 },[seasonId]);
 useEffect(()=>{void load()},[load]);
 const activeSeason=seasons.find(s=>s.id===seasonId);
 const seasonDivisions=useMemo(()=>divisions.filter(d=>d.season_id===seasonId),[divisions,seasonId]);
 const seasonRounds=useMemo(()=>rounds.filter(r=>seasonDivisions.some(d=>d.id===r.season_division_id)),[rounds,seasonDivisions]);
 const hasCalendar=periods.length>0;
 const validCalendar=periods.length===12&&periods.every((p,i)=>p.period_type===sequence[i]&&(p.period_type!=="race_period"||Math.round((new Date(p.ends_on+"T00:00:00Z").getTime()-new Date(p.starts_on+"T00:00:00Z").getTime())/86400000)+1===5));
 const officialSeasons=useMemo(()=>seasons.filter(s=>s.season_key.startsWith("caleris-masters-season-")).sort((a,b)=>a.starts_on.localeCompare(b.starts_on)),[seasons]);
 const isFirstOfficialSeason=Boolean(activeSeason&&officialSeasons[0]?.id===activeSeason.id);
 const latestOfficialSeason=officialSeasons[officialSeasons.length-1];
 const latestOfficialOff=latestOfficialSeason?allPeriods.find(p=>p.season_id===latestOfficialSeason.id&&p.period_type==="off_season"):undefined;
 const assistantStartDate=latestOfficialOff?addDays(latestOfficialOff.ends_on,1):todayJakarta();
 const calendarEvents=useMemo(()=>periods.map(p=>{
  const end=new Date(p.ends_on+"T00:00:00Z");end.setUTCDate(end.getUTCDate()+1);
  const colors:Record<string,string>={pre_season:"#a67c45",race_period:"#9b3037",race_break:"#66717d",end_season:"#94753c",off_season:"#536b5d"};
  return {id:p.id,title:p.title||labels[p.period_type]||p.period_type,start:p.starts_on,end:end.toISOString().slice(0,10),allDay:true,backgroundColor:colors[p.period_type]||"#555",borderColor:colors[p.period_type]||"#555",startEditable:activeSeason?.status==="draft"&&isFirstOfficialSeason&&p.period_type==="pre_season",durationEditable:false,extendedProps:{periodType:p.period_type}};
 }),[periods,activeSeason?.status,isFirstOfficialSeason]);
 const handleCalendarEventDrop=async(info:any)=>{
  if(info.event.extendedProps.periodType!=="pre_season"||activeSeason?.status!=="draft"||!isFirstOfficialSeason||!supabase){info.revert();return;}
  const nextStart=info.event.startStr.slice(0,10);
  setBusy(true);setNotice(null);
  const {error}=await supabase.rpc("fia_reschedule_season_calendar",{p_season_id:seasonId,p_start_date:nextStart});
  setBusy(false);
  if(error){info.revert();setNotice({kind:"error",text:error.message});return;}
  setNotice({kind:"success",text:"Tanggal Pre Season diperbarui. Seluruh 12 periode dihitung ulang oleh kalender resmi."});
  await load();
 };
 const saveReschedule=async()=>{
  if(!supabase||!seasonId||!rescheduleStart)return;
  if(!isFirstOfficialSeason){setNotice({kind:"error",text:"Tanggal season berikutnya dikunci otomatis berdasarkan Off Season sebelumnya."});return;}
  setBusy(true);setNotice(null);
  const {error}=await supabase.rpc("fia_reschedule_season_calendar",{p_season_id:seasonId,p_start_date:rescheduleStart});
  setBusy(false);
  if(error){setNotice({kind:"error",text:error.message});return}
  setNotice({kind:"success",text:"Seluruh tanggal 12 periode berhasil dihitung ulang otomatis."});
  setShowReschedule(false);await load();
 };
 return <section className="workspace season-calendar">
  <header className="season-calendar-heading"><div><span className="section-eyebrow">CALERIS MASTERS · SEASON OPERATIONS</span><h1>Season Calendar</h1><p>Kalender global 12 periode dengan 25 hari balapan. Semua divisi memakai sirkuit dan tanggal yang sama.</p></div><span><ShieldCheck size={16}/> AUTOMATED</span></header>
  {notice&&<div className={"season-calendar-notice "+notice.kind}>{notice.text}</div>}
  <section className="season-calendar-card">
   <label>Season<select value={seasonId} onChange={e=>{setSeasonId(e.target.value);setPeriods([]);setMappings([]);setShowReschedule(false)}}><option value="">Pilih season</option>{seasons.map(s=><option key={s.id} value={s.id}>{s.title} · {s.status}</option>)}</select></label>
   {activeSeason&&<p className="season-calendar-muted">Season window: {activeSeason.starts_on} sampai {activeSeason.ends_on} · Status: {activeSeason.status}</p>}
   <div className="season-calendar-visual" aria-label="Kalender visual season" hidden={!validCalendar}>
    <div className="season-calendar-visual-heading"><div><span className="section-eyebrow">VISUAL SEASON SCHEDULE</span><h2>Kalender Kompetisi</h2><p>Hanya Season 1 yang dapat digeser saat masih draft. Tanggal seluruh season berikutnya mengikuti Off Season sebelumnya secara otomatis.</p></div><span>{activeSeason?.status==="draft"?"DRAFT EDITABLE":"READ ONLY"}</span></div>
    <FullCalendar plugins={[dayGridPlugin,timeGridPlugin,listPlugin,interactionPlugin]} initialView="dayGridMonth" initialDate={activeSeason?.starts_on} headerToolbar={{left:"prev,next today",center:"title",right:"dayGridMonth,timeGridWeek,listMonth"}} height="auto" events={calendarEvents} editable={activeSeason?.status==="draft"&&isFirstOfficialSeason} eventDurationEditable={false} eventDrop={handleCalendarEventDrop} dayMaxEvents={3} />
   </div>
   {!loading&&!hasCalendar&&<div className="season-calendar-notice error">Season ini belum memiliki kalender otomatis. Season legacy tidak diubah; gunakan setup season baru untuk membuat kalender lengkap.</div>}
   {loading?<p className="season-calendar-muted">Memuat kalender...</p>:hasCalendar&&<div className="season-calendar-periods">{periods.map(p=><article key={p.id} className="season-calendar-period">
    <div className="season-calendar-period-main"><span>{labels[p.period_type]}{p.period_number?" "+p.period_number:""}</span><strong>{p.title}</strong><small>{p.starts_on} → {p.ends_on} · {Math.round((new Date(p.ends_on+"T00:00:00Z").getTime()-new Date(p.starts_on+"T00:00:00Z").getTime())/86400000)+1} hari</small>
     {p.period_type==="race_period"&&seasonDivisions.map(d=><small key={d.id}>{d.division_name}: {seasonRounds.filter(r=>mappings.some(m=>m.period_id===p.id&&m.season_division_id===d.id&&m.round_id===r.id)).sort((a,b)=>a.round_number-b.round_number).map(r=>"R"+r.round_number+" · "+(r.circuit_name||r.title)).join(" · ")}</small>)}
    </div>
   </article>)}</div>}
   {hasCalendar&&!validCalendar&&<div className="season-calendar-notice error">Struktur kalender legacy tidak sesuai urutan 12 periode CALERIS. Data historis tidak ditimpa otomatis.</div>}
   {validCalendar&&activeSeason?.status==="draft"&&isFirstOfficialSeason&&<div className="season-calendar-reschedule">
    {!showReschedule?<button className="season-calendar-reschedule-button" onClick={()=>{setRescheduleStart(activeSeason.starts_on);setShowReschedule(true)}}><RefreshCw size={14}/> Reschedule seluruh kalender</button>:<>
     <label>Tanggal mulai Pre Season<input type="date" value={rescheduleStart} onChange={e=>setRescheduleStart(e.target.value)}/></label>
     <button disabled={busy||!rescheduleStart} onClick={()=>void saveReschedule()}>{busy?"Menghitung...":"Hitung ulang tanggal"}</button>
     <button className="quiet" disabled={busy} onClick={()=>setShowReschedule(false)}>Batal</button>
    </>}
   </div>}
   {validCalendar&&activeSeason?.status==="draft"&&!isFirstOfficialSeason&&<p className="season-calendar-muted">Tanggal season ini mengikuti kalender Off Season sebelumnya dan tidak dapat diatur manual.</p>}
  </section>
  <FIAAiScheduleAssistant startDate={assistantStartDate}/>
  <section className="season-calendar-card">
   <div className="season-calendar-subhead"><div><span className="section-eyebrow">AUTOMATED STRUCTURE</span><h2>Struktur kompetisi</h2></div><CalendarDays size={20}/></div>
   <div className="season-calendar-structure"><article><strong>12</strong><span>Periode season</span></article><article><strong>5</strong><span>Race Period</span></article><article><strong>25</strong><span>Hari balapan global</span></article><article><strong>25</strong><span>Sirkuit unik</span></article></div>
   <p className="season-calendar-muted">Setiap Race Period berlangsung tepat 5 hari dan berisi 5 sirkuit berbeda. Satu sirkuit digunakan satu kali per season secara global; seluruh divisi menjalankan round pada tanggal dan sirkuit yang sama. Pre Season tetap 7 hari, setiap Break Balancing 2 hari, End Season 5 hari, dan Off Season 7 hari.</p>
   <p className="season-calendar-muted">Roster, kontrak, klasifikasi race, standings, milestone lisensi, inactivity, WDC, payroll, dan proses akhir season tetap memakai engine masing-masing yang terhubung pada ID season yang sama.</p>
  </section>
  <div className="license-engine-footer"><button className="license-small-button" onClick={()=>void load()} disabled={loading||busy}><RefreshCw size={14}/> Refresh data</button><span>{seasonDivisions.length} divisi · {seasonRounds.length} race round · {periods.length}/12 periode</span></div>
 </section>;
}
