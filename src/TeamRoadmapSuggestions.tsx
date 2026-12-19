import { useCallback, useEffect, useState } from "react";
import { Send, RefreshCw, Target, ShieldCheck } from "lucide-react";
import type { Session } from "@supabase/supabase-js";
import { supabase } from "./lib/supabase";
import { AIIdentityBadge, MemberProfileLink } from "./EntityProfileLink";
import "./team-roadmap-suggestions.css";

type Row=Record<string,any>;
const ATTRIBUTES=[["race_pace","Race Pace"],["qualifying_pace","Qualifying Pace"],["experience","Experience"],["aggression","Aggression"],["defensive_strength","Defensive Strength"],["overtake_skill","Overtake Skill"],["mistake_rate","Mistake Rate"],["tyre_management","Tyre Management"]] as const;

export default function TeamRoadmapSuggestions({session,isAdmin=false}:{session:Session;isAdmin?:boolean}){
 const [member,setMember]=useState<Row|null>(null),[teams,setTeams]=useState<Row[]>([]),[teamId,setTeamId]=useState("");
 const [drivers,setDrivers]=useState<Row[]>([]),[suggestions,setSuggestions]=useState<Row[]>([]);
 const [driverId,setDriverId]=useState(""),[attribute,setAttribute]=useState(""),[target,setTarget]=useState("70"),[note,setNote]=useState("");
 const [loading,setLoading]=useState(true),[saving,setSaving]=useState(false),[notice,setNotice]=useState("");

 const loadIdentity=useCallback(async()=>{
  if(!supabase){setNotice("Supabase belum tersedia.");setLoading(false);return;}
  setLoading(true);
  const profile=await supabase.from("profiles").select("member_id").eq("user_id",session.user.id).maybeSingle();
  if(profile.error){setNotice(profile.error.message);setLoading(false);return;}
  const own=profile.data?.member_id?await supabase.from("members").select("id,role,team_id").eq("id",profile.data.member_id).maybeSingle():{data:null,error:null};
  if(own.error){setNotice(own.error.message);setLoading(false);return;}
  const actor=(own.data||null) as Row|null;setMember(actor);
  if(actor?.role==="Owner"&&actor.team_id){setTeamId(String(actor.team_id));setLoading(false);return;}
  if(isAdmin){
   const result=await supabase.from("caleris_team_directory").select("id,name,division_key,is_ai").order("name");
   if(result.error){setNotice(result.error.message);setLoading(false);return;}
   const list=(result.data||[]) as Row[];setTeams(list);setTeamId(current=>current||String(list[0]?.id||""));
   setLoading(false);return;
  }
  setNotice("Halaman ini hanya tersedia untuk Team Owner dan Admin.");setLoading(false);
 },[session.user.id,isAdmin]);

 const loadTeam=useCallback(async()=>{
  if(!supabase||!teamId)return;
  setLoading(true);setNotice("");
  const [driverRows,suggestionRows]=await Promise.all([
   supabase.from("caleris_member_directory").select("id,character_name,license,public_member_id,is_ai").eq("team_id",teamId).eq("role","Driver").order("character_name"),
   supabase.from("caleris_driver_roadmap_suggestions").select("*,members(character_name)").eq("team_id",teamId).order("created_at",{ascending:false})
  ]);
  if(driverRows.error||suggestionRows.error)setNotice(driverRows.error?.message||suggestionRows.error?.message||"Gagal memuat roadmap suggestions.");
  setDrivers((driverRows.data||[]) as Row[]);setSuggestions((suggestionRows.data||[]) as Row[]);setLoading(false);
 },[teamId]);

 useEffect(()=>{void loadIdentity()},[loadIdentity]);
 useEffect(()=>{if(teamId)void loadTeam()},[teamId,loadTeam]);

 const submit=async()=>{
  if(!supabase||!member||member.role!=="Owner"||!teamId||!driverId||!attribute)return;
  const value=Number(target);
  if(!Number.isFinite(value)||value<50||value>100){setNotice("Target harus berada pada rentang 50–100.");return;}
  setSaving(true);setNotice("");
  const result=await supabase.from("caleris_driver_roadmap_suggestions").insert({member_id:driverId,team_id:teamId,suggested_by:session.user.id,attribute_key:attribute,target_value:value,note:note.trim()||null});
  setSaving(false);
  if(result.error){setNotice(result.error.message);return;}
  setDriverId("");setAttribute("");setTarget("70");setNote("");setNotice("Saran berhasil dikirim. Driver menentukan apakah target diterapkan.");await loadTeam();
 };
 const selectedTeam=teams.find(team=>team.id===teamId);
 const canSuggest=member?.role==="Owner"&&!isAdmin;

 return <section className="workspace team-roadmap-suggestions">
  <header className="team-roadmap-heading"><div><span className="section-eyebrow">TEAM PANEL · DRIVER DEVELOPMENT</span><h1>Driver Roadmap Suggestions</h1><p>Ajukan target pengembangan. Keputusan akhir tetap pada Driver.</p></div><Target size={22}/></header>
  {notice&&<div className="team-roadmap-notice" role="status">{notice}</div>}
  {isAdmin&&<section className="workspace-card"><label>Team<select value={teamId} onChange={event=>setTeamId(event.target.value)}>{teams.map(team=><option key={team.id} value={team.id}>{team.name}{team.is_ai&&" · AI"} · {team.division_key||"No division"}</option>)}</select></label></section>}
  {loading?<div className="workspace-card">Memuat roadmap suggestions…</div>:teamId&&<>
   {canSuggest&&<section className="workspace-card"><div className="section-title-row"><div><span className="section-eyebrow">OWNER TOOL</span><h2>Suggest a development target</h2></div><Target size={18}/></div><div className="team-roadmap-form">
    <label>Driver<select value={driverId} onChange={event=>setDriverId(event.target.value)}><option value="">Select Driver</option>{drivers.map(driver=><option key={driver.id} value={driver.id}>{driver.character_name||"Driver"}{driver.is_ai?" · AI":""}</option>)}</select></label>
    <label>Driver Attribute<select value={attribute} onChange={event=>setAttribute(event.target.value)}><option value="">Select attribute</option>{ATTRIBUTES.map(([key,label])=><option key={key} value={key}>{label}</option>)}</select></label>
    <label>Suggested target<input type="number" min="50" max="100" value={target} onChange={event=>setTarget(event.target.value)}/></label>
    <label className="team-roadmap-note">Note<textarea rows={3} maxLength={1000} value={note} onChange={event=>setNote(event.target.value)}/></label>
    <button className="action primary" type="button" disabled={saving||!driverId||!attribute} onClick={()=>void submit()}><Send size={14}/>{saving?"Sending…":"Send suggestion"}</button>
   </div></section>}
   {isAdmin&&<div className="team-roadmap-admin-note"><ShieldCheck size={15}/> Admin view · read-only. Driver and Team Owner decisions remain unchanged.</div>}
   <section className="workspace-card"><div className="section-title-row"><div><span className="section-eyebrow">{selectedTeam?.name||"TEAM ROADMAP"}{selectedTeam?.is_ai&&<> <AIIdentityBadge/></>}</span><h2>Suggestion history</h2></div><button type="button" className="action" onClick={()=>void loadTeam()}><RefreshCw size={14}/> Refresh</button></div>
    {suggestions.length?suggestions.map(item=><article className="team-roadmap-record" key={item.id}><div><strong><MemberProfileLink memberId={drivers.find(driver=>driver.id===item.member_id)?.public_member_id} isAI={Boolean(drivers.find(driver=>driver.id===item.member_id)?.is_ai)}>{item.members?.character_name||drivers.find(driver=>driver.id===item.member_id)?.character_name||"Driver"}</MemberProfileLink> · {String(item.attribute_key).replaceAll("_"," ")} → {item.target_value}</strong><small>{String(item.status||"pending").toUpperCase()} · {new Date(item.created_at).toLocaleDateString("id-ID")}</small>{item.note&&<p>{item.note}</p>}</div><span className={"team-roadmap-status status-"+item.status}>{String(item.status||"pending").toUpperCase()}</span></article>):<p className="muted">Belum ada saran roadmap.</p>}
   </section>
  </>}
 </section>;
}
