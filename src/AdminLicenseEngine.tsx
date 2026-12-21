import {useCallback,useEffect,useMemo,useState} from "react";
import {CalendarDays,CheckCircle2,Flag,RefreshCw,ShieldCheck,Trophy} from "lucide-react";
import type {Session} from "@supabase/supabase-js";
import {Link} from "react-router-dom";
import {supabase} from "./lib/supabase";
import FIAAiScheduleAssistant from "./FIAAiScheduleAssistant";
import {buildCalerisSeasonPeriods,validateGlobalCircuitSchedule} from "./lib/caleris-season-calendar";

type Season={id:string;season_key:string;title:string;starts_on:string;ends_on:string;status:"draft"|"active"|"completed"};
type Division={id:string;season_id:string;division_key:string;division_name:string;status:string};
type Period={id:string;season_id:string;period_type:string;period_number:number|null;starts_on:string;ends_on:string};
type Round={id:string;season_division_id:string;round_number:number;circuit_id:string|null;circuit_name:string|null;circuit_country_code:string|null;race_starts_at:string;race_duration_minutes:number};
type Circuit={id:string;name:string;country_code:string};
type Config={config_key:string;payload:Record<string,number|string>;is_active:boolean};
type Notice={kind:"success"|"error";text:string};
type RaceSchedule=string[];
type RaceTimes=Record<string,string>;

const todayJakarta=()=>new Intl.DateTimeFormat("en-CA",{timeZone:"Asia/Jakarta",year:"numeric",month:"2-digit",day:"2-digit"}).format(new Date());
const moneyless=(value:number)=>Number(value||0).toLocaleString("id-ID");
const defaultSchedule=():RaceSchedule[]=>Array.from({length:5},()=>Array.from({length:5},()=>""));
const addDays=(date:string,days:number)=>{const d=new Date(date+"T00:00:00Z");d.setUTCDate(d.getUTCDate()+days);return d.toISOString().slice(0,10)};

