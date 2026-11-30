import {useCallback,useEffect,useMemo,useState} from "react";
import {ArrowDown,ArrowUp,Check,ChevronDown,ChevronUp,Flag,LoaderCircle,Save} from "lucide-react";
import {supabase} from "./lib/supabase";
import RaceOCR from "./RaceOCR";
import type {RaceOCREntry,RaceOCRDriver,RaceOCRTeam} from "./lib/race-result-ocr";

type Division={id:string;season_id:string;division_key:string;division_name:string;season_title:string};
type Driver=RaceOCRDriver & {teamName:string;teamId:string;teamColor:string};
type Entry=RaceOCREntry & {teamId:string;teamColor:string;penaltySeconds:string;penaltyCount:string;penaltyPoints:string;warnings:string;pointsDeduction:string;pitStops:string;out:boolean};
type SessionType="qualification"|"sprint"|"race";
const SESSION_LABEL:Record<SessionType,string>={qualification:"Qualification",sprint:"Sprint",race:"Race"};
const emptyEntry=(d:Driver,index:number):Entry=>({memberId:d.id,driverName:d.character_name||"Unknown Driver",teamName:d.teamName,teamId:d.teamId,teamColor:d.teamColor,driverNumber:"",country:d.nationality||"",flag:"",gridPosition:String(index+1),status:"finished",position:"",timeOrLaps:"",gap:"",fastestLap:"",stints:[],penaltySeconds:"0",penaltyCount:"0",penaltyPoints:"0",warnings:"0",pointsDeduction:"0",pitStops:"0",out:false});
const parseTime=(v:string)=>{const p=v.trim().replace(",",".").split(":");if(!p.length||p.some(x=>!/^\d+(\.\d+)?$/.test(x)))return null;return p.reduce((n,x)=>n*60+Number(x),0)};
const sortGrid=(a:Entry,b:Entry)=>Number(a.gridPosition||999)-Number(b.gridPosition||999);
export default function RaceWeekendInput(){
 const [divisions,setDivisions]=useState<Division[]>([]),[divisionId,setDivisionId]=useState(""),[round,setRound]=useState("1"),[sessionType,setSessionType]=useState<SessionType>("qualification");
 const [entries,setEntries]=useState<Entry[]>([]),[drivers,setDrivers]=useState<Driver[]>([]),[teams,setTeams]=useState<RaceOCRTeam[]>([]);
 const [loading,setLoading]=useState(false),[saving,setSaving]=useState(false),[message,setMessage]=useState(""),[error,setError]=useState("");
 const [poleTime,setPoleTime]=useState(""),[fastestDriver,setFastestDriver]=useState(""),[dotd,setDotd]=useState(""),[pointsPercent,setPointsPercent]=useState("100");
 const [expanded,setExpanded]=useState<string|null>(null),[hasQualification,setHasQualification]=useState(false),[confirmed,setConfirmed]=useState(false);
 const division=divisions.find(x=>x.id===divisionId);
 const ordered=useMemo(()=>[...entries].sort(sortGrid),[entries]);
 const update=(id:string,patch:Partial<Entry>)=>setEntries(rows=>rows.map(row=>row.memberId===id?{...row,...patch}:row));
 const loadDivisions=useCallback(async()=>{
  if(!supabase)return;
  const {data,error}=await supabase.from("license_season_divisions").select("id,season_id,division_key,division_name,license_seasons!inner(title,status)").eq("license_seasons.status","active").order("division_name");
  if(error){setError(error.message);return}
  setDivisions((data||[]).map((x:any)=>({id:x.id,season_id:x.season_id,division_key:x.division_key,division_name:x.division_name,season_title:x.license_seasons?.title||"Active Season"})));
 },[]);
 useEffect(()=>{void loadDivisions()},[loadDivisions]);
 const loadRoster=useCallback(async()=>{
  if(!supabase||!division){setEntries([]);return}
  setLoading(true);setError("");setMessage("");
  const {data:seasonRows,error:seasonError}=await supabase.from("license_season_members").select("member_id").eq("season_division_id",division.id).eq("season_id",division.season_id).eq("is_hiatus",false);
  if(seasonError){setError(seasonError.message);setLoading(false);return}
  const memberIds=(seasonRows||[]).map((x:any)=>x.member_id);
  if(!memberIds.length){setEntries([]);setDrivers([]);setTeams([]);setLoading(false);setError("Belum ada Driver terdaftar pada divisi dan season ini.");return}
  const {data:memberRows,error:memberError}=await supabase.from("caleris_member_directory").select("id,character_name,team_id,role,nationality").in("id",memberIds).eq("role","Driver").order("character_name");
  if(memberError){setError(memberError.message);setLoading(false);return}
  const teamIds=[...new Set((memberRows||[]).map((x:any)=>x.team_id).filter(Boolean))];
  const {data:teamRows,error:teamError}=await supabase.from("caleris_team_directory").select("id,name,main_color,secondary_color").in("id",teamIds).order("name");
  if(teamError){setError(teamError.message);setLoading(false);return}
  const teamMap=new Map((teamRows||[]).map((t:any)=>[t.id,t]));
  const roster:Driver[]=(memberRows||[]).map((m:any)=>{const t=teamMap.get(m.team_id) as any;return {id:m.id,character_name:m.character_name,team_id:m.team_id,nationality:m.nationality||null,teamId:m.team_id,teamName:t?.name||"Unassigned",teamColor:t?.main_color||t?.secondary_color||"#777"}});
    setDrivers(roster);setTeams((teamRows||[]).map((t:any)=>({id:t.id,name:t.name})));
  let initial=roster.map(emptyEntry);
  if(sessionType==="race"){
   const {data:q}=await supabase.from("caleris_race_input_sessions").select("entries,status").eq("division_id",division.id).eq("season_id",division.season_id).eq("round_number",Number(round)).eq("session_type","qualification").maybeSingle();
   setHasQualification(Boolean(q&&q.status==="confirmed"));
   if(q&&q.status==="confirmed"&&Array.isArray(q.entries)){const qRows=q.entries as Entry[];initial=initial.map(row=>{const qualified=qRows.find(x=>x.memberId===row.memberId);return qualified?{...row,gridPosition:qualified.position||qualified.gridPosition}:row}).sort(sortGrid).map((row,i)=>({...row,gridPosition:String(i+1)}))}
  }else{
   const {data:q}=await supabase.from("caleris_race_input_sessions").select("id,status").eq("division_id",division.id).eq("season_id",division.season_id).eq("round_number",Number(round)).eq("session_type","qualification").maybeSingle();
   setHasQualification(Boolean(q&&q.status==="confirmed"));
  }
  const {data:saved}=await supabase.from("caleris_race_input_sessions").select("entries,metadata,status").eq("division_id",division.id).eq("season_id",division.season_id).eq("round_number",Number(round)).eq("session_type",sessionType).maybeSingle();
  if(saved&&Array.isArray(saved.entries))initial=saved.entries as Entry[];
  setEntries(initial);setConfirmed(saved?.status==="confirmed");const meta=(saved?.metadata||{}) as any;setPoleTime(meta.poleTime||"");setFastestDriver(meta.fastestDriver||"");setDotd(meta.dotd||"");setPointsPercent(String(meta.pointsPercent??100));
  setLoading(false);
 },[division,round,sessionType]);
 useEffect(()=>{void loadRoster()},[loadRoster]);
 const reorder=(id:string,delta:number)=>setEntries(rows=>{const sorted=[...rows].sort(sortGrid),i=sorted.findIndex(x=>x.memberId===id),j=i+delta;if(i<0||j<0||j>=sorted.length)return rows;[sorted[i],sorted[j]]=[sorted[j],sorted[i]];return sorted.map((x,index)=>({...x,gridPosition:String(index+1)}))});
 const validate=()=>{
  if(!division)return "Pilih divisi terlebih dahulu.";
  if(!Number.isInteger(Number(round))||Number(round)<1)return "Nomor round harus lebih dari 0.";
  if(!entries.length)return "Roster Driver kosong.";
  if(sessionType==="race"&&!hasQualification)return "Race belum bisa diinput. Simpan Qualification terlebih dahulu.";
  const ids=new Set(entries.map(x=>x.memberId));if(ids.size!==entries.length)return "Ada Driver duplikat.";
  const positions=entries.filter(x=>!x.out&&x.status==="finished").map(x=>Number(x.position)).filter(Boolean);
  if(positions.some(x=>!Number.isInteger(x)||x<1)||new Set(positions).size!==positions.length)return "Posisi finish harus unik dan lebih dari nol.";
  for(const row of entries){if(row.status==="finished"&&!row.out&&row.timeOrLaps&&!parseTime(row.timeOrLaps))return "Format waktu tidak valid: "+row.driverName;if(row.penaltySeconds&&Number(row.penaltySeconds)<0)return "Penalti tidak boleh negatif."}
  if(sessionType==="qualification"&&!poleTime.trim())return "Pole laptime wajib diisi untuk Qualification.";
  return "";
 };
 const confirmQualification=async()=>{
  if(!supabase||!division||sessionType!=="qualification")return;
  const invalid=validate();if(invalid){setError(invalid);return}
  const positions=ordered.map(x=>Number(x.position));
  if(positions.some(x=>!Number.isInteger(x)||x<1)||new Set(positions).size!==ordered.length||Math.min(...positions)!==1||Math.max(...positions)!==ordered.length){setError("Posisi Qualification wajib lengkap, unik, dan berurutan mulai P1.");return}
  setSaving(true);setError("");setMessage("");
  const payload=ordered.map(x=>({...x,position:String(Number(x.position))}));
  const {error}=await supabase.rpc("fia_confirm_qualification_input",{p_division_id:division.id,p_season_id:division.season_id,p_round_number:Number(round),p_entries:payload,p_metadata:{poleTime,fastestDriver,updatedAt:new Date().toISOString()}});
  setSaving(false);if(error){setError(error.message);return}
  setConfirmed(true);setHasQualification(true);setMessage("Qualification resmi dikonfirmasi. Hasil terkunci dan starting grid Race diperbarui.");
 };
 const save=async()=>{
  if(!supabase||!division)return;const invalid=validate();if(invalid){setError(invalid);return}
  setSaving(true);setError("");setMessage("");
  const payload={division_id:division.id,season_id:division.season_id,round_number:Number(round),session_type:sessionType,status:"draft",entries:ordered,metadata:{poleTime,fastestDriver,dotd,pointsPercent,updatedAt:new Date().toISOString()},updated_at:new Date().toISOString()};
  const {error}=await supabase.from("caleris_race_input_sessions").upsert(payload,{onConflict:"division_id,season_id,round_number,session_type"});
  setSaving(false);if(error){setError(error.message);return}
  if(sessionType==="qualification")setHasQualification(true);
  setMessage(SESSION_LABEL[sessionType]+" berhasil disimpan sebagai draft.");
 };
 return <main className="race-weekend-input">
  <header className="race-weekend-heading"><div><span className="section-eyebrow">FIA · RACE WEEKEND CONTROL</span><h1>Race Input</h1><p>Roster divisi dimuat otomatis. Isi klasifikasi, status, waktu, dan penalti pada setiap sesi.</p></div><span className="race-weekend-live"><i/> {confirmed?"OFFICIAL · CONFIRMED":"DRAFT WORKSPACE"}</span></header>
  <section className="race-weekend-selector">
   <label>DIVISION<select value={divisionId} onChange={e=>setDivisionId(e.target.value)}><option value="">Pilih divisi aktif</option>{divisions.map(d=><option key={d.id} value={d.id}>{d.division_name}</option>)}</select></label>
   <label>ROUND<input type="number" min="1" value={round} onChange={e=>setRound(e.target.value)}/></label>
   <label>SESSION<select value={sessionType} onChange={e=>setSessionType(e.target.value as SessionType)}><option value="qualification">Qualification</option><option value="sprint">Sprint (Optional)</option><option value="race">Race</option></select></label>
   <div className="race-weekend-season"><small>SEASON</small><strong>{division?.season_title||"Select division"}</strong></div>
  </section>
  {sessionType==="race"&&!hasQualification&&<div className="race-weekend-alert">Qualification wajib dikonfirmasi sebelum Race. Menyimpan draft belum mengesahkan hasil.</div>}{sessionType==="qualification"&&confirmed&&<div className="race-weekend-success">Qualification telah dikonfirmasi dan dikunci untuk Round {round}.</div>}
  {error&&<div className="race-weekend-alert" role="alert">{error}</div>}{message&&<div className="race-weekend-success"><Check size={16}/>{message}</div>}
  {division&&<><section className="race-weekend-summary">
   <label><small>POLE LAPT TIME</small><input value={poleTime} onChange={e=>setPoleTime(e.target.value)} placeholder="1:04.321"/></label>
   <label><small>FASTEST LAP</small><select value={fastestDriver} onChange={e=>setFastestDriver(e.target.value)}><option value="">Select Driver</option>{entries.map(e=><option key={e.memberId} value={e.memberId}>{e.driverName}</option>)}</select></label>
   <label><small>DRIVER OF THE DAY</small><select value={dotd} onChange={e=>setDotd(e.target.value)}><option value="">Select Driver</option>{entries.map(e=><option key={e.memberId} value={e.memberId}>{e.driverName}</option>)}</select></label>
  </section>
  <div className="race-weekend-toolbar"><span>{entries.length} Drivers · {division.division_name} · Round {round}</span><label>POINTS % <input type="number" min="0" max="100" value={pointsPercent} onChange={e=>setPointsPercent(e.target.value)}/></label><span className="race-weekend-roster-lock">Roster locked to registered Drivers</span></div>
  <RaceOCR entries={entries} drivers={drivers} teams={teams} onDraft={rows=>setEntries(rows as Entry[])}/>
  <section className="race-weekend-list">{loading?<div className="race-weekend-loading"><LoaderCircle className="spin"/> Loading division roster…</div>:ordered.length===0?<div className="race-weekend-loading">No registered Driver found for this division.</div>:ordered.map((row,index)=><article className={"race-weekend-driver "+(row.out?"is-out":"")} key={row.memberId}>
   <div className="race-weekend-driver-top"><span className="race-weekend-grip">⋮⋮</span><div className="race-weekend-pos"><small>GRID</small><strong>{row.gridPosition||index+1}</strong></div><span className="race-weekend-team-bar" style={{background:row.teamColor}}/><div className="race-weekend-driver-name"><strong>{row.driverName}</strong><small>{row.teamName}</small></div><div className="race-weekend-row-actions"><button type="button" aria-label="Move up" disabled={index===0} onClick={()=>reorder(row.memberId,-1)}><ArrowUp size={16}/></button><button type="button" aria-label="Move down" disabled={index===ordered.length-1} onClick={()=>reorder(row.memberId,1)}><ArrowDown size={16}/></button><button type="button" aria-label="Edit details" onClick={()=>setExpanded(expanded===row.memberId?null:row.memberId)}>{expanded===row.memberId?<ChevronUp size={16}/>:<ChevronDown size={16}/>}</button></div></div>
   <div className="race-weekend-fields"><label>POSITION<input type="number" min="1" value={row.position} onChange={e=>update(row.memberId,{position:e.target.value})}/></label><label>TIME / LAPS<input value={row.timeOrLaps} onChange={e=>update(row.memberId,{timeOrLaps:e.target.value})} placeholder="1:24.500 / +2 Laps"/></label><label>GAP<input value={row.gap} onChange={e=>update(row.memberId,{gap:e.target.value})} placeholder="+1.250"/></label><label>STATUS<select value={row.status} onChange={e=>update(row.memberId,{status:e.target.value as Entry["status"],out:e.target.value!=="finished"})}><option value="finished">Finished</option><option value="dnf">DNF</option><option value="dns">DNS</option><option value="dsq">DSQ</option></select></label><label className="race-weekend-out"><input type="checkbox" checked={row.out} onChange={e=>update(row.memberId,{out:e.target.checked,status:e.target.checked?"dnf":"finished"})}/> OUT</label></div>
   {expanded===row.memberId&&<div className="race-weekend-details"><label>CAR #<input value={row.driverNumber} onChange={e=>update(row.memberId,{driverNumber:e.target.value})}/></label><label>FASTEST LAP<input value={row.fastestLap} onChange={e=>update(row.memberId,{fastestLap:e.target.value})} placeholder="1:24.500"/></label><label>PIT STOPS<input type="number" min="0" value={row.pitStops} onChange={e=>update(row.memberId,{pitStops:e.target.value})}/></label><label>PENALTY SEC<input type="number" min="0" step=".1" value={row.penaltySeconds} onChange={e=>update(row.memberId,{penaltySeconds:e.target.value})}/></label><label>PENALTY COUNT<input type="number" min="0" value={row.penaltyCount} onChange={e=>update(row.memberId,{penaltyCount:e.target.value})}/></label><label>PENALTY POINTS<input type="number" min="0" value={row.penaltyPoints} onChange={e=>update(row.memberId,{penaltyPoints:e.target.value})}/></label><label>WARNINGS<input type="number" min="0" value={row.warnings} onChange={e=>update(row.memberId,{warnings:e.target.value})}/></label><label>POINTS DEDUCTION<input type="number" min="0" value={row.pointsDeduction} onChange={e=>update(row.memberId,{pointsDeduction:e.target.value})}/></label><label>TYRE STINTS<select value={row.stints[0]||""} onChange={e=>update(row.memberId,{stints:e.target.value?[e.target.value as RaceOCREntry["stints"][number]]:[]})}><option value="">No stint</option><option value="soft">Soft</option><option value="medium">Medium</option><option value="hard">Hard</option><option value="intermediate">Intermediate</option><option value="wet">Wet</option></select></label><label>FLAG<input value={row.flag} onChange={e=>update(row.memberId,{flag:e.target.value})} placeholder="🇮🇩"/></label></div>}
  </article>)}</section>
  <footer className="race-weekend-footer"><span><Flag size={15}/> {division.division_name} · {SESSION_LABEL[sessionType]} · {entries.length} entries</span><button type="button" onClick={()=>void save()} disabled={saving||loading||!entries.length||confirmed}><Save size={16}/>{saving?"Saving…":"Save draft"}</button>{sessionType==="qualification"&&<button type="button" onClick={()=>void confirmQualification()} disabled={saving||loading||!entries.length||confirmed}><Check size={16}/>{saving?"Confirming…":"Confirm Qualification"}</button>}{confirmed&&<span className="race-weekend-roster-lock">Confirmed · read only</span>}</footer></>}
 </main>;
}
