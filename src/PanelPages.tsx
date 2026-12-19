import { lazy, Suspense, useEffect, useMemo, useState } from "react";
const TeamJobAdvert = lazy(() => import("./TeamJobAdvert"));
const TeamHQ = lazy(() => import("./TeamHQ"));
const CareerManagement = lazy(() => import("./CareerManagement"));
const DiscordBroadcastPanel = lazy(() => import("./DiscordBroadcastPanel"));
const CalerisEcosystem = lazy(() => import("./CalerisEcosystem"));
const TeamSummary = lazy(() => import("./TeamSummary"));
const DivisionTakeover = lazy(() => import("./DivisionTakeover"));
import { Link, useLocation } from "react-router-dom";
import { supabase } from "./lib/supabase";
import type { CompetitionChartMode } from "./CompetitionCharts";
const CompetitionCharts = lazy(() => import("./CompetitionCharts"));
import { MemberProfileLink, TeamProfileLink } from "./EntityProfileLink";
import {
  Activity, ArrowLeft, ArrowUpRight, BarChart3, CalendarDays,
  CarFront, ChartNoAxesCombined, ClipboardList, FileText, Flag, Gauge,
  Search, Trophy, Users
} from "lucide-react";

type PanelTab = { path: string; label: string; description: string };
type PanelGroup = { path: string; label: string; tabs: PanelTab[] };

export const panelGroups: PanelGroup[] = [
  { path: "main-event", label: "MAIN EVENT", tabs: [
    { path: "global", label: "Global", description: "Overview seluruh kompetisi Caleris Masters." },
    { path: "caleris-premio", label: "Caleris Premio", description: "Data dan statistik khusus divisi Premio." },
    { path: "caleris-zwei", label: "Caleris Zwei", description: "Data dan statistik khusus divisi Zwei." },
    { path: "caleris-tres", label: "Caleris Tres", description: "Data dan statistik khusus divisi Tres." },
    { path: "caleris-rookies", label: "Caleris Rookies", description: "Data dan statistik khusus divisi Rookies." },
    { path: "caleris-development", label: "Caleris Development", description: "Data dan statistik khusus divisi Development." },
    { path: "division-takeover", label: "Division Takeover", description: "Pengajuan dan persetujuan pertukaran slot Human Team dengan AI Team." },
    { path: "transfer-market", label: "Transfer Market", description: "Daftar driver dan informasi nilai pasar." },
    { path: "fia-announcement", label: "FIA Announcement", description: "Pengumuman resmi dari FIA." },
    { path: "job-search", label: "Job Search", description: "Lowongan kursi driver yang tersedia." },
    { path: "take-over", label: "Take Over", description: "Pasar pengambilalihan tim." },
    { path: "circuit-pool", label: "Circuit Pool", description: "Database sirkuit Caleris Masters." },
    { path: "regulation", label: "Regulation", description: "Regulasi kompetisi per season." },
    { path: "newsroom", label: "Caleris Newsroom", description: "Berita resmi, hasil balapan, dan perkembangan paddock." },
    { path: "hall-of-fame", label: "Hall of Fame", description: "Juara, pencapaian, dan arsip sejarah CALERIS." },
    { path: "archive", label: "Season Archive", description: "Arsip klasemen dan hasil resmi seluruh season." }
  ]},
  { path: "driver-panel", label: "DRIVER PANEL", tabs: [
    { path: "daily-checkin", label: "Race Check-in", description: "Kehadiran per round; poin lisensi hanya untuk Driver." },
    { path: "character", label: "Character", description: "Profil karakter dan kontrak driver." },
    { path: "development", label: "Development", description: "Pengembangan atribut driver dan roadmap target pribadi." },
    { path: "contract-renewals", label: "Contract Renewal", description: "Keputusan Driver atas penawaran perpanjangan kontrak." },
    { path: "training", label: "Training", description: "Program latihan atribut Driver dengan tingkat kesulitan dan cooldown." },
    { path: "quest", label: "Quest", description: "Daily Quest dan Period Quest dengan reward saldo wallet." },
    { path: "career-history", label: "Career History", description: "Rekam jejak karier dan statistik." },
    { path: "career-management", label: "Career Management", description: "Mentality, Personality, Driver Rating, Objectives, Plans, Rivalry, dan riwayat karier." },
    { path: "financial-centre", label: "Financial Centre", description: "Arus keuangan karakter driver." },
    { path: "appeal", label: "Appeal", description: "Pengajuan banding atas sanksi FIA." }
  ]},
  { path: "team-panel", label: "TEAM PANEL", tabs: [
    { path: "team-summary", label: "Team Summary", description: "Profil, susunan driver, dan statistik tim." },
    { path: "career-management", label: "Career Management", description: "Scouting, rencana Team Owner, objective, rivalry, dan histori tim." },
    { path: "custom-livery", label: "Custom Team Livery", description: "UV texture atlas editor untuk warna, pola, nomor mobil, sponsor, dan logo tim." },
    { path: "team-hq", label: "Team HQ", description: "Fasilitas, aset, maintenance, dan konfigurasi headquarters tim." },
    { path: "command-center", label: "Owner Command Center", description: "Pusat kendali operasional, finansial, performa, dan sponsorship tim." },
    { path: "financial-centre", label: "Financial Intelligence", description: "Analisis kas, valuasi, komitmen sponsorship, dan kondisi finansial tim." },
    { path: "driver-contracts", label: "Driver Contracts", description: "Kontrak gaji tahunan dan payroll Driver." },
    { path: "contract-renewals", label: "Contract Renewal", description: "Kirim penawaran renewal dan pantau keputusan Driver." },
    { path: "budget-guard", label: "Budget Guard", description: "Rencana budget dan peringatan pengeluaran tim." },
    { path: "roadmap-suggestions", label: "Driver Roadmap Suggestions", description: "Berikan saran target, keputusan akhir tetap pada Driver." },
    { path: "development", label: "Development", description: "Pengembangan enam belas atribut mobil." },
    { path: "sponsorship", label: "Sponsorship", description: "Sponsor aktif, tawaran, dan target tim." },
    { path: "driver-registration", label: "Driver Registration", description: "Formulir registrasi driver untuk FIA dan Admin." },
    { path: "quest", label: "Quest", description: "Daily Quest dan Period Quest tim dengan reward saldo wallet." },
    { path: "scout", label: "Scout", description: "Pencarian dan pemantauan driver." },
    { path: "place-job-advert", label: "Place Job Advert", description: "Publikasi lowongan kursi driver." },
    { path: "affiliate-team", label: "Affiliate Team", description: "Daftar, permintaan, dan perjanjian afiliasi." },
    { path: "engine-market", label: "Engine Market", description: "Kelola penawaran dan harga engine milik tim." },
    { path: "appeal", label: "Appeal", description: "Pengajuan dan riwayat banding tim." }
  ]},
  { path: "fia-panel", label: "FIA PANEL", tabs: [
    { path: "event-control", label: "Event Control Center", description: "Pusat konfigurasi season, kalender, circuit, race, dan operasional FIA." },
    { path: "rules-input", label: "Rules Input", description: "Pengelolaan regulasi global dan divisi." },
    { path: "season-calendar", label: "Season Calendar", description: "Jadwal Off Season, Pre Season, Race Period, Break, dan End Season." },
    { path: "announcement-input", label: "Announcement Input", description: "Penyusunan dan publikasi pengumuman FIA." },
    { path: "discord-broadcast", label: "Discord Broadcast", description: "Kirim pengumuman resmi ke komunitas Discord." },
    { path: "race-input", label: "Race Input", description: "Input klasifikasi lengkap dan proses otomatis standings serta ekonomi." },
    { path: "punishment-input", label: "Punishment Input", description: "Pencatatan sanksi driver dan tim." },
    { path: "circuit-pool-input", label: "Circuit Pool Input", description: "Input master circuit dan spesifikasi sirkuit." },
    { path: "team-hq-config", label: "Team HQ Configuration", description: "Konfigurasi fasilitas, biaya, durasi, maintenance, efek, dan unlock Team HQ." }
  ]}
];

