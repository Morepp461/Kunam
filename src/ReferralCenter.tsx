import { useCallback, useEffect, useMemo, useState } from "react";
import { Copy, Gift, RefreshCw, ShieldCheck, Users, Wallet, RotateCcw, Ban, Search, Link2 } from "lucide-react";
import { supabase } from "./lib/supabase";
import { getNextReferralMilestone, REFERRAL_TIER_RULES } from "./lib/referral";
import "./referral.css";

type ReferralRow = {
  id: string;
  status: "pending" | "qualified" | "invalidated";
  referral_code: string;
  created_at: string;
  qualified_at: string | null;
  qualification_role: string | null;
  tier_at_qualification: string | null;
  referrer_reward_eur: number;
  shop_bonus_paid_at: string | null;
  invalidation_reason: string | null;
  risk_status: 'clear' | 'review';
  risk_reason: string | null;
  referrer_member_id: string;
  referrer_name: string;
  referrer_role: string;
  referrer_member_code: string | null;
  referred_user_id: string;
  referred_member_id: string | null;
  referred_name: string;
  referred_role: string | null;
  referred_member_code: string | null;
};

type EligibleReferrer = { member_id: string; member_name: string; member_role: string; member_code: string | null; referral_code: string };
type AdminData = { referrals: ReferralRow[]; eligible_referrers: EligibleReferrer[]; audit_logs: Array<Record<string, any>>; stats: Record<string, any> };
type MemberSummary = {
  eligible: boolean;
  role?: string;
  referral_code?: string;
  qualified_referrals?: number;
  pending_referrals?: number;
  current_tier?: string;
  total_referrer_rewards_eur?: number;
  shop_bonus_count?: number;
  referrals?: Array<Record<string, any>>;
  my_referral?: { status: string; referrer_name: string; referrer_role: string; qualification_role: string | null; qualified_at: string | null; member_reward_paid: boolean } | null;
  member_reward_eur?: number;
};

const eur = (value: number | string | null | undefined) => "€" + Number(value || 0).toLocaleString("de-DE", { maximumFractionDigits: 0 });
const roleName = (role: string | null | undefined) => role === "Owner" ? "Team Owner" : role || "Belum ditentukan";
const dateLabel = (value: string | null | undefined) => value ? new Date(value).toLocaleString("id-ID", { dateStyle: "medium", timeStyle: "short" }) : "—";

