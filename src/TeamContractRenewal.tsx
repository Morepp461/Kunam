import { useCallback, useEffect, useMemo, useState } from "react";
import { FileSignature, RefreshCw, Send } from "lucide-react";
import type { Session } from "@supabase/supabase-js";
import { supabase } from "./lib/supabase";
import {MemberProfileLink} from "./EntityProfileLink";
import "./team-contract-renewal.css";

type Row = Record<string, any>;
type Contract = { id:string; member_id:string; annual_salary:number; status:string; members?:{character_name:string|null;license:string|null}[] };
type Driver = { id:string; character_name:string|null; license:string|null; team_id:string|null; public_member_id?:string|null; is_ai?:boolean };
type SalaryBand = { license_label:string; salary_min_eur:number; salary_max_eur:number };
type Offer = { id:string; member_id:string; current_contract_id:string|null; renewal_season_id:string; duration_seasons:number; proposed_salary:number; offer_note:string|null; status:string; created_at:string; decided_at:string|null; members?:{character_name:string|null}[]; license_seasons?:{title:string}[] };
type Request = { id:string; member_id:string; current_contract_id:string|null; renewal_offer_id:string|null; requested_salary:number; requested_duration_seasons:number; request_note:string|null; status:string; created_at:string; members?:{character_name:string|null;license:string|null}[] };
type RenewalRound = { id:string; renewal_offer_id:string; proposed_by_member_id:string; annual_salary:number; duration_seasons:number; note:string|null; response:string; created_at:string };

const cash=(value:number)=>"€ "+Number(value||0).toLocaleString("id-ID",{maximumFractionDigits:2});
const licenseName=(value:string|null|undefined)=>String(value||"").trim().toUpperCase()==="A"?"Super License":String(value||"");