const globalCards = [
  ["driver-ranking", "Driver Ranking", "Peringkat driver lintas divisi", Trophy],
  ["rookie-of-the-season", "Rookie of the Season", "Performa rookie terbaik", Flag],
  ["team-ranking", "Team Ranking", "Peringkat konstruktor dan tim", Users],
  ["engine-ranking", "Engine Ranking", "Performa paket engine", Gauge],
  ["statistic", "Statistic", "Statistik kompetisi keseluruhan", BarChart3],
  ["comparison", "Comparison", "Perbandingan driver dan tim", ChartNoAxesCombined],
  ["driver-list", "Driver List", "Direktori seluruh driver", Users],
  ["team-list", "Team List", "Direktori seluruh tim", CarFront]
] as const;

const driverAttributes = ["Race Pace", "Qualifying Pace", "Experience", "Aggression", "Defensive Strength", "Overtake Skill", "Mistake Rate", "Tyre Management"];
const carAttributes = ["Race Pace", "Qualifying Pace", "Engine Power", "Aero Power", "Low Speed Corners", "High Speed Corners", "Traction", "Mechanical Grip", "Team Tyre Management", "Strategy Quality", "Team Morale", "Reliability", "Car Tyre Wear", "Pit Stop Efficiency", "DRS Efficiency", "ERS Efficiency"];

