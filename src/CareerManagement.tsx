import { useCallback, useEffect, useState, type FormEvent } from "react";
import { CheckCircle2, Clock3, LoaderCircle, Plus, RefreshCw, ShieldAlert, Trash2 } from "lucide-react";
import { missingSupabaseMessage, supabase } from "./lib/supabase";
import "./career-management.css";

type PlanMilestone = { id:string; title:string; status:string; deadline:string|null; completed_at:string|null; progress_snapshot?:Record<string,unknown> };
type ObjectiveMilestone = { id:string; title:string; completed_at:string|null; progress_snapshot?:Record<string,unknown> };
type Plan = {
  id:string; horizon:"short_term"|"long_term"; title:string; description:string; priority:string;
  status:string; deadline:string; evaluation_note?:string|null; progress_snapshot?:Record<string,unknown>;
  milestones?:PlanMilestone[];
};
type Objective = { id:string; catalog_id:string; status:string; deadline:string; completed_at?:string|null; reward_claimed_at?:string|null; progress_snapshot?:Record<string,unknown>; milestones?:ObjectiveMilestone[] };
type PlanTemplate = { template_code:string; owner_role:string; title:string; description:string; source_metric:string; metric_direction:"gte"|"lte"; source_available:boolean; unavailable_reason:string|null };
type Dashboard = {
  identity:{member_id:string;role:string;team_id:string|null;character_name:string|null};
  mentality: {overall_score:number|null;category_scores:Record<string,number>}|null;
  personality:{archetype:string|null;traits:Record<string,number>}|null;
  rating:{overall_rating:number;division_key:string|null;sample_count:number}|null;
  objectives:Objective[]; plans:Plan[]; scouting:ScoutingReport[];
  rivalries:Array<Record<string,unknown>>; rivalry_participants:Array<Record<string,unknown>>; career_history:Array<Record<string,unknown>>;
  team_history?:Array<Record<string,unknown>>; livery_revisions?:Array<Record<string,unknown>>;
  active_objective_count:number;active_plan_count:number;active_scouting_count:number;
};
type CatalogItem={id:string;objective_code:string;category:string;difficulty:string;title:string;description:string;source_metric:string;available:boolean;metric_source_available:boolean;unavailable_reason:string|null;deadline_label:string;deadline_at?:string|null;target_preview?:{current_value:number;target_value:number;direction:'gte'|'lte';unit?:string;formula_version:string}|null;reward_definition:{xp:number;balance_eur:number;currency:string}};
type ScoutingCandidate={member_id:string;character_name:string|null;license:string|null;team_id:string|null;team_name:string|null;division_key:string|null;is_free_agent:boolean};
type ScoutingCapacity={facility_level:number;max_facility_level:number;max_slots:number;active_slots:number;available_slots:number;division_key:string};
type ScoutingReport={id:string;target_member_id:string;report_depth:string;status:string;requested_at:string;completes_at:string;cost_eur:number;confidence_level:number|null;report_payload?:Record<string,unknown>|null};
type HistoryEvent={id:string;event_scope:'career'|'team';event_type:string;summary:string;occurred_at:string;team_name:string|null};
type HistoryCursor={occurred_at:string;id:string};
type HistoryPage={events:HistoryEvent[];has_more:boolean;next_cursor:HistoryCursor|null};
const dateLabel=(value:string)=>value?new Date(value).toLocaleString("id-ID",{dateStyle:"medium",timeStyle:"short"}):"—";
const statusLabel=(value:string)=>value.replaceAll("_"," ").replace(/\\b\\w/g,(c)=>c.toUpperCase());
const personalityStatusNote=(status:Record<string,unknown>|null)=>{
  if(!status)return "Menunggu status Personality";
  const reason=String(status.unavailable_reason||"evaluation_unavailable");
  const reasonLabels:Record<string,string>={
    minimum_data_not_met:"Menunggu data minimum",
    insufficient_trait_coverage:"Bukti trait belum mencukupi",
    insufficient_source_diversity:"Sumber bukti belum beragam",
    low_evidence_confidence:"Kualitas bukti belum mencukupi",
    evaluation_unavailable:"Evaluasi belum tersedia"
  };
  const traitLabels:Record<string,string>={leadership:"Kepemimpinan (Leadership)",teamwork:"Kerja Sama (Teamwork)",ambition:"Ambisi (Ambition)",competitiveness:"Daya Saing (Competitiveness)",discipline:"Disiplin (Discipline)",professionalism:"Profesionalisme (Professionalism)",communication:"Komunikasi (Communication)",social_interaction:"Interaksi Sosial (Social Interaction)"};
  const activeTraits=Array.isArray(status.active_traits)?(status.active_traits as string[]).map(key=>traitLabels[key]||key).join(", "):"";
  return String(status.verified_race_rounds??0)+"/5 rounds · "+String(status.verified_career_activities??0)+"/10 activities · "+String(status.trait_coverage??0)+"/8 traits · "+(status.available===true?"Ready · "+activeTraits:(reasonLabels[reason]||"Not ready"));
};
export default function CareerManagement(){
  const [data,setData]=useState<Dashboard|null>(null);
  const [catalog,setCatalog]=useState<CatalogItem[]>([]);
  const [planTemplates,setPlanTemplates]=useState<PlanTemplate[]>([]);
  const [personalityStatus,setPersonalityStatus]=useState<Record<string,unknown>|null>(null);
  const [ratingStatus,setRatingStatus]=useState<Record<string,unknown>|null>(null);
  const [busy,setBusy]=useState(true);
  const [saving,setSaving]=useState(false);
  const [error,setError]=useState("");
  const [notice,setNotice]=useState("");
  const [showPlan,setShowPlan]=useState(false);
  const [showObjective,setShowObjective]=useState(false);
  const [form,setForm]=useState({horizon:"short_term",templateCode:"",title:"",description:"",priority:"medium",deadline:"",targetValue:""});
  const [objectiveForm,setObjectiveForm]=useState({catalogId:"",deadline:""});
  const [milestones,setMilestones]=useState("");
  const [editingPlanId,setEditingPlanId]=useState("");
  const [planUpdate,setPlanUpdate]=useState({status:"in_progress",progress:"0",note:""});
  const [history,setHistory]=useState<HistoryEvent[]>([]);
  const [historyCursor,setHistoryCursor]=useState<HistoryCursor|null>(null);
  const [historyHasMore,setHistoryHasMore]=useState(false);
  const [historyBusy,setHistoryBusy]=useState(false);
  const [historyError,setHistoryError]=useState("");
  const [scoutingCandidates,setScoutingCandidates]=useState<ScoutingCandidate[]>([]);
  const [scoutingCapacity,setScoutingCapacity]=useState<ScoutingCapacity|null>(null);
  const [scoutingForm,setScoutingForm]=useState({targetMemberId:"",reportDepth:"basic"});
  const [scoutingBusy,setScoutingBusy]=useState(false);
  const [expandedReportId,setExpandedReportId]=useState("");

  const load=useCallback(async()=>{
    setBusy(true);setError("");
    if(!supabase){setError(missingSupabaseMessage());setData(null);setBusy(false);return;}
    const lifecycle=await supabase.rpc("caleris_refresh_management_plan_lifecycle");
    if(lifecycle.error){setError(lifecycle.error.message);setData(null);setBusy(false);return;}
    const objectiveLifecycle=await supabase.rpc("caleris_refresh_career_objectives");
    if(objectiveLifecycle.error){setError(objectiveLifecycle.error.message);setData(null);setBusy(false);return;}
    const [dashboard,catalogResult,historyResult,templateResult]=await Promise.all([
      supabase.rpc("caleris_get_career_management_dashboard"),
      supabase.rpc("caleris_list_career_objective_catalog"),
      supabase.rpc("caleris_get_career_history_page",{p_before_at:null,p_before_id:null,p_limit:50}),
      supabase.rpc("caleris_list_management_plan_templates")
    ]);
    if(dashboard.error){setError(dashboard.error.message);setData(null);}
    else {
      let nextDashboard=dashboard.data as Dashboard;
      if(nextDashboard.identity.role==="Owner"&&nextDashboard.identity.team_id){
        const refresh=await supabase.rpc("caleris_refresh_driver_scouting_reports");
        if(refresh.error)setError(refresh.error.message);
        const [updatedDashboard,candidatesResult,capacityResult]=await Promise.all([
          supabase.rpc("caleris_get_career_management_dashboard"),
          supabase.rpc("caleris_list_scouting_candidates"),
          supabase.rpc("caleris_get_driver_scouting_capacity")
        ]);
        if(!updatedDashboard.error)nextDashboard=updatedDashboard.data as Dashboard;
        else setError(updatedDashboard.error.message);
        if(!candidatesResult.error)setScoutingCandidates((candidatesResult.data||[]) as ScoutingCandidate[]);
        else setError(candidatesResult.error.message);
        if(!capacityResult.error)setScoutingCapacity(capacityResult.data as ScoutingCapacity);
        else setError(capacityResult.error.message);
      }else{
        setScoutingCandidates([]);
        setScoutingCapacity(null);
      }
      if(nextDashboard.identity.role==="Driver"){
        const [personalityResult,ratingResult]=await Promise.all([
          supabase.rpc("caleris_get_personality_status"),
          supabase.rpc("caleris_get_driver_rating_status")
        ]);
        if(!personalityResult.error)setPersonalityStatus(personalityResult.data as Record<string,unknown>);
        else setPersonalityStatus(null);
        if(!ratingResult.error)setRatingStatus(ratingResult.data as Record<string,unknown>);
        else setRatingStatus(null);
      }else{
        setPersonalityStatus(null);setRatingStatus(null);
      }
      setData(nextDashboard);
    }
    if(!catalogResult.error)setCatalog((catalogResult.data||[]) as CatalogItem[]);
    if(!templateResult.error)setPlanTemplates((templateResult.data||[]) as PlanTemplate[]);
    else {setPlanTemplates([]);setError(templateResult.error.message);}
    if(historyResult.error){setHistoryError(historyResult.error.message);setHistory([]);setHistoryCursor(null);setHistoryHasMore(false);}
    else {const page=historyResult.data as HistoryPage;setHistory(page.events||[]);setHistoryCursor(page.next_cursor||null);setHistoryHasMore(Boolean(page.has_more));setHistoryError("");}
    setBusy(false);
  },[]);
  useEffect(()=>{void load();},[load]);

  const choosePlanTemplate=(templateCode:string)=>{
    const template=planTemplates.find(item=>item.template_code===templateCode);
    setForm(current=>({...current,templateCode,title:template?.title||current.title,description:template?.description||current.description,targetValue:""}));
  };
  const createPlan=async(event:FormEvent)=>{
    event.preventDefault();setSaving(true);setError("");setNotice("");
    if(!supabase){setError(missingSupabaseMessage());setSaving(false);return;}
    const parsed=milestones.split("\n").map(x=>x.trim()).filter(Boolean).map(title=>({title}));
    const result=await supabase.rpc("caleris_create_management_plan_v2",{
      p_horizon:form.horizon,p_title:form.title,p_description:form.description,p_priority:form.priority,
      p_deadline:new Date(form.deadline).toISOString(),p_milestones:parsed,
      p_template_code:form.templateCode||null,p_metric_key:null,
      p_target_value:form.targetValue===""?null:Number(form.targetValue),p_direction:null
    });
    setSaving(false);
    if(result.error){setError(result.error.message);return;}
    setNotice("Rencana berhasil dibuat.");setShowPlan(false);
    setForm({horizon:"short_term",templateCode:"",title:"",description:"",priority:"medium",deadline:"",targetValue:""});
    setMilestones("");await load();
  };
  const createObjective=async(event:FormEvent)=>{
    event.preventDefault();setSaving(true);setError("");setNotice("");
    if(!supabase){setError(missingSupabaseMessage());setSaving(false);return;}
    const selected=catalog.find(item=>item.id===objectiveForm.catalogId);
    if(!selected?.available){setError("Objective belum tersedia karena sumber, target dinamis, atau kalender belum memenuhi syarat.");setSaving(false);return;}
    const result=await supabase.rpc("caleris_select_career_objective",{
      p_catalog_id:objectiveForm.catalogId,p_deadline:selected.deadline_at||new Date().toISOString()
    });
    setSaving(false);
    if(result.error){setError(result.error.message);return;}
    setNotice("Career Objective berhasil dipilih.");setShowObjective(false);setObjectiveForm({catalogId:"",deadline:""});await load();
  };
  const claimObjectiveReward=async(id:string)=>{
    if(!supabase){setError(missingSupabaseMessage());return;}
    setSaving(true);setError("");setNotice("");
    const result=await supabase.rpc("caleris_claim_career_objective_reward",{p_objective_id:id});
    setSaving(false);
    if(result.error){setError(result.error.message);return;}
    setNotice("Reward Career Objective berhasil diklaim.");await load();
  };
  const createScouting=async(event:FormEvent)=>{
    event.preventDefault();setScoutingBusy(true);setError("");setNotice("");
    if(!supabase){setError(missingSupabaseMessage());setScoutingBusy(false);return;}
    if(!scoutingForm.targetMemberId){setError("Pilih Driver yang akan di-scout.");setScoutingBusy(false);return;}
    const result=await supabase.rpc("caleris_request_driver_scouting",{
      p_target_member_id:scoutingForm.targetMemberId,
      p_report_depth:scoutingForm.reportDepth,
      p_idempotency_key:`scouting:${scoutingForm.targetMemberId}:${scoutingForm.reportDepth}:${Date.now()}`
    });
    setScoutingBusy(false);
    if(result.error){setError(result.error.message);return;}
    setNotice("Permintaan scouting berhasil dibuat. Laporan diproses sesuai durasi tier yang dipilih.");
    setScoutingForm({targetMemberId:"",reportDepth:"basic"});
    await load();
  };
  const updatePlan=async(id:string)=>{
    if(!supabase){setError(missingSupabaseMessage());return;}
    const result=await supabase.rpc("caleris_update_management_plan_progress",{p_plan_id:id,p_status:planUpdate.status,p_progress_snapshot:{progress_pct:Number(planUpdate.progress),source:"self_reported",self_reported:true,updated_at:new Date().toISOString()},p_evaluation_note:planUpdate.note});
    if(result.error){setError(result.error.message);return;}
    setNotice("Progress rencana diperbarui.");setEditingPlanId("");await load();
  };
  const togglePlanMilestone=async(id:string,completed:boolean)=>{
    if(!supabase){setError(missingSupabaseMessage());return;}
    const result=await supabase.rpc("caleris_update_management_plan_milestone",{p_milestone_id:id,p_completed:completed,p_note:null});
    if(result.error){setError(result.error.message);return;}
    setNotice(completed?"Milestone dilaporkan selesai dan menunggu verifikasi.":"Laporan penyelesaian milestone dibuka kembali.");await load();
  };
  const cancelPlan=async(id:string)=>{
    if(!supabase){setError(missingSupabaseMessage());return;}
    if(!window.confirm("Batalkan rencana ini?"))return;
    const result=await supabase.rpc("caleris_cancel_management_plan",{p_plan_id:id});
    if(result.error){setError(result.error.message);return;}setNotice("Rencana dibatalkan.");await load();
  };
  const loadMoreHistory=async()=>{
    if(!supabase||!historyCursor||historyBusy)return;
    setHistoryBusy(true);setHistoryError("");
    const result=await supabase.rpc("caleris_get_career_history_page",{p_before_at:historyCursor.occurred_at,p_before_id:historyCursor.id,p_limit:50});
    setHistoryBusy(false);
    if(result.error){setHistoryError(result.error.message);return;}
    const page=result.data as HistoryPage;
    setHistory(current=>{const seen=new Set(current.map(item=>item.id));return [...current,...(page.events||[]).filter(item=>!seen.has(item.id))];});
    setHistoryCursor(page.next_cursor||null);setHistoryHasMore(Boolean(page.has_more));
  };

  const cancelObjective=async(id:string)=>{
    if(!supabase){setError(missingSupabaseMessage());return;}
    if(!window.confirm("Batalkan objective ini?"))return;
    const result=await supabase.rpc("caleris_cancel_career_objective",{p_objective_id:id});
    if(result.error){setError(result.error.message);return;}setNotice("Objective dibatalkan.");await load();
  };

  if(busy&&!data)return <section className="workspace"><div className="workspace-card"><LoaderCircle className="spin"/><p>Memuat Career & Team Management...</p></div></section>;
  if(error&&!data)return <section className="workspace"><div className="workspace-card"><Heading title="Career & Team Management"/><p className="panel-table-empty">{error}</p><button className="panel-action-button" onClick={()=>void load()}><RefreshCw size={15}/> Coba lagi</button></div></section>;
  if(!data)return null;
  const isOwner=data.identity.role==="Owner";
  const selectedPlanTemplate=planTemplates.find(item=>item.template_code===form.templateCode);
  const activePlans=data.plans.filter(p=>!["completed","failed","cancelled"].includes(p.status));
  const activeObjectives=data.objectives.filter(o=>o.status==="active");
  const availableObjectiveCount=catalog.filter(item=>item.available).length;
  const metricAvailableObjectiveCount=catalog.filter(item=>item.metric_source_available).length;
  const activeScouting=data.scouting.filter(s=>["pending","in_progress"].includes(String(s.status)));
  const teamHistory=data.team_history??[];
  const liveryRevisions=data.livery_revisions??[];
  return <section className="workspace career-management-workspace">
    <header className="page-heading career-page-heading"><span className="section-eyebrow">CAREER DEVELOPMENT</span><h1 className="page-title">Career Management</h1><span className="career-character-label">{data.identity.character_name||"Driver"} · {data.identity.role}</span></header>
    {error&&<div className="workspace-card"><p className="panel-table-empty">{error}</p></div>}
    {notice&&<div className="workspace-card"><p className="panel-note">{notice}</p></div>}
    <div className="panel-card-grid">
      {!isOwner&&<Metric title="Overall Driver Rating" value={data.rating?Number(data.rating.overall_rating).toFixed(1)+"/100":"Belum tersedia"} note={ratingStatus?String(Math.min(Number(ratingStatus.verified_race_rounds??0),12))+"/12 rounds · "+(ratingStatus.available===true?"Statistik resmi dan benchmark divisi sudah dihitung":ratingStatus.unavailable_reason==="driver_attribute_source_incomplete"?"Delapan Driver Attributes Race Engine belum lengkap":ratingStatus.unavailable_reason==="minimum_five_valid_race_rounds_not_met"?"Need 5 valid rounds":ratingStatus.unavailable_reason==="same_division_benchmark_unavailable"?"Waiting for division benchmark":"Rating data pending"):"Rating pending"}/>}
      {!isOwner&&<Metric title="Mentality" value={data.mentality?.overall_score==null?"Belum tersedia":Number(data.mentality.overall_score).toFixed(1)+"/100"} note="Official race and contract signals"/>}
      {!isOwner&&<Metric title="Personality" value={data.personality?.archetype||"Belum ditetapkan"} note={personalityStatusNote(personalityStatus)}/>}
      <Metric title="Active Plans" value={activePlans.length+"/3"} note="Batas rencana aktif per pengguna"/>
      <Metric title="Active Objectives" value={activeObjectives.length+"/3"} note="Batas objective aktif per pengguna"/>
      {isOwner&&<Metric title="Scouting Queue" value={activeScouting.length.toString()} note="Laporan aktif untuk tim"/>}
    </div>

    <div className="workspace-card">
      <div className="section-title-row"><div><span className="section-eyebrow">CAREER OBJECTIVES</span><h2>Career Objectives</h2><p>Pilih target dan pantau progres.</p></div><button className="panel-action-button" onClick={()=>setShowObjective(v=>!v)} disabled={availableObjectiveCount===0||activeObjectives.length>=3}><Plus size={15}/> Pilih Objective</button></div>
      <div className="panel-note career-compact-note">Sources ready {metricAvailableObjectiveCount}/{catalog.length} · Official division benchmark · Calendar-based deadlines</div>
      {showObjective&&<form className="panel-form-grid" onSubmit={createObjective}>
        <label className="panel-form-wide">Objective<select required value={objectiveForm.catalogId} onChange={e=>setObjectiveForm(v=>({...v,catalogId:e.target.value}))}><option value="">Pilih katalog</option>{catalog.map(item=><option key={item.id} value={item.id} disabled={!item.available}>{item.title} · {item.difficulty} · {item.available?"Available":item.unavailable_reason}</option>)}</select></label>
        <button className="panel-action-button" type="submit" disabled={saving||!catalog.find(item=>item.id===objectiveForm.catalogId)?.available}>{saving?"Menyimpan...":"Aktifkan Objective"}</button>
      </form>}
      {showObjective&&<p className="panel-note career-compact-note">Pilih target dari katalog di atas. Target yang belum memenuhi syarat akan dinonaktifkan.</p>}
      {catalog.find(item=>item.id===objectiveForm.catalogId)&&<details className="career-info-details"><summary>Objective details</summary><small>Target dihitung dari metrik resmi.</small><small>Metric source tersedia: {catalog.find(item=>item.id===objectiveForm.catalogId)?.metric_source_available?"Yes":"No"} · {catalog.find(item=>item.id===objectiveForm.catalogId)?.source_metric}</small>{catalog.find(item=>item.id===objectiveForm.catalogId)?.target_preview&&<small>Current {Number(catalog.find(item=>item.id===objectiveForm.catalogId)?.target_preview?.current_value??0).toLocaleString("id-ID")} → Target {Number(catalog.find(item=>item.id===objectiveForm.catalogId)?.target_preview?.target_value??0).toLocaleString("id-ID")} {catalog.find(item=>item.id===objectiveForm.catalogId)?.target_preview?.unit||""}</small>}<small>Deadline: {catalog.find(item=>item.id===objectiveForm.catalogId)?.deadline_at?dateLabel(String(catalog.find(item=>item.id===objectiveForm.catalogId)?.deadline_at)):catalog.find(item=>item.id===objectiveForm.catalogId)?.deadline_label||"Mengikuti kalender resmi"}</small><small>Reward: {catalog.find(item=>item.id===objectiveForm.catalogId)?.reward_definition?.xp??0} XP + €{Number(catalog.find(item=>item.id===objectiveForm.catalogId)?.reward_definition?.balance_eur??0).toLocaleString("id-ID")}</small></details>}
      {data.objectives.length?data.objectives.map(item=><div className="panel-list-row" key={item.id}><div><strong>{catalog.find(c=>c.id===item.catalog_id)?.title||"Career Objective"}</strong><small>{statusLabel(item.status)} · Deadline {dateLabel(item.deadline)}</small>{item.milestones?.length? <div className="panel-milestone-list">{item.milestones.map(m=><div className="panel-milestone-row" key={m.id}><span>{m.title}</span><small>{m.progress_snapshot?.self_reported===true?"Dilaporkan selesai · menunggu verifikasi":m.completed_at?"Terverifikasi":"Pending verification"}</small></div>)}</div>:null}</div>{item.progress_snapshot&&<small>Progress terverifikasi: {Number(item.progress_snapshot.progress_pct??0).toFixed(1)}% · Current {String(item.progress_snapshot.current_value??"—")} / Target {String(item.progress_snapshot.target_value??"—")}</small>}{item.status==="active"&&<button className="icon-button" aria-label="Batalkan objective" onClick={()=>void cancelObjective(item.id)}><Trash2 size={16}/></button>}{item.status==="completed"&&!item.reward_claimed_at&&<button className="panel-action-button" disabled={saving} onClick={()=>void claimObjectiveReward(item.id)}>Klaim Reward</button>}{item.reward_claimed_at&&<small>Reward claimed</small>}</div>):null}
      {!data.objectives.length&&catalog.length===0&&<Empty text="Katalog objective belum tersedia untuk role ini."/>}
    </div>

    <div className="workspace-card">
      <div className="section-title-row"><div><span className="section-eyebrow">PERSONAL & TEAM PLANS</span><h2>Short-Term & Long-Term Plans</h2><p>Atur target jangka pendek dan panjang.</p></div><button className="panel-action-button" onClick={()=>setShowPlan(v=>!v)} disabled={activePlans.length>=3}><Plus size={15}/> Buat Rencana</button></div>
      {showPlan&&<form className="panel-form-grid" onSubmit={createPlan}>
        <label>Template<select value={form.templateCode} onChange={e=>choosePlanTemplate(e.target.value)}><option value="">Custom Plan · Self-reported</option>{planTemplates.map(template=><option key={template.template_code} value={template.template_code}>{template.title} · {template.source_available?"Metric tersedia":"Self-reported"}</option>)}</select></label>
        <label>Horizon<select value={form.horizon} onChange={e=>setForm(v=>({...v,horizon:e.target.value}))}><option value="short_term">Short-Term</option><option value="long_term">Long-Term</option></select></label>
        <label>Prioritas<select value={form.priority} onChange={e=>setForm(v=>({...v,priority:e.target.value}))}><option value="critical">Critical</option><option value="high">High</option><option value="medium">Medium</option><option value="low">Low</option></select></label>
        <label>Judul<input required maxLength={120} value={form.title} onChange={e=>setForm(v=>({...v,title:e.target.value}))}/></label>
        <label>Deadline<input required type="datetime-local" value={form.deadline} onChange={e=>setForm(v=>({...v,deadline:e.target.value}))}/></label>
        <label>Target metric (opsional)<input type="number" step="any" value={form.targetValue} onChange={e=>setForm(v=>({...v,targetValue:e.target.value}))} disabled={!selectedPlanTemplate?.source_available}/></label>
        {selectedPlanTemplate&&<div className="panel-form-wide"><small className="panel-note">Sumber: {selectedPlanTemplate.source_metric} · {selectedPlanTemplate.metric_direction.toUpperCase()} · {selectedPlanTemplate.source_available?"Progress otomatis dari data resmi jika target diisi.":"Sumber data belum tersedia; rencana akan memakai progress self-reported."}</small></div>}
        <label className="panel-form-wide">Deskripsi<textarea maxLength={2000} rows={3} value={form.description} onChange={e=>setForm(v=>({...v,description:e.target.value}))}/></label>
        <label className="panel-form-wide">Milestone (satu judul per baris)<textarea rows={3} value={milestones} onChange={e=>setMilestones(e.target.value)}/></label>
        <div className="panel-form-wide"><small className="panel-note">Isi target angka untuk verifikasi otomatis. Jika dikosongkan, progress tetap self-reported dan tidak dapat menyelesaikan Plan secara otomatis.</small></div>
        <button className="panel-action-button" type="submit" disabled={saving||!form.title||!form.deadline}>{saving?"Menyimpan...":"Simpan Rencana"}</button>
      </form>}
      {data.plans.length?data.plans.map(plan=><div className="panel-list-row" key={plan.id}><div><strong>{plan.title}</strong><small>{plan.horizon==="short_term"?"Short-Term":"Long-Term"} · {statusLabel(plan.status)} · {statusLabel(plan.priority)} · {dateLabel(plan.deadline)}</small><small className="career-progress-line">Progress {Number(plan.progress_snapshot?.progress_pct??0).toFixed(1)}% · {Boolean(plan.progress_snapshot?.metric_key)?(plan.progress_snapshot?.verified===true?"Automatic · Verified":"Automatic · Source unavailable"): "Self-reported"}</small><details className="career-record-details"><summary>Details & milestones</summary><small>Progress yang dilaporkan bukan penyelesaian final; penyelesaian final hanya melalui verifikasi sistem.</small>{plan.description&&<p>{plan.description}</p>}{Boolean(plan.progress_snapshot?.metric_key)&&<small>Metric: {String(plan.progress_snapshot?.metric_key)} · Current {String(plan.progress_snapshot?.current_value??"—")} / Target {String(plan.progress_snapshot?.target_value??"—")}</small>}{Boolean(plan.progress_snapshot?.metric_unavailable_reason)&&<small>Source note: {String(plan.progress_snapshot?.metric_unavailable_reason)}</small>}{plan.milestones?.length?<div className="panel-milestone-list">{plan.milestones.map(m=><div className="panel-milestone-row" key={m.id}><span className={m.status==="completed"?"is-complete":""}>{m.title}</span><div><small>{m.deadline?dateLabel(m.deadline):statusLabel(m.status)}</small>{!Boolean(plan.progress_snapshot?.metric_key)&&!["completed","failed","cancelled"].includes(plan.status)&&<button className="panel-milestone-toggle" type="button" onClick={()=>void togglePlanMilestone(m.id,m.status!=="completed")} aria-label={m.status==="completed"?"Buka kembali milestone":"Tandai milestone selesai"}><CheckCircle2 size={15}/>{m.status==="completed"?"Selesai":"Tandai selesai"}</button>}{Boolean(plan.progress_snapshot?.metric_key)&&<small>{m.status==="completed"?"Verified automatically":"Automatic verification pending"}</small>}</div></div>)}</div>:null}</details>{editingPlanId===plan.id&&!Boolean(plan.progress_snapshot?.metric_key)&&<div className="panel-form-grid"><label>Status<select value={planUpdate.status} onChange={e=>setPlanUpdate(v=>({...v,status:e.target.value}))}><option value="in_progress">In Progress</option><option value="on_track">On Track</option></select></label><label>Progress (%)<input type="number" min="0" max="100" step="1" value={planUpdate.progress} onChange={e=>setPlanUpdate(v=>({...v,progress:e.target.value}))}/></label><label>Evaluasi manual<textarea rows={2} value={planUpdate.note} onChange={e=>setPlanUpdate(v=>({...v,note:e.target.value}))}/></label><button className="panel-action-button" onClick={()=>void updatePlan(plan.id)}>Simpan Progress</button></div>}</div>{!["completed","failed","cancelled"].includes(plan.status)&&<div className="panel-list-actions">{!Boolean(plan.progress_snapshot?.metric_key)&&<button className="icon-button" aria-label="Update progress" onClick={()=>{setEditingPlanId(editingPlanId===plan.id?"":plan.id);setPlanUpdate({status:plan.status==="on_track"?"on_track":"in_progress",progress:String(plan.progress_snapshot?.progress_pct??0),note:plan.evaluation_note||""})}}><RefreshCw size={16}/></button>}<button className="icon-button" aria-label="Batalkan rencana" onClick={()=>void cancelPlan(plan.id)}><Trash2 size={16}/></button></div>}</div>):<Empty text="Belum ada rencana. Buat rencana pertama untuk mulai memantau target."/>}
    </div>

    {isOwner&&<div className="workspace-card">
      <div className="section-title-row"><div><span className="section-eyebrow">DRIVER SCOUTING</span><h2>Scouting Reports</h2><p>Evaluasi kandidat untuk kebutuhan tim.</p></div></div>
      <p className="panel-note">Data Analytics Center level {scoutingCapacity?.facility_level??0} · Active slots {scoutingCapacity?.active_slots??activeScouting.length}/{scoutingCapacity?.max_slots??0} · Available {scoutingCapacity?.available_slots??0}</p>
      <form className="panel-form-grid" onSubmit={createScouting}>
        <label>Driver Candidate<select required value={scoutingForm.targetMemberId} onChange={e=>setScoutingForm(v=>({...v,targetMemberId:e.target.value}))}><option value="">Pilih Driver</option>{scoutingCandidates.map(candidate=><option key={candidate.member_id} value={candidate.member_id}>{candidate.character_name||"Driver"} · {candidate.license||"No license"} · {candidate.is_free_agent?"Free Agent":candidate.team_name||"Team"}</option>)}</select></label>
        <label>Report Depth<select value={scoutingForm.reportDepth} onChange={e=>setScoutingForm(v=>({...v,reportDepth:e.target.value}))}><option value="basic">Basic · €250.000 · 12 jam</option><option value="standard">Standard · €750.000 · 24 jam</option><option value="advanced">Advanced · €1.500.000 · 48 jam</option></select></label>
        <div className="panel-form-wide"><details className="career-info-details"><summary>What's included in each report</summary><small>Basic: public profile, available attributes, results, and core statistics. Standard: performance trends, consistency, and experience. Advanced: verified Personality, team fit, and professional tendencies.</small></details></div>
        <button className="panel-action-button" type="submit" disabled={scoutingBusy||!scoutingForm.targetMemberId||!scoutingCapacity||scoutingCapacity.available_slots<=0}>{scoutingBusy?"Memproses...":"Mulai Scouting"}</button>
      </form>
      {data.scouting.length?data.scouting.slice(0,10).map(row=>{
        const candidate=scoutingCandidates.find(item=>item.member_id===row.target_member_id);
        const expanded=expandedReportId===row.id;
        return <div className="panel-list-row" key={row.id}>
          <div><strong>{candidate?.character_name||"Driver"} · {row.report_depth.toUpperCase()} · {statusLabel(row.status)}</strong>
            <small>{dateLabel(row.requested_at)} · {Number(row.cost_eur||0).toLocaleString("de-DE",{style:"currency",currency:"EUR"})} · Selesai {dateLabel(row.completes_at)}</small>
            {row.status==="completed"&&<small>Confidence {Number(row.confidence_level??0).toFixed(1)}% · Confidence mengukur keandalan data, bukan kualitas Driver.</small>}
            {row.status==="completed"&&<button type="button" className="panel-action-button" onClick={()=>setExpandedReportId(expanded?"":row.id)}>{expanded?"Tutup Laporan":"Lihat Laporan"}</button>}
            {expanded&&row.report_payload&&<pre className="panel-scouting-payload">{JSON.stringify(row.report_payload,null,2)}</pre>}
          </div>
        </div>;
      }):<Empty text="Belum ada laporan scouting. Slot hanya tersedia setelah Data Analytics Center mencapai level 1."/>}
    </div>}

    <div className="workspace-card"><span className="section-eyebrow">COMPETITIVE HISTORY</span><h2>Rivalry & Career History</h2>
      {data.rivalries.length?data.rivalries.map((row,i)=>{
        const participants=(data.rivalry_participants||[]).filter(participant=>participant.rivalry_id===row.id).map(participant=>String(participant.display_name_snapshot||"Competitor"));
        const stats=(row.statistics||{}) as Record<string,unknown>;
        return <div className="panel-list-row" key={String(row.id||i)}>
          <div>
            <strong>{statusLabel(String(row.rivalry_type||"rivalry"))} · {statusLabel(String(row.intensity||""))}</strong>
            <small>{participants.join(" · ")||"Participants unavailable"}</small>
            <small>{statusLabel(String(row.status||""))} · Score {Number(stats.score??0).toFixed(1)}/100 · {Number(stats.encounters??0)} encounters · {dateLabel(String(row.started_at||""))}</small>
          </div>
        </div>;
      }):<Empty text="Rivalry belum terbentuk dari data kompetisi yang tervalidasi."/>}
      <h3>Career & Team Timeline</h3>{historyError&&<p className="panel-note">{historyError}</p>}{history.length?history.map(item=><div className="panel-list-row" key={item.event_scope+item.id}><div><strong>{item.summary||statusLabel(item.event_type)}</strong><small>{item.event_scope==="team"?"Team":"Career"}{item.team_name?" · "+item.team_name:""} · {dateLabel(item.occurred_at)}</small></div></div>):<Empty text="Belum ada riwayat yang dapat ditampilkan untuk akun ini."/>}{historyHasMore&&<button className="panel-action-button" onClick={()=>void loadMoreHistory()} disabled={historyBusy}>{historyBusy?"Memuat...":"Muat Riwayat Berikutnya"}</button>}
      {isOwner&&<><h3>Team History</h3>{teamHistory.length?teamHistory.map((row,i)=><div className="panel-list-row" key={String(row.id||i)}><div><strong>{String(row.summary||row.event_type||"Team event")}</strong><small>{dateLabel(String(row.occurred_at||""))}</small></div></div>):<Empty text="Riwayat tim akan terbentuk dari kontrak, transfer, dan perubahan livery."/>}<h3>Livery Revisions</h3>{liveryRevisions.length?liveryRevisions.map((row,i)=><div className="panel-list-row" key={String(row.id||i)}><div><strong>Revision #{String(row.revision_number)}</strong><small>{dateLabel(String(row.created_at||""))}</small></div></div>):<Empty text="Belum ada revisi livery yang tercatat."/>}</>}
    </div>
    <div className="workspace-card career-integrity-card"><div className="section-title-row"><div><span className="section-eyebrow">SYSTEM</span><h2>Data & Formula Status</h2></div><button className="icon-button" aria-label="Refresh" onClick={()=>void load()}><RefreshCw size={16}/></button></div><details className="career-info-details"><summary><ShieldAlert size={14}/> Sources, verification & readiness rules</summary><p>Career Objectives use official metrics and the competition calendar. Plans use authoritative metrics when available; manual fallback remains self-reported. Driver Rating and Mentality use official sources after eligibility requirements are met. Personality uses verified evidence; profil baru tersedia setelah minimal lima trait memiliki bukti yang cukup. Traits without a valid source remain unscored.</p><p>Event hasil balapan, kontrak, dan perpindahan terverifikasi menjadi sumber perubahan Mentality.</p><p>{Number(personalityStatus?.trait_coverage??0)}/8 trait memenuhi bukti (minimal 5).</p><p>Profil baru tersedia setelah minimal lima trait memiliki bukti yang cukup.</p></details></div>
  </section>;
}
function Heading({title}:{title:string}){return <header className="page-heading"><span className="section-eyebrow">CALERIS MASTERS</span><h1 className="page-title">{title}</h1></header>}
function Metric({title,value,note}:{title:string;value:string;note:string}){return <div className="panel-feature-card static"><span className="panel-feature-copy"><small>{title}</small><strong>{value}</strong><small>{note}</small></span></div>}
function Empty({text}:{text:string}){return <div className="panel-empty"><Clock3 size={20}/><p>{text}</p></div>}