export default function TeamContractRenewal({session,isAdmin=false}:{session:Session;isAdmin?:boolean}){
 const [teamId,setTeamId]=useState("");
 const [teams,setTeams]=useState<Row[]>([]);
 const [season,setSeason]=useState<Row|null>(null);
 const [contracts,setContracts]=useState<Contract[]>([]);
 const [drivers,setDrivers]=useState<Driver[]>([]);
 const [offers,setOffers]=useState<Offer[]>([]);
 const [requests,setRequests]=useState<Request[]>([]);
 const [rounds,setRounds]=useState<RenewalRound[]>([]);
 const [ownerMemberId,setOwnerMemberId]=useState("");
 const [ownerRole,setOwnerRole]=useState("");
 const [counterId,setCounterId]=useState<string|null>(null);
 const [counterSalary,setCounterSalary]=useState("");
 const [counterDuration,setCounterDuration]=useState("1");
 const [counterNote,setCounterNote]=useState("");
 const [salaryBands,setSalaryBands]=useState<SalaryBand[]>([]);
 const [driverId,setDriverId]=useState("");
 const [requestId,setRequestId]=useState("");
 const [salary,setSalary]=useState("");
 const [duration,setDuration]=useState("1");
 const [note,setNote]=useState("");
 const [busy,setBusy]=useState(true);
 const [saving,setSaving]=useState(false);
 const [notice,setNotice]=useState("");

 const load=useCallback(async()=>{
  if(!supabase){setNotice("Supabase belum tersedia.");setBusy(false);return;}
  setBusy(true);setNotice("");
  const [profile,seasons,teamRows]=await Promise.all([
   supabase.from("profiles").select("member_id").eq("user_id",session.user.id).maybeSingle(),
   supabase.from("license_seasons").select("id,title,starts_on,status").order("starts_on",{ascending:false}),
   isAdmin?supabase.from("caleris_team_directory").select("id,name,division_key,is_ai").order("name"):Promise.resolve({data:[],error:null})
  ]);
  if(profile.error||seasons.error||teamRows.error){setNotice(profile.error?.message||seasons.error?.message||teamRows.error?.message||"Gagal memuat data awal.");setBusy(false);return;}
  const own=profile.data?.member_id?await supabase.from("members").select("id,role,team_id,character_name").eq("id",profile.data.member_id).maybeSingle():{data:null,error:null};
  if(own.error){setNotice(own.error.message);setBusy(false);return;}
  const actor=(own.data||null) as Row|null;
  setOwnerMemberId(String(actor?.id||""));
  setOwnerRole(String(actor?.role||""));
  const nextTeams=(teamRows.data||[]) as Row[];
  setTeams(nextTeams);
  const chosenTeam=actor?.role==="Owner"&&actor.team_id?String(actor.team_id):(isAdmin?(teamId||String(nextTeams[0]?.id||"")):"");
  if(!chosenTeam){setContracts([]);setDrivers([]);setOffers([]);setRequests([]);setSalaryBands([]);setNotice("Halaman ini hanya tersedia untuk Team Owner.");setBusy(false);return;}
  if(chosenTeam!==teamId)setTeamId(chosenTeam);
  const activeSeason=(seasons.data||[]).find((row:Row)=>row.status==="active")||(seasons.data||[])[0]||null;
  setSeason(activeSeason);
  if(!activeSeason){setNotice("Tidak ada season untuk memproses kontrak.");setBusy(false);return;}
  const [contractRows,driverRows,offerRows,requestRows,bands]=await Promise.all([
   supabase.from("economy_driver_contracts").select("id,member_id,annual_salary,status,members(character_name,license)").eq("team_id",chosenTeam).eq("season_id",activeSeason.id).eq("status","active").order("created_at",{ascending:false}),
   supabase.from("caleris_member_directory").select("id,character_name,license,team_id,public_member_id,is_ai").eq("team_id",chosenTeam).eq("role","Driver").order("character_name"),
   supabase.from("caleris_driver_renewal_offers").select("id,member_id,current_contract_id,renewal_season_id,duration_seasons,proposed_salary,offer_note,status,created_at,decided_at,members(character_name),license_seasons(title)").eq("team_id",chosenTeam).order("created_at",{ascending:false}),
   supabase.from("caleris_driver_contract_requests").select("id,member_id,current_contract_id,renewal_offer_id,requested_salary,requested_duration_seasons,request_note,status,created_at,members(character_name,license)").eq("team_id",chosenTeam).order("created_at",{ascending:false}),
   supabase.from("caleris_driver_salary_bands").select("license_label,salary_min_eur,salary_max_eur").order("salary_min_eur")
  ]);
  const offerIds=(offerRows.data||[]).map((row:Row)=>row.id);
  const roundRows=offerIds.length?await supabase.from("caleris_driver_renewal_negotiation_rounds").select("*").in("renewal_offer_id",offerIds).order("created_at",{ascending:true}):{data:[],error:null};
  const err=contractRows.error||driverRows.error||offerRows.error||requestRows.error||bands.error||roundRows.error;
  if(err)setNotice(err.message);
  setContracts((contractRows.data||[]) as Contract[]);
  setDrivers((driverRows.data||[]) as Driver[]);
  setOffers((offerRows.data||[]) as Offer[]);
  setRequests((requestRows.data||[]) as Request[]);
  setRounds((roundRows.data||[]) as RenewalRound[]);
  setSalaryBands((bands.data||[]) as SalaryBand[]);
  setBusy(false);
 },[session.user.id,isAdmin,teamId]);

 useEffect(()=>{void load()},[load]);
 const contractByDriver=useMemo(()=>new Map(contracts.map(row=>[row.member_id,row])),[contracts]);
 const selectedDriver=drivers.find(row=>row.id===driverId)||null;
 const selectedContract=driverId?contractByDriver.get(driverId)||null:null;
 const selectedBand=salaryBands.find(row=>row.license_label.toLowerCase()===licenseName(selectedDriver?.license).toLowerCase())||null;
 const pendingRequests=requests.filter(row=>row.status==="pending");
 const pendingOffers=offers.filter(row=>["offered","negotiating"].includes(row.status));
 const latestRound=(offerId:string)=>rounds.filter(row=>row.renewal_offer_id===offerId).sort((a,b)=>new Date(b.created_at).getTime()-new Date(a.created_at).getTime())[0];
 const chooseDriver=(id:string)=>{
  setDriverId(id);setRequestId("");
  const driver=drivers.find(row=>row.id===id);
  const contract=contracts.find(row=>row.member_id===id);
  const band=salaryBands.find(row=>row.license_label.toLowerCase()===licenseName(driver?.license).toLowerCase());
  setSalary(String(contract?.annual_salary??band?.salary_min_eur??""));
  setDuration("1");setNote("");
 };
 const chooseRequest=(request:Request)=>{
  setRequestId(request.id);setDriverId(request.member_id);
  setSalary(String(request.requested_salary));setDuration(String(request.requested_duration_seasons));
  setNote(request.request_note||"");
 };
 const declineRequest=async(request:Request)=>{
  if(!supabase)return;setSaving(true);setNotice("");
  const {error}=await supabase.rpc("team_owner_decline_driver_contract_request",{p_request_id:request.id,p_response_note:null});
  setSaving(false);if(error){setNotice(error.message);return}
  setNotice("Pengajuan Driver ditolak dan statusnya tercatat.");await load();
 };
 const acceptRequest=async(request:Request)=>{
  if(!supabase)return;setSaving(true);setNotice("");
  const {error}=await supabase.rpc("team_owner_accept_driver_contract_request",{p_request_id:request.id,p_response_note:null});
  setSaving(false);if(error){setNotice(error.message);return}
  setNotice("Pengajuan Driver disetujui. Kontrak baru tercatat untuk season berikutnya.");await load();
 };
 const respondOffer=async(offer:Offer,action:"accept"|"reject"|"counter")=>{
  if(!supabase)return;
  const amount=Number(counterSalary),seasons=Number(counterDuration);
  if(action==="counter"&&(!Number.isFinite(amount)||amount<=0||Math.round(amount*100)!==amount*100||seasons<1||seasons>5)){
   setNotice("Gaji atau durasi counter-offer tidak valid.");return;
  }
  setSaving(true);setNotice("");
  const {error}=await supabase.rpc("member_respond_driver_renewal_offer",{
   p_offer_id:offer.id,p_action:action,p_proposed_salary:action==="counter"?amount:null,
   p_duration_seasons:action==="counter"?seasons:null,p_note:action==="counter"?counterNote.trim()||null:null
  });
  setSaving(false);if(error){setNotice(error.message);return}
  setNotice(action==="accept"?"Kesepakatan renewal diterima dan kontrak baru tercatat.":action==="reject"?"Penawaran renewal ditolak.":"Counter-offer Owner terkirim ke Driver.");
  setCounterId(null);setCounterSalary("");setCounterDuration("1");setCounterNote("");await load();
 };
 const sendOffer=async()=>{
  if(!supabase||!driverId)return;
  if(!requestId&&requests.some(row=>row.member_id===driverId&&row.status==="pending")){
   setNotice("Driver memiliki pengajuan kontrak yang masih menunggu. Gunakan tombol Negotiate pada pengajuan tersebut.");return;
  }
  const amount=Number(salary);
  if(!Number.isFinite(amount)||amount<=0){setNotice("Masukkan gaji tahunan yang valid.");return;}
  if(selectedBand&&(amount<selectedBand.salary_min_eur||amount>selectedBand.salary_max_eur)){setNotice("Gaji harus sesuai salary band lisensi Driver.");return;}
  if(!requestId&&!selectedContract){setNotice("Driver belum memiliki kontrak aktif. Gunakan pengajuan kontrak dari Driver.");return;}
  setSaving(true);setNotice("");
  const result=requestId
   ?await supabase.rpc("team_owner_offer_driver_renewal_from_request",{p_request_id:requestId,p_duration_seasons:Number(duration),p_proposed_salary:amount,p_offer_note:note.trim()||null})
   :await supabase.rpc("team_owner_offer_driver_renewal",{p_current_contract_id:selectedContract!.id,p_duration_seasons:Number(duration),p_proposed_salary:amount,p_offer_note:note.trim()||null});
  setSaving(false);
  if(result.error){setNotice(result.error.message);return;}
  setNotice("Penawaran kontrak berhasil dikirim. Kontrak aktif hanya berubah setelah Driver menyetujui penawaran.");
  setDriverId("");setRequestId("");setSalary("");setNote("");await load();
 };
 const driverName=(id:string)=>{const driver=drivers.find(row=>row.id===id);return <MemberProfileLink memberId={driver?.public_member_id} isAI={Boolean(driver?.is_ai)}>{driver?.character_name||"Driver"}</MemberProfileLink>};

 return <section className="workspace team-renewal-workspace">
  <header className="team-renewal-heading"><div><span className="section-eyebrow">TEAM PANEL · CONTRACT DESK</span><h1>Contract Renewal</h1><p>Ajukan kontrak baru kepada Driver roster dan pantau hasil negosiasinya.</p></div><span className="team-renewal-heading-icon"><FileSignature size={20}/></span></header>
  {notice&&<div className="team-renewal-notice" role="status">{notice}</div>}
  {busy?<div className="workspace-card">Memuat kontrak tim…</div>:<>
   {isAdmin&&<div className="workspace-card team-renewal-team-select"><label>Team<select value={teamId} onChange={event=>setTeamId(event.target.value)}>{teams.map(team=><option key={team.id} value={team.id}>{team.name}{team.is_ai?" · AI":""}</option>)}</select></label></div>}
   <div className="team-renewal-stats">
    <article><span>ROSTER DRIVERS</span><strong>{drivers.length}</strong></article>
    <article><span>ACTIVE CONTRACTS</span><strong>{contracts.length}</strong></article>
    <article><span>PENDING OFFERS</span><strong>{pendingOffers.length}</strong></article>
    <article><span>DRIVER REQUESTS</span><strong>{pendingRequests.length}</strong></article>
   </div>
   <section className="workspace-card">
    <div className="section-title-row"><div><span className="section-eyebrow">{season?.title||"ACTIVE SEASON"}</span><h2>New contract offer</h2></div><span className="empty-tag">OWNER NEGOTIATION</span></div>
    <div className="team-renewal-form">
     <label>Choose Driver<select value={driverId} onChange={event=>chooseDriver(event.target.value)}><option value="">Select roster Driver</option>{drivers.map(driver=><option key={driver.id} value={driver.id}>{driver.character_name||"Driver"}{driver.is_ai?" · AI":""} · {licenseName(driver.license)}{contractByDriver.has(driver.id)?" · Active contract":" · No active contract"}</option>)}</select></label>
     <label>Annual salary (€)<input type="number" min={selectedBand?.salary_min_eur||1} max={selectedBand?.salary_max_eur||undefined} step="0.01" value={salary} onChange={event=>setSalary(event.target.value)} disabled={!driverId}/>{selectedBand&&<small>License band: {cash(selectedBand.salary_min_eur)} – {cash(selectedBand.salary_max_eur)}</small>}</label>
     <label>Contract duration<select value={duration} onChange={event=>setDuration(event.target.value)} disabled={!driverId}>{[1,2,3,4,5].map(value=><option key={value} value={value}>{value} Season{value>1?"s":""}</option>)}</select></label>
     <label className="team-renewal-note">Offer note<textarea rows={3} maxLength={1000} value={note} onChange={event=>setNote(event.target.value)} disabled={!driverId}/></label>
     {selectedContract&&<div className="team-renewal-current"><span>Current annual salary</span><strong>{cash(selectedContract.annual_salary)}</strong><small>{selectedDriver?.character_name}{selectedDriver?.is_ai?" · AI":""} · {licenseName(selectedDriver?.license)}</small></div>}
     {driverId&&!selectedContract&&!requestId&&<p className="team-renewal-warning">Driver ini belum memiliki kontrak aktif. Pilih pengajuan Driver yang masuk di bawah untuk membuat penawaran kontrak pertama.</p>}
     <button className="team-renewal-submit" type="button" onClick={()=>void sendOffer()} disabled={saving||ownerRole!=="Owner"||!driverId||!salary||(!requestId&&!selectedContract)}><Send size={15}/>{saving?"Sending offer…":"Send contract offer"}</button>
    </div>
   </section>
   <section className="workspace-card">
    <div className="section-title-row"><div><span className="section-eyebrow">INCOMING</span><h2>Driver contract requests</h2></div><span className="empty-tag">{pendingRequests.length} PENDING</span></div>
    {pendingRequests.length?pendingRequests.map(request=><article className="team-renewal-record" key={request.id}><div><strong>{request.members?.[0]?.character_name||driverName(request.member_id)}</strong><small>{cash(request.requested_salary)} / year · {request.requested_duration_seasons} seasons · {new Date(request.created_at).toLocaleDateString("id-ID")}</small>{request.request_note&&<p>{request.request_note}</p>}</div>{ownerRole==="Owner"&&<div className="team-renewal-actions"><button type="button" className="action primary" disabled={saving} onClick={()=>void acceptRequest(request)}>ACC request</button><button type="button" className="action" disabled={saving} onClick={()=>chooseRequest(request)}>Negotiate</button><button type="button" className="action" disabled={saving} onClick={()=>void declineRequest(request)}>Reject</button></div>}</article>):<p className="muted">No pending requests.</p>}
   </section>
   <section className="workspace-card">
    <div className="section-title-row"><div><span className="section-eyebrow">NEGOTIATION HISTORY</span><h2>Contract offers</h2></div><button type="button" className="action" onClick={()=>void load()} disabled={busy}><RefreshCw size={14}/> Refresh</button></div>
    {offers.length?offers.map(offer=>{const last=latestRound(offer.id);const initialRequest=requests.find(row=>row.renewal_offer_id===offer.id);const canRespond=Boolean(ownerRole==="Owner"&&last&&last.proposed_by_member_id!==ownerMemberId&&["offered","negotiating"].includes(offer.status));return <article className="team-renewal-record" key={offer.id}><div><strong>{offer.members?.[0]?.character_name||driverName(offer.member_id)} · {cash(last?.annual_salary??offer.proposed_salary)} / year</strong><small>{last?.duration_seasons??offer.duration_seasons} seasons · {offer.license_seasons?.[0]?.title||"Upcoming season"} · {offer.status.replaceAll("_"," ").toUpperCase()}</small>{initialRequest&&<small>Pengajuan awal Driver: {cash(initialRequest.requested_salary)} / tahun · {initialRequest.requested_duration_seasons} Season</small>}{last?.note&&<p>{last.note}</p>}<small>Riwayat proposal: {rounds.filter(r=>r.renewal_offer_id===offer.id).length} ronde</small>{rounds.filter(r=>r.renewal_offer_id===offer.id).map((round,index)=><small key={round.id}>R{index+1} · {round.proposed_by_member_id===ownerMemberId?"Owner":"Driver"} · {cash(round.annual_salary)} / tahun · {round.duration_seasons} Season · {round.response.toUpperCase()}{round.note?" · "+round.note:""}</small>)}</div><div className="team-renewal-offer-actions">{canRespond&&<><div className="team-renewal-actions"><button type="button" className="action primary" disabled={saving} onClick={()=>void respondOffer(offer,"accept")}>ACC</button><button type="button" className="action" disabled={saving} onClick={()=>{setCounterId(counterId===offer.id?null:offer.id);setCounterSalary(String(last?.annual_salary??offer.proposed_salary));setCounterDuration(String(last?.duration_seasons??offer.duration_seasons));setCounterNote("")}}>Negotiate</button><button type="button" className="action" disabled={saving} onClick={()=>void respondOffer(offer,"reject")}>Reject</button></div>{counterId===offer.id&&<div className="team-renewal-counter"><label>Gaji tahunan (€)<input type="number" min="0.01" step="0.01" value={counterSalary} onChange={e=>setCounterSalary(e.target.value)}/></label><label>Durasi kontrak<select value={counterDuration} onChange={e=>setCounterDuration(e.target.value)}>{[1,2,3,4,5].map(v=><option key={v} value={v}>{v} Season</option>)}</select></label><label>Catatan<textarea rows={2} maxLength={1000} value={counterNote} onChange={e=>setCounterNote(e.target.value)}/></label><button type="button" className="action primary" disabled={saving} onClick={()=>void respondOffer(offer,"counter")}>Kirim counter-offer</button></div>}</>}</div></article>}):<p className="muted">Belum ada penawaran kontrak.</p>}
   </section>
  </>}
 </section>;
}