function Heading({ eyebrow, title, description }: { eyebrow: string; title: string; description: string }) {
  return <header className="page-heading"><span className="section-eyebrow">{eyebrow}</span><h1 className="page-title">{title}</h1><p className="page-description">{description}</p></header>;
}
function EmptyPanel({ title, body }: { title: string; body: string }) {
  return <div className="panel-empty"><Activity size={24}/><strong>{title}</strong><p>{body}</p><span>STRUCTURE READY · DATA NOT CONNECTED</span></div>;
}
function CardGrid({ items, base, prefix = "" }: { items: readonly (readonly [string,string,string,any])[]; base: string; prefix?: string }) {
  return <div className="panel-card-grid">{items.map(([slug,title,description,Icon])=><Link className="panel-feature-card" key={slug} to={base + prefix + "/" + slug}><span className="panel-feature-icon"><Icon size={20}/></span><span className="panel-feature-copy"><strong>{title}</strong><small>{description}</small></span><ArrowUpRight size={16}/></Link>)}</div>;
}
function AttributeChart({ attributes, title }: { attributes: string[]; title: string }) {
  return <div className="workspace-card panel-attribute-card"><div className="section-title-row"><div><span className="section-eyebrow">ATTRIBUTE PROFILE</span><h2>{title}</h2></div><span className="empty-tag">50–100</span></div><p className="panel-note">Setiap atribut memiliki batas nilai minimum 50 dan maksimum 100. Grafik akan terisi setelah data development tersedia.</p><div className="attribute-chart-list">{attributes.map((name)=><div className="attribute-chart-row" key={name}><span>{name}</span><div className="attribute-chart-track"><i/></div><strong>—</strong></div>)}</div></div>;
}
function FilterDirectory({ title, description, fields, columns = [] }: { title: string; description: string; fields: string[]; columns?: string[] }) {
  const [query,setQuery]=useState("");
  const [filters,setFilters]=useState<Record<string,string>>({});
  return <><div className="panel-filter-bar"><label className="panel-search"><Search size={16}/><input value={query} onChange={e=>setQuery(e.target.value)} placeholder={"Cari " + title.toLowerCase() + "..."}/></label>{fields.map(field=><label className="panel-filter" key={field}><span>{field}</span><select value={filters[field]||""} onChange={e=>setFilters(v=>({...v,[field]:e.target.value}))}><option value="">Semua</option><option value="available">Tersedia</option><option value="active">Aktif</option></select></label>)}</div>{columns.length>0&&<div className="panel-table-wrap"><table className="panel-data-table"><thead><tr>{columns.map(column=><th key={column}>{column}</th>)}</tr></thead><tbody><tr><td colSpan={columns.length}><span className="panel-table-empty">{query?"Tidak ada data yang cocok":"Menunggu data listing tersedia"}</span></td></tr></tbody></table></div>}<p className="panel-note">{description} Filter dan kolom sudah disiapkan; data resmi akan dihubungkan pada tahap integrasi database.</p></>;
}
type DirectoryDriver={id:string;character_name:string|null;role:string|null;team_id:string|null;license:string|null;public_member_id:string|null;is_ai?:boolean};
type DirectoryTeam={id:string;name:string;division_key:string|null;is_ai?:boolean};
type DirectorySnapshot={updatedAt:number;drivers:DirectoryDriver[];teams:DirectoryTeam[];marketValues:Record<string,number>;driverRatings:Record<string,number>};
const DIRECTORY_CACHE_TTL=180_000;
const directoryInFlight:Partial<Record<"drivers"|"teams",Promise<{snapshot?:DirectorySnapshot;error?:string}>>>={};
let directoryRatingsUpdatedAt=0;
let directoryRatingsInFlight:Promise<{ratings?:Record<string,number>;error?:string}>|null=null;
const DIRECTORY_PAGE_SIZE=20;
const directoryCache:Partial<Record<"drivers"|"teams",DirectorySnapshot>>={};