export default function ReferralCenter({ adminMode = false }: { adminMode?: boolean }) {
  const [summary, setSummary] = useState<MemberSummary | null>(null);
  const [adminData, setAdminData] = useState<AdminData | null>(null);
  const [busy, setBusy] = useState(true);
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");
  const [search, setSearch] = useState("");
  const [reason, setReason] = useState<Record<string, string>>({});
  const [targetReferrer, setTargetReferrer] = useState<Record<string, string>>({});

  const load = useCallback(async () => {
    if (!supabase) { setError("Supabase belum dikonfigurasi."); setBusy(false); return; }
    setBusy(true); setError("");
    const tasks = [supabase.rpc("caleris_referral_my_dashboard")];
    if (adminMode) tasks.push(supabase.rpc("caleris_referral_admin_list"));
    const results = await Promise.all(tasks);
    if (results[0].error) setError(results[0].error.message);
    else setSummary(results[0].data as MemberSummary);
    if (adminMode) {
      const adminResult = results[1];
      if (adminResult?.error) setError(adminResult.error.message);
      else setAdminData(adminResult?.data as AdminData);
    }
    setBusy(false);
  }, [adminMode]);

  useEffect(() => { void load(); }, [load]);

  const inviteUrl = summary?.referral_code ? window.location.origin + "/?ref=" + encodeURIComponent(summary.referral_code) : "";
  const milestone = getNextReferralMilestone(summary?.qualified_referrals || 0);
  const filteredReferrals = useMemo(() => {
    const rows = adminData?.referrals || [];
    const query = search.trim().toLowerCase();
    if (!query) return rows;
    return rows.filter((row) => [row.referrer_name, row.referred_name, row.referral_code, row.referrer_member_code, row.referred_member_code, row.status].join(" ").toLowerCase().includes(query));
  }, [adminData, search]);

  const copyInvite = async () => {
    if (!inviteUrl) return;
    try { await navigator.clipboard.writeText(inviteUrl); setNotice("Invite link berhasil disalin."); }
    catch { setNotice("Clipboard tidak tersedia di browser ini. Salin link dari kolom undangan."); }
  };

  const runAdminAction = async (row: ReferralRow, action: "reassign" | "invalidate" | "restore" | "flag" | "clear_review") => {
    if (!supabase) return;
    const why = (reason[row.id] || "").trim();
    if (why.length < 3) { setNotice("Alasan Admin minimal 3 karakter."); return; }
    setBusy(true); setNotice(""); setError("");
    let result;
    if (action === "reassign") {
      const next = targetReferrer[row.id] || row.referrer_member_id;
      if (next === row.referrer_member_id) { setBusy(false); setNotice("Pilih referrer yang berbeda."); return; }
      result = await supabase.rpc("caleris_referral_admin_reassign", { p_referral_id: row.id, p_new_referrer_member_id: next, p_reason: why });
    } else if (action === "invalidate") {
      result = await supabase.rpc("caleris_referral_admin_invalidate", { p_referral_id: row.id, p_reason: why });
    } else if (action === "restore") {
      result = await supabase.rpc("caleris_referral_admin_restore", { p_referral_id: row.id, p_reason: why });
    } else if (action === "flag") {
      result = await supabase.rpc("caleris_referral_admin_flag_review", { p_referral_id: row.id, p_reason: why });
    } else {
      result = await supabase.rpc("caleris_referral_admin_clear_review", { p_referral_id: row.id, p_reason: why });
    }
    setBusy(false);
    if (result.error) { setError(result.error.message); return; }
    setReason((current) => ({ ...current, [row.id]: "" }));
    setNotice(action === "reassign" ? "Atribusi referral diperbarui." : action === "invalidate" ? "Referral dibatalkan dan ledger dikoreksi." : action === "restore" ? "Referral dipulihkan." : action === "flag" ? "Referral ditandai untuk pemeriksaan Admin." : "Pemeriksaan referral ditutup.");
    await load();
  };

  if (busy && !summary && !adminData) return <section className="workspace referral-page"><div className="referral-empty">Memuat Referral CALERIS...</div></section>;

  return <section className="workspace referral-page">
    <header className="page-heading">
      <span className="section-eyebrow">{adminMode ? "ADMINISTRATION · REFERRAL CONTROL" : "CALERIS MASTERS · MEMBER PROGRAM"}</span>
      <h1 className="page-title">{adminMode ? "Referral Management" : "Referral Program"}</h1>
      <p className="page-description">{adminMode ? "Kelola atribusi, status, reward, dan audit referral dengan pencatatan ledger." : "Bagikan invite link pribadi dan pantau referral sukses serta reward lifetime."}</p>
    </header>
    {error && <div className="referral-notice" role="alert">{error}</div>}
    {notice && <div className="referral-notice" role="status">{notice}</div>}
    {summary?.my_referral && <section className="referral-intro">
      <span className="section-eyebrow">YOUR INVITATION</span>
      <h2>Referral dari {summary.my_referral.referrer_name}</h2>
      <p>Status: <strong>{summary.my_referral.status}</strong>{summary.my_referral.qualification_role ? " · " + roleName(summary.my_referral.qualification_role) : ""}</p>
      <p>{summary.my_referral.status === "qualified" ? "Bonus member baru " + eur(summary.member_reward_eur || 0) + (summary.my_referral.member_reward_paid ? " sudah dibayarkan ke wallet." : " sedang menunggu settlement.") : summary.my_referral.status === "invalidated" ? "Referral ini dibatalkan oleh Admin." : "Bonus member baru €2.500.000 dibayarkan setelah qualification sesuai role selesai."}</p>
    </section>}
    {summary?.eligible && <section className="referral-hero">
      <article className="referral-intro">
        <span className="section-eyebrow">PERSONAL INVITE LINK</span>
        <h2>Undang member ke CALERIS</h2>
        <p>Referral baru dihitung setelah Driver bergabung dengan tim atau Team Owner berhasil membuat tim. Link ini mengunci atribusi saat proses Paddock Access.</p>
        <div className="referral-code-value"><input readOnly value={inviteUrl} aria-label="Personal referral invite link"/><button className="referral-copy-button" onClick={() => void copyInvite()}><Copy size={15}/> Salin link</button></div>
        <small className="referral-muted">Kode pribadi: {summary.referral_code}</small>
      </article>
      <article className="referral-code-card">
        <span className="section-eyebrow">CURRENT LIFETIME TIER</span>
        <h2>{summary.current_tier === "None" ? "Belum memiliki tier" : summary.current_tier}</h2>
        <p className="referral-muted">{summary.qualified_referrals || 0} referral sukses · {summary.pending_referrals || 0} menunggu qualification</p>
        {milestone ? <p>Target berikutnya: <strong>{milestone.tier}</strong> pada {milestone.target} referral sukses.</p> : <p>Tier tertinggi sudah tercapai.</p>}
      </article>
    </section>}
    {summary?.eligible && <section className="referral-stat-grid">
      <article className="referral-stat"><span>Referral sukses</span><strong>{summary.qualified_referrals || 0}</strong></article>
      <article className="referral-stat"><span>Menunggu qualification</span><strong>{summary.pending_referrals || 0}</strong></article>
      <article className="referral-stat"><span>Total reward referrer</span><strong>{eur(summary.total_referrer_rewards_eur)}</strong></article>
      <article className="referral-stat"><span>Bonus Shop diterima</span><strong>{summary.shop_bonus_count || 0}×</strong></article>
    </section>}
    {summary?.eligible && <section>
      <div className="section-title-row"><div><span className="section-eyebrow">LIFETIME REWARD LADDER</span><h2>Referral Tier</h2></div><Gift size={20}/></div>
      <div className="referral-tier-grid">{REFERRAL_TIER_RULES.map((tier) => <article key={tier.tier} className={"referral-tier-card" + (summary.current_tier === tier.tier ? " active" : "")}><span>{tier.minimum}–{Number.isFinite(tier.maximum) ? tier.maximum : "∞"} referral sukses</span><strong>{tier.tier}</strong><b>{eur(tier.reward)} / referral</b></article>)}</div>
    </section>}
    {summary && !summary.eligible && !adminMode && <div className="referral-empty"><ShieldCheck size={24}/><h2>Referral belum tersedia</h2><p>Personal referral link tersedia untuk role Driver, Team Owner, dan FIA yang ditetapkan melalui undangan Admin.</p></div>}
    {summary?.eligible && <section>
      <div className="section-title-row"><div><span className="section-eyebrow">REFERRAL HISTORY</span><h2>Aktivitas undangan</h2></div><button className="referral-action" onClick={() => void load()} disabled={busy}><RefreshCw size={14}/> Refresh</button></div>
      <div className="referral-list">{(summary.referrals || []).length ? summary.referrals?.map((row: any) => <article className="referral-row" key={row.id}><div><strong>Referral #{String(row.id).slice(0, 8).toUpperCase()}</strong><small>{dateLabel(row.created_at)} · {row.qualification_role ? roleName(row.qualification_role) : "Role belum aktif"}</small></div><span className={"referral-status " + row.status}>{row.status}</span><div><strong>{row.tier_at_qualification || "—"}</strong><small>{row.referrer_reward_eur ? eur(row.referrer_reward_eur) : "Belum dibayar"}</small></div><div><strong>{row.shop_bonus_paid ? "Bonus Shop dibayar" : "Bonus Shop belum ada"}</strong><small>{dateLabel(row.qualified_at)}</small></div></article>) : <div className="referral-empty">Belum ada referral yang tercatat.</div>}</div>
    </section>}
    {adminMode && adminData && <>
      <section className="referral-stat-grid">
        <article className="referral-stat"><span>Total referral</span><strong>{adminData.stats.total || 0}</strong></article>
        <article className="referral-stat"><span>Pending</span><strong>{adminData.stats.pending || 0}</strong></article>
        <article className="referral-stat"><span>Qualified</span><strong>{adminData.stats.qualified || 0}</strong></article>
        <article className="referral-stat"><span>Invalidated</span><strong>{adminData.stats.invalidated || 0}</strong></article>
        <article className="referral-stat"><span>Perlu review</span><strong>{adminData.stats.review_required || 0}</strong></article>
        <article className="referral-stat"><span>Bonus Shop dibayar</span><strong>{adminData.stats.shop_bonus_count || 0}× · {eur(adminData.stats.shop_bonus_total_eur)}</strong></article>
        <article className="referral-stat"><span>Bonus member dibayar</span><strong>{eur(adminData.stats.member_rewards_eur)}</strong></article>
        <article className="referral-stat"><span>Reward referrer dibayar</span><strong>{eur(adminData.stats.referrer_rewards_eur)}</strong></article>
      </section>
      <section>
        <div className="section-title-row"><div><span className="section-eyebrow">ADMIN REVIEW</span><h2>Referral Records</h2></div><Users size={20}/></div>
        <div className="referral-admin-toolbar"><Search size={16}/><input value={search} onChange={(event) => setSearch(event.target.value)} placeholder="Cari nama, Member ID, kode, atau status..."/><button className="referral-action" onClick={() => void load()} disabled={busy}><RefreshCw size={14}/> Refresh</button></div>
        <div className="referral-list">{filteredReferrals.length ? filteredReferrals.map((row) => <article className="referral-admin-card" key={row.id}>
          <div className="referral-admin-head"><div><strong>{row.referred_name} ← {row.referrer_name}</strong><small className="referral-muted">{roleName(row.referred_role)} · kode {row.referral_code} · {dateLabel(row.created_at)}</small></div><span className={"referral-status " + row.status}>{row.status}</span>{row.risk_status === "review" && <span className="referral-status review">Perlu review</span>}</div>
          <div className="referral-row"><div><small>Qualification</small><strong>{row.qualification_role ? roleName(row.qualification_role) : "Pending"}</strong></div><div><small>Tier reward</small><strong>{row.tier_at_qualification || "—"} · {eur(row.referrer_reward_eur)}</strong></div><div><small>Bonus Shop</small><strong>{dateLabel(row.shop_bonus_paid_at)}</strong></div><div><small>Member</small><strong>{row.referred_member_code || row.referred_user_id.slice(0, 8)}</strong></div></div>
          <div className="referral-admin-controls">
            <select value={targetReferrer[row.id] || row.referrer_member_id} onChange={(event) => setTargetReferrer((current) => ({ ...current, [row.id]: event.target.value }))} disabled={row.status === "invalidated"} aria-label="Pilih referrer baru">
              {adminData.eligible_referrers.map((member) => <option key={member.member_id} value={member.member_id}>{member.member_name} · {roleName(member.member_role)} · {member.member_code || member.referral_code}</option>)}
            </select>
            <input value={reason[row.id] || ""} onChange={(event) => setReason((current) => ({ ...current, [row.id]: event.target.value }))} placeholder="Alasan wajib untuk tindakan Admin" maxLength={240}/>
            <div className="referral-admin-actions">
              <button className="referral-action" disabled={busy || row.status === "invalidated"} onClick={() => void runAdminAction(row, "reassign")}><Link2 size={14}/> Ubah referrer</button>
              {row.status === "invalidated" ? <button className="referral-action" disabled={busy} onClick={() => void runAdminAction(row, "restore")}><RotateCcw size={14}/> Pulihkan</button> : <button className="referral-action" disabled={busy} onClick={() => void runAdminAction(row, "invalidate")}><Ban size={14}/> Batalkan</button>}
              {row.risk_status === "review" ? <button className="referral-action" disabled={busy} onClick={() => void runAdminAction(row, "clear_review")}><ShieldCheck size={14}/> Selesaikan review</button> : <button className="referral-action" disabled={busy} onClick={() => void runAdminAction(row, "flag")}><ShieldCheck size={14}/> Tandai review</button>}
            </div>
          </div>
          {row.invalidation_reason && <small className="referral-muted">Alasan pembatalan: {row.invalidation_reason}</small>}{row.risk_reason && <small className="referral-muted">Catatan review: {row.risk_reason}</small>}
        </article>) : <div className="referral-empty">Tidak ada referral yang cocok.</div>}</div>
      </section>
      <section>
        <div className="section-title-row"><div><span className="section-eyebrow">REFERRAL ANALYTICS</span><h2>Qualification Breakdown</h2></div><Gift size={20}/></div>
        <div className="referral-tier-grid">
          <article className="referral-tier-card"><strong>By role</strong>{(adminData.stats.qualification_by_role || []).map((item: any) => <span key={item.role}>{roleName(item.role)} · {item.count}</span>)}</article>
          <article className="referral-tier-card"><strong>By season</strong>{(adminData.stats.qualification_by_season || []).map((item: any, index: number) => <span key={item.season_id || index}>{item.season} · {item.count}</span>)}</article>
          <article className="referral-tier-card"><strong>By period</strong>{(adminData.stats.qualification_by_period || []).map((item: any, index: number) => <span key={item.period + index}>{item.period} · {item.count}</span>)}</article>
          <article className="referral-tier-card"><strong>By month</strong>{(adminData.stats.qualification_by_month || []).map((item: any) => <span key={item.month}>{item.month} · {item.count}</span>)}</article>
        </div>
      </section>
      <section>
        <div className="section-title-row"><div><span className="section-eyebrow">ECONOMY AUDIT</span><h2>Referral Audit Trail</h2></div><Wallet size={20}/></div>
        <div className="referral-audit-list">{adminData.audit_logs.slice(0, 30).map((entry, index) => <article className="referral-audit-card" key={entry.id || index}><strong>{String(entry.action).replaceAll("_", " ")}</strong><small className="referral-muted">{dateLabel(entry.created_at)} · {entry.reason || "System event"} · {String(entry.referral_id).slice(0, 8)}</small></article>)}</div>
      </section>
    </>}
  </section>;
}