export default function AdminLicenseEngine({session:_session}:{session:Session}){
 const [seasons,setSeasons]=useState<Season[]>([]);
 const [divisions,setDivisions]=useState<Division[]>([]);
 const [periods,setPeriods]=useState<Period[]>([]);
 const [rounds,setRounds]=useState<Round[]>([]);
 const [circuits,setCircuits]=useState<Circuit[]>([]);
 const [configs,setConfigs]=useState<Config[]>([]);
 const [schedule,setSchedule]=useState<RaceSchedule[]>(defaultSchedule);
 const [raceTimes,setRaceTimes]=useState<RaceTimes>({});
 const [raceDurations,setRaceDurations]=useState<Record<string,string>>({});
 const [startDate,setStartDate]=useState(todayJakarta());
 const [busy,setBusy]=useState(false);
 const [loading,setLoading]=useState(true);
 const [notice,setNotice]=useState<Notice|null>(null);

 const load=useCallback(async()=>{
  if(!supabase){setLoading(false);return}
  setLoading(true);
  const [s,d,p,r,cfg,ct,links]=await Promise.all([
   supabase.from("license_seasons").select("id,season_key,title,starts_on,ends_on,status").order("created_at",{ascending:false}),
   supabase.from("license_season_divisions").select("id,season_id,division_key,division_name,status"),
   supabase.from("season_calendar_periods").select("id,season_id,period_type,period_number,starts_on,ends_on").order("sort_order"),
   supabase.from("license_rounds").select("id,season_division_id,round_number,circuit_id,circuit_name,circuit_country_code,race_starts_at,race_duration_minutes"),
   supabase.from("caleris_configurations").select("config_key,payload,is_active").eq("category","license").eq("is_active",true),
   supabase.from("caleris_circuits").select("id,name,country_code").order("name"),
   supabase.from("season_period_rounds").select("period_id,round_id")
  ]);
  const error=s.error||d.error||p.error||r.error||cfg.error||ct.error||links.error;
  if(error)setNotice({kind:"error",text:error.message});
  setSeasons((s.data||[]) as Season[]);setDivisions((d.data||[]) as Division[]);
  setPeriods((p.data||[]) as Period[]);setRounds((r.data||[]) as Round[]);
  setConfigs((cfg.data||[]) as Config[]);setCircuits((ct.data||[]) as Circuit[]);
  // Preload the most recent season with a complete global circuit schedule.
  const sourceSeason=((s.data||[]).find(x=>x.status==="active")||(s.data||[]).find(x=>x.status==="completed")) as Season|undefined;
  if(sourceSeason){
   const sourceDivisions=(d.data||[]).filter(x=>x.season_id===sourceSeason.id);
   const sourcePeriods=(p.data||[]).filter(x=>x.season_id===sourceSeason.id&&x.period_type==="race_period").sort((a,b)=>(a.period_number||0)-(b.period_number||0));
   const sourceDivisionIds=new Set(sourceDivisions.map(x=>x.id));
   const sourceRoundIds=new Set((r.data||[]).filter(x=>sourceDivisionIds.has(x.season_division_id)).map(x=>x.id));
   const sourceLinks=(links.data||[]).filter(x=>sourceRoundIds.has(x.round_id));
   const sourcePremio=sourceDivisions.find(x=>x.division_key==="premio")||sourceDivisions[0];
   if(sourcePeriods.length===5&&sourcePremio){
    const nextSchedule=defaultSchedule();const nextTimes:RaceTimes={};const nextDurations:Record<string,string>={};
    sourcePeriods.forEach((period,index)=>{
     const roundIds=sourceLinks.filter(link=>link.period_id===period.id).map(link=>link.round_id);
     const periodRounds=(r.data||[]).filter(round=>roundIds.includes(round.id)&&round.season_division_id===sourcePremio.id).sort((a,b)=>a.round_number-b.round_number);
     const selected=periodRounds.map(round=>{
      if(round.circuit_id)return round.circuit_id;
      const match=(ct.data||[]).filter(c=>c.name===round.circuit_name&&c.country_code===round.circuit_country_code);
      return match.length===1?match[0].id:"";
     });
     if(selected.length===5&&selected.every(Boolean))nextSchedule[index]=selected;
     periodRounds.forEach(round=>{
      const dayIndex=round.round_number-1;
      if(round.race_starts_at)nextTimes[`${dayIndex}:premio`]=new Date(round.race_starts_at).toLocaleTimeString("en-GB",{timeZone:"Asia/Jakarta",hour:"2-digit",minute:"2-digit"});
      nextDurations[`${dayIndex}:premio`]=String(round.race_duration_minutes||90);
     });
     sourceDivisions.filter(x=>x.id!==sourcePremio.id).forEach(div=>{
      const divisionRounds=(r.data||[]).filter(round=>roundIds.includes(round.id)&&round.season_division_id===div.id);
      divisionRounds.forEach(round=>{
       const dayIndex=round.round_number-1;
       if(round.race_starts_at)nextTimes[`${dayIndex}:${div.division_key}`]=new Date(round.race_starts_at).toLocaleTimeString("en-GB",{timeZone:"Asia/Jakarta",hour:"2-digit",minute:"2-digit"});
       nextDurations[`${dayIndex}:${div.division_key}`]=String(round.race_duration_minutes||90);
      });
     });
    });
    if(nextSchedule.flat().filter(Boolean).length===25)setSchedule(nextSchedule);
    setRaceTimes(nextTimes);setRaceDurations(nextDurations);
   }
  }
  const officialSeasons=((s.data||[]) as Season[]).filter(x=>x.season_key.startsWith("caleris-masters-season-")).sort((a,b)=>b.starts_on.localeCompare(a.starts_on));
  const legacyActiveOrDraft=((s.data||[]) as Season[]).some(x=>!x.season_key.startsWith("ARCHIVED_QA_")&&!x.season_key.startsWith("caleris-masters-season-")&&(x.status==="active"||x.status==="draft"));
  if(officialSeasons.length){
   const latestOfficial=officialSeasons[0];
   const off=(p.data||[]).find(x=>x.season_id===latestOfficial.id&&x.period_type==="off_season");
   if(latestOfficial.status==="completed"&&off&&!legacyActiveOrDraft)setStartDate(addDays(off.ends_on,1));
   else{setStartDate("");setNotice({kind:"error",text:"Season sebelumnya belum completed/Off Season lengkap, atau masih ada season legacy aktif/draft. Selesaikan atau arsipkan melalui workflow resmi sebelum membuat season berikutnya."});}
  }else if(legacyActiveOrDraft){
   setStartDate("");setNotice({kind:"error",text:"Database masih memiliki season legacy aktif/draft. Jangan membuat Season 1 baru sebelum season tersebut diselesaikan atau diarsipkan melalui workflow resmi."});
  }else{
   setStartDate(todayJakarta());
  }  setLoading(false);
 },[]);
 useEffect(()=>{void load()},[load]);

 const hasPendingSeasonDraft=seasons.some(s=>!s.season_key.startsWith("ARCHIVED_QA_")&&s.status==="draft");
 const hasActiveLegacySeason=seasons.some(s=>!s.season_key.startsWith("ARCHIVED_QA_")&&!s.season_key.startsWith("caleris-masters-season-")&&s.status==="active");
 const legacySeasonBlock=hasPendingSeasonDraft||hasActiveLegacySeason;
 const scheduleValidation=useMemo(()=>validateGlobalCircuitSchedule(schedule,circuits.map(c=>c.id)),[schedule,circuits]);
 const totalCircuits=scheduleValidation.total;
 const scheduleReady=scheduleValidation.valid;
 const periodRows=useMemo(()=>buildCalerisSeasonPeriods(startDate||todayJakarta()),[startDate]);
 const duplicates=!scheduleValidation.unique;
 const timeKey=(dayIndex:number,division:string)=>`${dayIndex}:${division}`;
 const updateRaceTime=(dayIndex:number,division:string,value:string)=>setRaceTimes(prev=>({...prev,[timeKey(dayIndex,division)]:value}));
 const updateRaceDuration=(dayIndex:number,division:string,value:string)=>setRaceDurations(prev=>({...prev,[timeKey(dayIndex,division)]:value}));
 const updateCircuit=(period:number,slot:number,value:string)=>{
  setSchedule(prev=>prev.map((item,i)=>i===period?item.map((id,j)=>j===slot?value:id):item));
 };
 const createSeason=async()=>{
  if(!supabase||!startDate||!scheduleReady||duplicates)return;
  setBusy(true);setNotice(null);
  const payload=schedule.map((circuits,i)=>({period_number:i+1,circuits}));
  const raceSchedules=schedule.flatMap((period,periodIndex)=>period.map((_,slot)=>{
   const dayIndex=periodIndex*5+slot;
   const roundNumber=dayIndex+1;
   return (["premio","zwei"] as const).map(division=>({
    division_key:division,round_number:roundNumber,
    race_time:raceTimes[timeKey(dayIndex,division)]||"19:00",
    duration_minutes:Number(raceDurations[timeKey(dayIndex,division)]||90)
   }));
  }).flat());
  const {data,error}=await supabase.rpc("fia_create_caleris_season_atomic",{p_start_date:startDate,p_schedule:payload,p_race_schedules:raceSchedules});
  setBusy(false);
  if(error){setNotice({kind:"error",text:error.message});return}
  setNotice({kind:"success",text:String(data?.title||"Season CALERIS MASTERS berhasil dibuat")+". Kalender global 25 hari, 25 sirkuit unik, dan seluruh round divisi tersimpan dalam satu transaksi."});
  setSchedule(defaultSchedule());setRaceTimes({});setRaceDurations({});await load();
 };
 const config=(key:string)=>configs.find(x=>x.config_key===key)?.payload||{};
 const checkin=Number(config("scoring-daily-checkin").points||2);
 const inactivity=config("scoring-inactivity");
 const zweiWdc=config("scoring-wdc-zwei");const premioWdc=config("scoring-wdc-premio");
 const milestones=configs.filter(x=>x.config_key.startsWith("scoring-milestone-")).map(x=>({threshold:Number(x.payload.minimum_standings_points||0),points:Number(x.payload.license_points||0)})).filter(x=>x.threshold>0&&x.points>0).sort((a,b)=>a.threshold-b.threshold);

 return <section className="workspace license-engine">
  <Link className="back-link" to="/dashboard">← Dashboard</Link>
  <header className="page-heading"><span className="section-eyebrow">CALERIS MASTERS · FIA AUTOMATION</span><h1 className="page-title">Season & License Engine</h1><p className="page-description">Atur tanggal dan sirkuit kompetisi. Engine akan membentuk kalender, race round, standings, dan scoring lisensi secara otomatis.</p></header>

  <section className="license-setup-event">
   <div className="license-setup-event-main"><span className="section-eyebrow">OFFICIAL EVENT</span><h2>CALERIS MASTERS</h2><p>Motorsport Roleplay Championship</p></div>
   <div className="license-setup-division-grid">
    <article><span>TIER 1</span><strong>CALERIS PREMIO</strong><small>Premio · Division 1</small></article>
    <article><span>TIER 2</span><strong>CALERIS ZWEI</strong><small>Zwei · Division 2</small></article>
   </div>
  </section>

  <section className="workspace-card license-setup-create">
   <div className="section-title-row"><div><span className="section-eyebrow">SEASON SETUP</span><h2>Buat season & jadwal</h2></div><CalendarDays size={20}/></div>
   <p className="license-muted">Setiap Race Period tepat 5 hari dengan 5 sirkuit global. Satu sirkuit hanya boleh digunakan sekali dalam satu season dan dipakai bersama oleh seluruh divisi pada tanggal yang sama.</p>
   {seasons.some(x=>x.season_key.startsWith("caleris-masters-season-"))?
    <div className="license-setup-date"><span>Mulai Pre Season berikutnya · otomatis</span><strong>{startDate||"Menunggu season sebelumnya selesai dan kalender Off Season lengkap"}</strong></div>:
    legacySeasonBlock?
    <div className="license-setup-date"><span>Mulai Pre Season Season 1</span><strong>Menunggu penyelesaian/arsip season legacy</strong></div>:
    <label className="license-setup-date">Mulai Pre Season Season 1<input type="date" value={startDate} min={todayJakarta()} onChange={e=>setStartDate(e.target.value)}/></label>}
   <div className="license-schedule-summary">
    <span>Sirkuit terjadwal <strong>{totalCircuits}/25</strong></span><span>Pool tersedia <strong>{circuits.length}/25</strong></span><span><strong>12</strong> periode</span>
   </div>
   <FIAAiScheduleAssistant startDate={startDate} onApply={setSchedule}/>
   <div className="license-schedule-table-wrap">
    <table className="license-schedule-table">
     <thead><tr><th>Periode</th><th>Jadwal</th><th>Sirkuit global</th><th>Caleris Premio</th><th>Caleris Zwei</th></tr></thead>
     <tbody>
      {periodRows.map(({name,race:isRace,raceIndex,days,start,end})=>{
       return <tr key={name}>
        <td><strong>{name}</strong><small>{isRace?"5 hari · 5 sirkuit":name==="Pre Season"?"7 hari":name==="End Season"?"5 hari":name==="Off Season"?"7 hari":"2 hari"}</small></td>
        <td><span>{startDate?`${start} – ${end}`:"Menunggu tanggal awal season"}<small className="license-schedule-days">{days} hari</small></span></td>
        {isRace?<>
         <td><div className="license-circuit-select-list">
          {schedule[raceIndex].map((selected,slot)=>{
           const dayIndex=raceIndex*5+slot;
           const used=new Set(schedule.flat().filter((id,index)=>Boolean(id)&&index!==dayIndex));
           return <div className="license-circuit-select-row" key={slot}>
            <small>Hari {slot+1} · {startDate?addDays(start,slot):"Menunggu tanggal awal"}</small>
            <select value={selected} onChange={e=>updateCircuit(raceIndex,slot,e.target.value)}>
             <option value="">Pilih sirkuit</option>
             {circuits.map(c=><option key={c.id} value={c.id} disabled={used.has(c.id)}>{c.name} · {c.country_code}</option>)}
            </select>
           </div>
          })}
         </div></td>
         {(["premio","zwei"] as const).map(division=><td key={division}><div className="license-circuit-select-list">
          {schedule[raceIndex].map((_,slot)=>{
           const dayIndex=raceIndex*5+slot;
           return <div className="license-circuit-select-row" key={slot}>
            <small>Hari {slot+1}</small>
            <label className="license-race-time">Jam (GMT+7)<input type="time" value={raceTimes[timeKey(dayIndex,division)]||"19:00"} onChange={e=>updateRaceTime(dayIndex,division,e.target.value)}/></label>
            <label className="license-race-duration">Durasi (menit)<input type="number" min="1" max="600" value={raceDurations[timeKey(dayIndex,division)]||"90"} onChange={e=>updateRaceDuration(dayIndex,division,e.target.value)}/></label>
           </div>
          })}
         </div></td>)}
        </>:<td colSpan={3}><span className="license-muted">{name==="Pre Season"?"Registrasi roster & kontrak":name==="End Season"?"Final standings, WDC & payroll":"Masa balancing dan persiapan periode berikutnya"}</span></td>}
       </tr>
      })}
     </tbody>
    </table>
   </div>
   {hasPendingSeasonDraft&&<div className="license-notice error">Masih ada season berstatus draft, termasuk data legacy/testing. Selesaikan atau arsipkan melalui workflow resmi sebelum membuat season baru.</div>}
   {hasActiveLegacySeason&&<div className="license-notice error">Masih ada season legacy berstatus aktif. Selesaikan melalui lifecycle season sebelum membuat season baru.</div>}
   {circuits.length<25&&<div className="license-notice error">Circuit Pool baru memiliki {circuits.length}/25 sirkuit. Tambahkan minimal {25-circuits.length} sirkuit lagi sebelum season dapat dibuat.</div>}
   {totalCircuits>0&&totalCircuits!==25&&<div className="license-notice error">Jadwal harus berisi tepat 25 sirkuit: 5 sirkuit pada setiap Race Period.</div>}
   {duplicates&&<div className="license-notice error">Ada sirkuit yang dipilih lebih dari sekali. Setiap sirkuit hanya boleh digunakan satu kali dalam satu season secara global.</div>}
   <button className="action primary license-setup-submit" type="button" disabled={busy||loading||legacySeasonBlock||!startDate||!scheduleReady||duplicates} onClick={()=>void createSeason()}>{busy?"Membentuk jadwal & season...":"Buat Caleris Masters Season"}</button>
   {notice&&<div className={"license-notice "+notice.kind}>{notice.kind==="success"?<CheckCircle2 size={16}/>:<ShieldCheck size={16}/>} {notice.text}</div>}
  </section>

  <section className="license-setup-automation">
   <div className="section-title-row"><div><span className="section-eyebrow">CONNECTED ENGINES</span><h2>Semua berjalan otomatis</h2></div><ShieldCheck size={20}/></div>
   <div className="license-setup-flow">
    <article><Flag size={18}/><strong>Season & Division</strong><small>Premio dan Zwei dibuat otomatis</small></article>
    <article><CalendarDays size={18}/><strong>12-Period Calendar</strong><small>5 hari per Race Period, 25 sirkuit global dan 25 round per divisi</small></article>
    <article><Trophy size={18}/><strong>Race & Standings</strong><small>Hasil resmi mengisi poin klasemen kumulatif</small></article>
    <article><ShieldCheck size={18}/><strong>License Scoring</strong><small>Check-in, milestone, inactivity, dan WDC</small></article>
   </div>
  </section>

  <section className="workspace-card license-setup-scoring">
   <div className="section-title-row"><div><span className="section-eyebrow">ACTIVE SCORING RULES</span><h2>Scoring lisensi</h2></div><Trophy size={20}/></div>
   <div className="license-setup-score-grid">
    <article><small>RACE CHECK-IN</small><strong>+{checkin}</strong><span>poin lisensi per race</span></article>
    <article><small>INACTIVITY</small><strong>-{moneyless(Number(inactivity.penalty_points||10))}</strong><span>setiap {moneyless(Number(inactivity.absence_races||5))} race berturut-turut tanpa check-in</span></article>
    {milestones.map(x=><article key={x.threshold}><small>STANDINGS {moneyless(x.threshold)}</small><strong>+{moneyless(x.points)}</strong><span>poin lisensi otomatis</span></article>)}
    <article><small>WDC ZWEI · TIER 2</small><strong>+{moneyless(Number(zweiWdc.points||0))}</strong><span>bonus permanen, sekali seumur hidup</span></article>
    <article><small>WDC PREMIO · TIER 1</small><strong>+{moneyless(Number(premioWdc.points||0))}</strong><span>menggantikan nilai Zwei, bukan ditumpuk</span></article>
   </div>
   <p className="license-muted">Poin musiman di-reset saat season baru. WDC diberikan sekali seumur hidup: Zwei +25, lalu Premio +35 menggantikan nilai Zwei (tidak ditumpuk). Perubahan nilai tier memperbarui ledger WDC yang sudah ada. Tidak ada input standings atau final WDC manual.</p>
  </section>

  <section className="workspace-card license-setup-history">
   <div className="section-title-row"><div><span className="section-eyebrow">SEASON HISTORY</span><h2>Riwayat season</h2></div><button className="license-small-button" type="button" onClick={()=>void load()} disabled={loading}><RefreshCw size={14}/> Refresh</button></div>
   {loading?<p className="license-muted">Memuat season...</p>:seasons.length===0?<p className="license-muted">Belum ada season CALERIS MASTERS.</p>:seasons.map(s=>{
    const ds=divisions.filter(d=>d.season_id===s.id),ps=periods.filter(p=>p.season_id===s.id),rs=rounds.filter(r=>ds.some(d=>d.id===r.season_division_id));
    return <article className="license-setup-season-row" key={s.id}><div><strong>{s.title}</strong><small>{s.starts_on} – {s.ends_on} · {ds.length} divisi · {rs.length} race round · {ps.length}/12 periode</small></div><span className={"license-setup-status "+s.status}>{s.status==="active"?"ACTIVE":s.status==="draft"?"SCHEDULED":"COMPLETED"}</span></article>
   })}
  </section>
 </section>;
}