function LiveEntityDirectory({kind,divisionKey}:{kind:"drivers"|"teams";divisionKey?:string}){
 const [drivers,setDrivers]=useState<DirectoryDriver[]>([]);
 const [teams,setTeams]=useState<DirectoryTeam[]>([]);
 const [marketValues,setMarketValues]=useState<Record<string,number>>({});
 const [driverRatings,setDriverRatings]=useState<Record<string,number>>({});
 const [query,setQuery]=useState("");
 const [page,setPage]=useState(0);
 const [busy,setBusy]=useState(true);
 const [error,setError]=useState("");
 useEffect(()=>{
  let active=true;
  async function load(){
   if(!supabase){setError("Koneksi database belum tersedia.");setBusy(false);return;}
   const cached=directoryCache[kind];
   let snapshot=cached;
   if(cached){
    setDrivers(cached.drivers);setTeams(cached.teams);setMarketValues(cached.marketValues);setDriverRatings(cached.driverRatings);
    setBusy(false);
   }else setBusy(true);
   if(!cached||Date.now()-cached.updatedAt>=DIRECTORY_CACHE_TTL){
    setError("");
    let request=directoryInFlight[kind];
    if(!request){
     request=(async()=>{
      try{
       if(kind==="drivers"){
        const [driverResult,teamResult,marketResult]=await Promise.all([
         supabase.from("caleris_driver_market_directory").select("id,character_name,role,team_id,license,public_member_id,is_ai").eq("role","Driver").order("character_name").limit(250),
         supabase.from("caleris_team_directory").select("id,name,division_key,is_ai").order("name").limit(250),
         supabase.rpc("member_get_driver_market_values")
        ]);
        if(driverResult.error||teamResult.error)return {error:driverResult.error?.message||teamResult.error?.message||"Direktori gagal dimuat."};
        const directory=(driverResult.data||[]) as DirectoryDriver[];
        const teamDirectory=(teamResult.data||[]) as DirectoryTeam[];
        const values=Object.fromEntries(((marketResult.data||[]) as {member_id:string;market_value_eur:number}[]).map(row=>[row.member_id,Number(row.market_value_eur)]));
        return {snapshot:{updatedAt:marketResult.error?Date.now()-DIRECTORY_CACHE_TTL+15_000:Date.now(),drivers:directory,teams:teamDirectory,marketValues:values,driverRatings:directoryCache.drivers?.driverRatings||{}},error:marketResult.error?"Market value sementara tidak tersedia.":""};
       }
       const result=await supabase.from("caleris_team_directory").select("id,name,division_key,is_ai").order("name").limit(250);
       if(result.error)return {error:result.error.message};
       return {snapshot:{updatedAt:Date.now(),drivers:[],teams:(result.data||[]) as DirectoryTeam[],marketValues:{},driverRatings:{}}};
      }catch(error){return {error:error instanceof Error?error.message:"Direktori gagal dimuat."};}
     })();
     directoryInFlight[kind]=request;
    }
    const result=await request;
    if(directoryInFlight[kind]===request)delete directoryInFlight[kind];
    if(!active)return;
    if(result.snapshot){
     snapshot=result.snapshot;directoryCache[kind]=snapshot;
     if(kind==="drivers")directoryRatingsUpdatedAt=0;
     setDrivers(snapshot.drivers);setTeams(snapshot.teams);setMarketValues(snapshot.marketValues);setDriverRatings(snapshot.driverRatings);
     setError(result.error||"");
    }else if(!cached){setError(result.error||"Direktori gagal dimuat.");setDrivers([]);setTeams([]);setMarketValues({});setDriverRatings({});}
    setBusy(false);
   }
   if(kind==="teams"||!snapshot)return;
   if(snapshot.drivers.length===0){directoryRatingsUpdatedAt=Date.now();setDriverRatings({});return;}
   if(Date.now()-directoryRatingsUpdatedAt<DIRECTORY_CACHE_TTL)return;
   let ratingRequest=directoryRatingsInFlight;
   if(!ratingRequest){
    ratingRequest=(async()=>{
     try{
      const result=await supabase.rpc("caleris_get_public_driver_ratings",{p_member_ids:snapshot!.drivers.map(row=>row.id)});
      if(result.error)return {error:result.error.message};
      return {ratings:Object.fromEntries(((result.data||[]) as {member_id:string;overall_rating:number}[]).map(row=>[row.member_id,Number(row.overall_rating)]))};
     }catch(error){return {error:error instanceof Error?error.message:"Overall Driver Rating sementara tidak tersedia."};}
    })();
    directoryRatingsInFlight=ratingRequest;
   }
   const ratingResult=await ratingRequest;
   if(directoryRatingsInFlight===ratingRequest)directoryRatingsInFlight=null;
   if(!active)return;
   if(ratingResult.ratings){
    directoryRatingsUpdatedAt=Date.now();setDriverRatings(ratingResult.ratings);
    const latest=directoryCache.drivers;
    if(latest)directoryCache.drivers={...latest,driverRatings:ratingResult.ratings};
   }else setError(ratingResult.error||"Overall Driver Rating sementara tidak tersedia.");
  }
  void load().catch(error=>{if(active){setError(error instanceof Error?error.message:"Direktori gagal dimuat.");setBusy(false);}});
  return()=>{active=false};
 },[kind]);
 useEffect(()=>{setPage(0)},[query,kind]);
 const scopedTeams=useMemo(()=>divisionKey?teams.filter(team=>team.division_key?.toLowerCase()===divisionKey.toLowerCase()):teams,[teams,divisionKey]);
 const teamById=useMemo(()=>new Map(scopedTeams.map(team=>[team.id,team])),[scopedTeams]);
 const needle=query.trim().toLocaleLowerCase("id-ID");
 const filteredDrivers=useMemo(()=>drivers.filter(driver=>(!divisionKey||(Boolean(driver.team_id)&&teamById.has(driver.team_id||"")))&&[driver.character_name,driver.license,teamById.get(driver.team_id||"")?.name].some(value=>String(value||"").toLocaleLowerCase("id-ID").includes(needle))),[drivers,teamById,needle,divisionKey]);
 const filteredTeams=useMemo(()=>scopedTeams.filter(team=>[team.name,team.division_key].some(value=>String(value||"").toLocaleLowerCase("id-ID").includes(needle))),[scopedTeams,needle]);
 const total=kind==="drivers"?filteredDrivers.length:filteredTeams.length;
 const pageCount=Math.max(1,Math.ceil(total/DIRECTORY_PAGE_SIZE));
 const visibleDrivers=filteredDrivers.slice(page*DIRECTORY_PAGE_SIZE,(page+1)*DIRECTORY_PAGE_SIZE);
 const visibleTeams=filteredTeams.slice(page*DIRECTORY_PAGE_SIZE,(page+1)*DIRECTORY_PAGE_SIZE);
 useEffect(()=>{if(page>=pageCount)setPage(Math.max(0,pageCount-1))},[page,pageCount]);
 const columns=kind==="drivers"?["Driver","Overall Rating","Market Value","License","Team","Division"]:["Team","Division"];
 return <div className="workspace-card" aria-busy={busy}>
  <div className="section-title-row"><div><span className="section-eyebrow">OFFICIAL DIRECTORY</span><h2>{kind==="drivers"?"Driver List":"Team List"}</h2><p>{busy?"Memuat data resmi...":total+" "+(kind==="drivers"?"driver":"tim")+" ditemukan"}</p></div></div>
  <div className="panel-filter-bar"><label className="panel-search"><Search size={16}/><input value={query} onChange={event=>setQuery(event.target.value)} placeholder={kind==="drivers"?"Cari nama driver, lisensi, atau tim...":"Cari nama tim atau divisi..."}/></label></div>
  {error&&<p className="panel-table-empty" role="status">{error}</p>}
  {busy&&!total?<p className="panel-table-empty">Menghubungkan direktori resmi...</p>:<div className="panel-table-wrap"><table className="panel-data-table"><thead><tr>{columns.map(column=><th key={column}>{column}</th>)}</tr></thead><tbody>
   {kind==="drivers"?visibleDrivers.map(driver=>{const team=teamById.get(driver.team_id||"");return <tr key={driver.id}><td><MemberProfileLink memberId={driver.public_member_id} isAI={Boolean(driver.is_ai)}>{driver.character_name||"Driver"}</MemberProfileLink></td><td>{driverRatings[driver.id]===undefined?"—":driverRatings[driver.id].toFixed(1)+"/100"}</td><td>{marketValues[driver.id]===undefined?"—":"€ "+marketValues[driver.id].toLocaleString("id-ID")}</td><td>{driver.license||"Belum ditetapkan"}</td><td>{team?<TeamProfileLink teamId={team.id} isAI={Boolean(team.is_ai)}>{team.name}</TeamProfileLink>:"Independent"}</td><td>{team?.division_key||"—"}</td></tr>}):visibleTeams.map(team=><tr key={team.id}><td><TeamProfileLink teamId={team.id} isAI={Boolean(team.is_ai)}>{team.name}</TeamProfileLink></td><td>{team.division_key||"—"}</td></tr>)}
   {!total&&<tr><td colSpan={columns.length}><span className="panel-table-empty">{query?"Tidak ada hasil yang cocok.":"Belum ada data direktori."}</span></td></tr>}
  </tbody></table></div>}
  {pageCount>1&&<div className="panel-directory-pagination"><span>Halaman {page+1} dari {pageCount}</span><div><button type="button" className="action" disabled={page===0} onClick={()=>setPage(value=>Math.max(0,value-1))}>Sebelumnya</button><button type="button" className="action" disabled={page+1>=pageCount} onClick={()=>setPage(value=>Math.min(pageCount-1,value+1))}>Berikutnya</button></div></div>}
  <p className="panel-note">Data berasal dari read model direktori CALERIS. Nama Driver hanya menjadi tautan profil jika Public Member ID tersedia; nama tim membuka profil tim.</p>
 </div>;
}
function DriverRatingCard(){
 const [status,setStatus]=useState<Record<string,unknown>|null>(null);
 const [busy,setBusy]=useState(true);
 useEffect(()=>{
  let active=true;
  async function load(){
   if(!supabase){if(active)setBusy(false);return;}
   const result=await supabase.rpc("caleris_get_driver_rating_status");
   if(active){setStatus(result.error?null:result.data as Record<string,unknown>);setBusy(false);}
  }
  void load();return()=>{active=false};
 },[]);
 const available=status?.available===true&&typeof status.overall_rating==="number";
 const reason=String(status?.unavailable_reason||"rating_calculation_pending");
 const labels:Record<string,string>={minimum_five_valid_race_rounds_not_met:"Menunggu 5 race rounds valid",driver_attribute_source_incomplete:"Driver Attributes belum lengkap",same_division_benchmark_unavailable:"Benchmark divisi belum tersedia",rating_calculation_pending:"Perhitungan menunggu data resmi"};
 return <div className="driver-character-rating"><div><span className="section-eyebrow">OVERALL DRIVER RATING</span><small className="muted">Official character attribute</small></div><strong>{busy?"…":available?Number(status.overall_rating).toFixed(1):"—"}<small>/100</small></strong><span className="muted">{available?"Official rating":labels[reason]||"Belum tersedia"}</span>{!busy&&status&&<small className="panel-note">{Number(status.verified_race_rounds??0)}/12 rolling rounds · Minimum 5 valid rounds</small>}</div>;
}
function AttributePage({ title, attributes }: { title: string; attributes: string[] }) {
  return <><Heading eyebrow="Development" title={title} description="Panel pengembangan atribut. Nilai atribut dibatasi pada rentang 50 sampai 100."/><AttributeChart attributes={attributes} title={title}/></>;
}

