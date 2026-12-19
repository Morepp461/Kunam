import { useCallback, useEffect, useMemo, useState } from "react";
import { CheckCircle2, Clock3, Gavel, Handshake, LoaderCircle, RefreshCw, ShieldCheck, Vote } from "lucide-react";
import { supabase } from "./lib/supabase";
import "./division-takeover.css";

type Target = { target_division_key: string; available_ai_slots: number; application_status?: string | null; application_id?: string | null };
type Application = {
  id: string; season_id: string; target_division_key: string; available_ai_slots: number;
  applicant_team_id: string; applicant_team_name: string; source_division_key: string; status: string;
  poll_round?: number | null; poll_status?: string | null; poll_id?: string | null; poll_ends_at?: string | null;
  selected_team_ids?: string[] | null;
};
type RpcResult<T> = { data: T | null; error: { message: string } | null };
const divisionLabels: Record<string, string> = {
  premio: "Caleris Premio", zwei: "Caleris Zwei", tres: "Caleris Tres",
  rookies: "Caleris Rookies", development: "Caleris Development"
};

export default function DivisionTakeover() {
  const [isAdmin, setIsAdmin] = useState(false);
  const [targets, setTargets] = useState<Target[]>([]);
  const [applications, setApplications] = useState<Application[]>([]);
  const [busy, setBusy] = useState(true);
  const [actionKey, setActionKey] = useState("");
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");

  const load = useCallback(async () => {
    if (!supabase) { setError("Koneksi database belum tersedia."); setBusy(false); return; }
    setBusy(true); setError("");
    try {

      const { data: auth } = await supabase.auth.getUser();
      const userId = auth.user?.id;
      const adminResult = userId
        ? await supabase.from("site_admins").select("user_id").eq("user_id", userId).maybeSingle()
        : { data: null, error: null };
      const { data: memberId } = await supabase.rpc("caleris_current_member_id");
      const memberResult = memberId
        ? await supabase.from("members").select("role").eq("id", memberId).maybeSingle()
        : { data: null, error: null };
      const admin = Boolean(adminResult.data) || memberResult.data?.role === "FIA";
      setIsAdmin(admin);
      const targetResult = await supabase.rpc("member_get_available_division_takeover_targets") as RpcResult<Target[]>;
      if (targetResult.error) throw new Error(targetResult.error.message);
      setTargets(Array.isArray(targetResult.data) ? targetResult.data : []);
      if (admin) {
        const appResult = await supabase.rpc("admin_list_division_takeover_applications") as RpcResult<Application[]>;
        if (appResult.error) throw new Error(appResult.error.message);
        setApplications(Array.isArray(appResult.data) ? appResult.data : []);
      } else setApplications([]);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Division Takeover gagal dimuat.");
    } finally { setBusy(false); }
  }, []);

  useEffect(() => { void load(); }, [load]);

  const grouped = useMemo(() => {
    const map = new Map<string, Application[]>();
    for (const app of applications) {
      const rows = map.get(app.target_division_key) || [];
      rows.push(app); map.set(app.target_division_key, rows);
    }
    return [...map.entries()].map(([targetKey, rows]) => ({ targetKey, rows }));
  }, [applications]);

  async function run(key: string, name: string, args: Record<string, unknown>) {
    if (!supabase) return;
    setActionKey(key); setError(""); setNotice("");
    try {

      const { data, error: rpcError } = await supabase.rpc(name, args);
      if (rpcError) throw rpcError;
      const status = data && typeof data === "object" && "status" in data ? String((data as {status: unknown}).status) : "updated";
      setNotice(status.replaceAll("_", " "));
      await load();
    } catch (e) {
      setError(e instanceof Error ? e.message : "Aksi gagal diproses.");
    } finally { setActionKey(""); }
  }

  const pendingLabel = (status?: string | null) => status === "completed" ? "Selesai"
    : status === "selected" ? "Menunggu persetujuan FIA/Admin"
    : status === "rejected" ? "Ditolak"
    : status === "pending" ? "Menunggu review" : "Belum mengajukan";

  return <section className="workspace division-takeover-page">
    <div className="division-takeover-heading">
      <div><span className="section-eyebrow">CALERIS DIVISION LIFECYCLE</span>
        <h1>Division Takeover</h1>
        <p>Human Team Owner dapat mengajukan satu tingkat ke divisi di atasnya. Pengajuan dihitung per divisi dan jumlah slot AI yang tersedia, bukan memilih AI Team tertentu lebih dulu.</p>
      </div>
      <button type="button" className="action" onClick={() => void load()} disabled={busy || Boolean(actionKey)}><RefreshCw size={15}/> Refresh</button>
    </div>
    {error && <div className="division-takeover-message is-error" role="alert">{error}</div>}
    {notice && <div className="division-takeover-message is-success" role="status">{notice}</div>}
    {isAdmin && <div className="workspace-card division-takeover-admin">

      <div className="section-title-row"><div><span className="section-eyebrow">FIA / ADMIN CONTROL</span><h2>Application Review</h2></div><span className="empty-tag">{applications.length} aplikasi</span></div>
      {busy ? <p className="panel-table-empty">Memuat aplikasi...</p> : grouped.length === 0 ? <p className="panel-table-empty">Belum ada aplikasi takeover.</p> :
        grouped.map(group => {
          const rows = group.rows;
          const first = rows[0];
          const pending = rows.filter(row => row.status === "pending");
          const selected = rows.filter(row => row.status === "selected");
          const slots = first.available_ai_slots || 0;
          const voteStatus = first.poll_status;
          const endsAt = first.poll_ends_at ? new Date(first.poll_ends_at) : null;
          const voteEnded = Boolean(endsAt && endsAt.getTime() <= Date.now());
          const needsSelection = pending.length + selected.length > slots;
          return <article className="division-takeover-target-group" key={group.targetKey}>
            <div className="division-takeover-target-title"><div><strong>{divisionLabels[group.targetKey] || group.targetKey}</strong><span>{slots} slot AI tersedia · {rows.length} aplikasi aktif</span></div>
              <span className="empty-tag">{selected.length} terpilih</span></div>
            <div className="division-takeover-candidates">
              {rows.map(app => <div className="division-takeover-candidate" key={app.id}>

                <div><strong>{app.applicant_team_name}</strong><small>{divisionLabels[app.source_division_key] || app.source_division_key} · {pendingLabel(app.status)}</small></div>
                {app.status === "selected" && <span className="division-takeover-selected"><CheckCircle2 size={14}/> Terpilih</span>}
                {app.status === "pending" && (voteStatus === "admin_review_required" || (!first.poll_id && needsSelection)) &&
                  <button className="action" disabled={Boolean(actionKey)} onClick={() => void run(app.id, "admin_select_division_takeover_candidate", {p_application_id: app.id})}><ShieldCheck size={14}/> Pilih kandidat</button>}
                {app.status === "pending" && !first.poll_id && !needsSelection &&
                  <button className="action primary" disabled={Boolean(actionKey)} onClick={() => void run(app.id, "admin_finalize_division_takeover", {p_application_id: app.id, p_approve: true})}><ShieldCheck size={14}/> Setujui & tukar slot</button>}
                {app.status === "selected" && <button className="action primary" disabled={Boolean(actionKey)} onClick={() => void run(app.id, "admin_finalize_division_takeover", {p_application_id: app.id, p_approve: true})}><ShieldCheck size={14}/> Setujui & tukar slot</button>}
                {(app.status === "pending" || app.status === "selected") && <button className="action danger" disabled={Boolean(actionKey)} onClick={() => void run(app.id, "admin_finalize_division_takeover", {p_application_id: app.id, p_approve: false})}>Tolak</button>}
              </div>)}
            </div>

            <div className="division-takeover-actions">
              {!first.poll_id && pending.length > slots && <span className="division-takeover-vote-clock">Voting dua putaran hanya dibuka jika masih ada minimal 4 hari sebelum batas H-2 (H-6 sebelum Pre Season). Jika tidak cukup, FIA/Admin memilih manual.</span>}
              {!first.poll_id && pending.length > slots && <button className="action" disabled={Boolean(actionKey)} onClick={() => void run(group.targetKey, "admin_open_division_takeover_vote", {p_target_division_key: group.targetKey})}><Vote size={14}/> Buka voting 48 jam</button>}
              {voteStatus === "open" && voteEnded && <button className="action" disabled={Boolean(actionKey)} onClick={() => void run(group.targetKey, "admin_resolve_division_takeover_vote", {p_target_division_key: group.targetKey})}><Gavel size={14}/> Selesaikan voting</button>}
              {voteStatus === "open" && !voteEnded && endsAt && <span className="division-takeover-vote-clock"><Clock3 size={14}/> {first.poll_round === 2 ? "Final vote ditutup " : "Voting ditutup "}{endsAt.toLocaleString("id-ID")}</span>}
              {voteStatus === "admin_review_required" && <span className="division-takeover-vote-clock">Rata-rata atribut masih seri. FIA/Admin memilih dari kandidat yang seri.</span>}
              {!first.poll_id && pending.length <= slots && <span className="division-takeover-vote-clock">Voting tidak diperlukan. Semua aplikasi dapat ditinjau langsung.</span>}
            </div>
          </article>;
        })}
    </div>}
    <div className="workspace-card division-takeover-owner">

      <div className="section-title-row"><div><span className="section-eyebrow">HUMAN TEAM OWNER</span><h2>Available AI Team Slots</h2></div><span className="empty-tag">Adjacent division only</span></div>
      {busy ? <p className="panel-table-empty">Memuat slot divisi...</p> : targets.length === 0
        ? <p className="panel-table-empty">Belum ada slot takeover yang memenuhi syarat. Jendela pengajuan dibuka setelah End Season difinalisasi dan ditutup dua hari sebelum Pre Season berikutnya.</p>
        : <div className="division-takeover-targets">{targets.map(target => <article className="division-takeover-target-card" key={target.target_division_key}>
          <div><span className="section-eyebrow">{divisionLabels[target.target_division_key] || target.target_division_key}</span><h3>{target.available_ai_slots} AI Team slot tersedia</h3>
            <p>{target.application_id ? pendingLabel(target.application_status) : "Ajukan untuk mengambil satu slot AI Team di divisi ini."}</p></div>
          <button className="action primary" disabled={Boolean(target.application_id) || Boolean(actionKey)}
            onClick={() => void run(target.target_division_key, "member_apply_for_division_takeover", {p_target_division_key: target.target_division_key})}>
            <Handshake size={15}/>{target.application_id ? "Sudah diajukan" : "Ajukan takeover"}
          </button>
        </article>)}</div>}
    </div>
    <p className="panel-note">Setelah disetujui, Human Team naik satu divisi dan AI Team yang tergantikan turun ke divisi asal Human Team. Pertukaran slot dilakukan atomik setelah persetujuan FIA/Admin.</p>

    {actionKey && <span className="division-takeover-working"><LoaderCircle size={14}/> Memproses aksi...</span>}
  </section>;
}