export default function PanelPage({isAdmin=false}:{isAdmin?:boolean}={}) {
  const location=useLocation();
  const [divisionGate,setDivisionGate]=useState<{checked:boolean;allowed:boolean}>({checked:false,allowed:true});
  const parts=location.pathname.split("/").filter(Boolean);
  const group=panelGroups.find(item=>item.path===parts[0]);
  const tab=group?.tabs.find(item=>item.path===parts[1]);
  const detail=parts[2];
  const base=group&&tab?"/"+group.path+"/"+tab.path:"/dashboard";
  const divisionKeys:Record<string,string>={"caleris-premio":"premio","caleris-zwei":"zwei","caleris-tres":"tres","caleris-rookies":"rookies","caleris-development":"development"};
  useEffect(()=>{
    const divisionKey=group?.path==="main-event"?divisionKeys[tab?.path||""]:undefined;
    if(!divisionKey){setDivisionGate({checked:true,allowed:true});return;}
    let active=true;
    async function checkAccess(){
      if(!supabase){if(active)setDivisionGate({checked:true,allowed:false});return;}
      const {data:auth}=await supabase.auth.getUser();
      const userId=auth.user?.id;
      const [seasonResult,adminResult]=await Promise.all([
        supabase.from("license_seasons").select("id").in("status",["active","completed"]).order("starts_on",{ascending:false}).limit(1).maybeSingle(),
        userId?supabase.from("site_admins").select("user_id").eq("user_id",userId).maybeSingle():Promise.resolve({data:null,error:null})
      ]);
      let visible=false;
      if(seasonResult.data?.id){
        const {data}=await supabase.from("license_season_divisions").select("id").eq("season_id",seasonResult.data.id).eq("division_key",divisionKey).in("status",["active","completed"]).maybeSingle();
        visible=Boolean(data);
      }
      if(active)setDivisionGate({checked:true,allowed:visible||Boolean(adminResult.data)||isAdmin});
    }
    void checkAccess().catch(()=>{if(active)setDivisionGate({checked:true,allowed:false});});
    return()=>{active=false;};
  },[group?.path,tab?.path,isAdmin]);
  if(!group||!tab)return <section className="workspace"><Heading eyebrow="Caleris Workspace" title="Panel tidak ditemukan" description="Halaman yang diminta belum terdaftar."/><EmptyPanel title="Route tidak tersedia" body="Gunakan navigasi panel untuk membuka halaman yang tersedia."/></section>;

  const title=tab.label;
  if(divisionKeys[tab.path]&&!divisionGate.checked)return <section className="workspace"><Heading eyebrow="Division Access" title={title} description="Memeriksa status aktivasi divisi."/><EmptyPanel title="Memeriksa akses divisi" body="Status aktivasi divisi sedang diverifikasi."/></section>;
  if(divisionKeys[tab.path]&&!divisionGate.allowed)return <section className="workspace"><Heading eyebrow="Division Access" title={title} description="Divisi ini belum aktif."/><EmptyPanel title="Divisi belum tersedia" body="Halaman divisi yang belum aktif hanya dapat diakses Admin."/></section>;
  if(tab.path==="division-takeover")return <Suspense fallback={<div className="workspace-card"><p className="muted">Memuat Division Takeover...</p></div>}><DivisionTakeover/></Suspense>;
  if(tab.path==="newsroom")return <CalerisEcosystem mode="news"/>;
  if(tab.path==="hall-of-fame")return <CalerisEcosystem mode="hall"/>;
  const isDivision=["global","caleris-premio","caleris-zwei","caleris-tres","caleris-rookies","caleris-development"].includes(tab.path);
  if(isDivision){
    const divisionKey=divisionKeys[tab.path];
    const cards=tab.path==="global"?globalCards:[["calendar","Calendar","Kalender balap divisi",CalendarDays],["results","Results","Hasil sesi dan balapan",ClipboardList],...globalCards] as const;
    if(detail){
      const selected=cards.find(card=>card[0]===detail);
      const chartPages=["driver-ranking","team-ranking","engine-ranking","statistic","comparison"];
      return <section className="workspace"><Link className="back-link" to={base}><ArrowLeft size={15}/> Kembali ke {title}</Link><Heading eyebrow={title+" · Event Data"} title={selected?.[1]||detail.replaceAll("-"," ")} description={selected?.[2]||"Detail data kompetisi."}/>{chartPages.includes(detail)?<><Suspense fallback={<div className="workspace-card"><p className="muted">Memuat grafik...</p></div>}><CompetitionCharts mode={detail as CompetitionChartMode} divisionKey={divisionKey||tab.path}/></Suspense></>:detail==="driver-list"?<LiveEntityDirectory kind="drivers" divisionKey={divisionKey}/>:detail==="team-list"?<LiveEntityDirectory kind="teams" divisionKey={divisionKey}/>:detail==="rookie-of-the-season"?<EmptyPanel title="Data rookie belum tersedia" body="Rookie of the Season akan menampilkan data resmi setelah sumber klasemen dan status rookie terhubung."/>:<EmptyPanel title="Data belum tersedia" body="Halaman detail sudah disiapkan. Data aktual akan ditampilkan setelah sumber data kompetisi tersedia."/>}</section>;
    }
    return <section className="workspace"><Heading eyebrow="Main Event" title={title} description={tab.description}/><CardGrid items={cards as any} base={base}/></section>;
  }

  if(tab.path==="transfer-market")return <section className="workspace"><Heading eyebrow="Main Event · Driver Market" title={title} description={tab.description}/><div className="workspace-card"><div className="section-title-row"><div><span className="section-eyebrow">DRIVER DIRECTORY</span><h2>Market Listing</h2></div><span className="empty-tag">ALL DIVISIONS</span></div><FilterDirectory title="Driver" description="Daftar driver akan memuat lisensi, tim, sisa kontrak, gaji, rata-rata atribut, dan market value." fields={["Divisi","Lisensi","Tim","Sisa kontrak","Rentang gaji","Rata-rata atribut","Market value"]} columns={["Driver","License","Team","Contract Remaining","Salary","Average Attributes","Market Value"]}/></div></section>;
  if(tab.path==="job-search")return <section className="workspace"><Heading eyebrow="Main Event · Recruitment" title={title} description={tab.description}/><div className="workspace-card"><FilterDirectory title="Lowongan driver" description="Lowongan berisi tim, divisi, kursi yang tersedia, persyaratan, dan waktu mulai posisi." fields={["Divisi","Tim","Jenis kursi","Waktu tersedia"]} columns={["Team","Division","Open Seat","Available From","Requirements","Applications"]}/></div></section>;
  if(tab.path==="take-over")return <section className="workspace"><Heading eyebrow="Main Event · Team Market" title={title} description={tab.description}/><div className="workspace-card"><FilterDirectory title="Take over listing" description="Listing akan menampilkan tim yang ditawarkan, valuasi, divisi, aset, dan ketentuan pengambilalihan." fields={["Divisi","Valuasi","Status listing"]} columns={["Team","Division","Owner","Valuation","Assets","Listing Status"]}/></div></section>;
  if(tab.path==="fia-announcement")return <section className="workspace"><Heading eyebrow="Main Event · Official Notice" title={title} description={tab.description}/><EmptyPanel title="Belum ada announcement" body="Pengumuman yang dipublikasikan melalui FIA Panel akan tampil di halaman ini."/></section>;
  if(tab.path==="circuit-pool")return <section className="workspace"><Heading eyebrow="Main Event · Circuit Database" title={title} description={tab.description}/><div className="panel-card-grid"><div className="panel-feature-card static"><span className="panel-feature-icon"><Flag/></span><span className="panel-feature-copy"><strong>Circuit Library</strong><small>Informasi layout, panjang lintasan, karakteristik, dan detail sirkuit.</small></span></div></div><EmptyPanel title="Circuit pool kosong" body="Ini adalah database pool sirkuit, bukan kalender atau jadwal balap."/></section>;
  if(tab.path==="regulation")return <section className="workspace"><Heading eyebrow="Main Event · Sporting Code" title={title} description={tab.description}/><EmptyPanel title="Regulasi belum dipublikasikan" body="Dokumen regulasi akan dikelompokkan berdasarkan season dan divisi."/></section>;

  if(group.path==="driver-panel"){
    if(tab.path==="career-management")return <Suspense fallback={<div className="workspace-card"><p className="muted">Memuat Career Management...</p></div>}><CareerManagement/></Suspense>;
    if(tab.path==="development")return <section className="workspace"><AttributePage title="Driver Development" attributes={driverAttributes}/></section>;
    if(tab.path==="character")return <section className="workspace"><Heading eyebrow="Driver Panel" title={title} description={tab.description}/><div className="dashboard-lower-grid"><div className="workspace-card driver-character-profile"><span className="section-eyebrow">DRIVER IDENTITY</span><h2>Character Profile</h2><EmptyPanel title="Profil driver belum terhubung" body="Identitas, lisensi, tim, divisi, dan statistik karakter akan ditampilkan di sini."/><DriverRatingCard/></div><div className="workspace-card"><span className="section-eyebrow">CONTRACT</span><h2>Contract Overview</h2><EmptyPanel title="Belum ada data kontrak" body="Durasi, gaji, target, klausul pelepasan, dan status kontrak akan ditampilkan di sini."/></div></div></section>;
    const descriptions:Record<string,string>={sponsorship:"Sponsor aktif, penawaran brand lain, nilai kerja sama, serta progress target sponsor.",quest:"Daily Quest dan Period Quest dengan reward saldo wallet Driver.", "career-history":"Riwayat season, tim, posisi klasemen, front row, pole rate, sprint win rate, dan race win rate.","financial-centre":"Ringkasan pemasukan, pengeluaran, saldo, dan riwayat transaksi driver."};
    return <section className="workspace"><Heading eyebrow="Driver Panel" title={title} description={tab.description}/><EmptyPanel title={title+" belum diaktifkan"} body={descriptions[tab.path]||tab.description}/></section>;
  }
  if(group.path==="team-panel"){
    if(tab.path==="career-management")return <Suspense fallback={<div className="workspace-card"><p className="muted">Memuat Career Management...</p></div>}><CareerManagement/></Suspense>;
    if(tab.path==="development")return <section className="workspace"><AttributePage title="Team Car Development" attributes={carAttributes}/></section>;
    if(tab.path==="team-hq")return <TeamHQ/>;
    if(tab.path==="command-center")return <CalerisEcosystem mode="owner"/>;
    if(tab.path==="financial-centre")return <CalerisEcosystem mode="finance"/>;
    if(tab.path==="team-summary")return <TeamSummary/>;
    if(tab.path==="place-job-advert")return <TeamJobAdvert/>;
    const copy:Record<string,string>={sponsorship:"Daftar sponsor tim, penawaran brand, target, dan progress pencapaian.", "driver-registration":"Form pendaftaran driver yang akan dikirim untuk peninjauan FIA dan Admin.",quest:"Daily Quest dan Period Quest dengan reward saldo Owner.",scout:"Pencarian driver tim lain berdasarkan lisensi, atribut, performa, dan status kontrak.","affiliate-team":"Daftar affiliate, request masuk/keluar, serta detail perjanjian setiap tim.",appeal:"Pengajuan banding, hasil keputusan FIA, dan riwayat banding tim."};
    return <section className="workspace"><Heading eyebrow="Team Panel" title={title} description={tab.description}/><EmptyPanel title={title+" belum diaktifkan"} body={copy[tab.path]||tab.description}/></section>;
  }
  if(group.path==="fia-panel"){
    if(tab.path==="discord-broadcast")return <DiscordBroadcastPanel/>;
    if(tab.path==="team-hq-config")return <TeamHQ/>;
    if(tab.path==="rules-input")return <section className="workspace"><Heading eyebrow="FIA Panel" title={title} description={tab.description}/><CardGrid base={base} items={[[ "global-regulation","Global Regulation","Regulasi global seluruh kompetisi",FileText],["premio-regulation","Premio Regulation","Regulasi divisi Premio",FileText],["zwei-regulation","Zwei Regulation","Regulasi divisi Zwei",FileText]] as const}/>{detail&&<EmptyPanel title="Editor regulasi belum diaktifkan" body="Editor draft dan publikasi regulasi akan dibuat pada tahap implementasi berikutnya."/>}</section>;
    const copy:Record<string,string>={"announcement-input":"Form penyusunan announcement FIA. Pengumuman yang dipublikasikan akan tampil di Main Event → FIA Announcement.","punishment-input":"Form pencatatan punishment untuk driver atau tim, termasuk dasar regulasi dan status keputusan.","appeal-room":"Daftar pengajuan banding dari driver dan tim untuk ditinjau, diputuskan, dan dicatat riwayat hasilnya."};
    return <section className="workspace"><Heading eyebrow="FIA Panel" title={title} description={tab.description}/><EmptyPanel title={title+" belum diaktifkan"} body={copy[tab.path]||tab.description}/></section>;
  }
  return <section className="workspace"><Heading eyebrow={group.label} title={title} description={tab.description}/><EmptyPanel title="Halaman siap dikembangkan" body="Struktur halaman telah disiapkan."/></section>;
}
