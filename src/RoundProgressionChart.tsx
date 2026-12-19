import { useEffect, useMemo, useRef, useState } from "react";
import { CartesianGrid, Line, LineChart, Tooltip, XAxis, YAxis } from "recharts";
import { sortProgressionSeriesByLatestPosition } from "./lib/roundProgression";
import type { RoundProgressionSeries } from "./lib/roundProgression";
import { renderDriverCharacterThumbnails } from "./lib/driverCharacter";
import { AIIdentityBadge } from "./EntityProfileLink";

type Round = { id: string; round_number: number; title?: string | null };
type Props = {
  kind: "driver" | "team";
  title: string;
  rounds: Round[];
  series: RoundProgressionSeries[];
};

const validImage = (value: string | null) => !!value && /^(https?:|data:image\/)/i.test(value);
const squareDot = (color: string) => (props: any) => {
  if (props.value == null || !Number.isFinite(props.cx) || !Number.isFinite(props.cy)) return null;
  return <rect x={props.cx - 4.5} y={props.cy - 4.5} width="9" height="9" rx="1" fill={color} stroke="#f7f3e9" strokeWidth=".8"/>;
};

export default function RoundProgressionChart({ kind, title, rounds, series }: Props) {
  const scrollRef = useRef<HTMLDivElement>(null);
  const [driverAvatars, setDriverAvatars] = useState<Record<string, string>>({});
  const [avatarFailed, setAvatarFailed] = useState(false);
  const driverSignature = useMemo(() => series.map((item) => [item.id, item.name, item.characterGender ?? ""].join(":")).join("|"), [series]);
  useEffect(() => {
    if (kind !== "driver" || !series.length) return;
    let cancelled = false;
    let started = false;
    let observer: IntersectionObserver | undefined;
    const start = () => {
      if (started) return;
      started = true;
      void renderDriverCharacterThumbnails(series.map((item) => ({ id: item.id, name: item.name, gender: item.characterGender })), (id, image) => {
        if (!cancelled) setDriverAvatars((current) => current[id] === image ? current : { ...current, [id]: image });
      }).catch((error) => {
        if (!cancelled) { console.warn("Driver character avatar render failed:", error); setAvatarFailed(true); }
      });
    };
    const target = scrollRef.current;
    if (!target || typeof IntersectionObserver === "undefined") { start(); return () => { cancelled = true; }; }
    observer = new IntersectionObserver((entries) => {
      if (entries.some((entry) => entry.isIntersecting)) { observer?.disconnect(); start(); }
    }, { rootMargin: "180px" });
    observer.observe(target);
    return () => { cancelled = true; observer?.disconnect(); };
  }, [kind, driverSignature]);

  const plotWidth = Math.max(880, rounds.length * 44);
  const plotHeight = Math.max(260, series.length * 32 + 72);
  const chartSeries = useMemo(() => series.map((item, index) => ({ ...item, dataKey: "series_" + index })), [series]);
  const rankedLegendSeries = useMemo(() => sortProgressionSeriesByLatestPosition(series).map((item) => {
    let lastPosition: number | null = null;
    for (let index = item.positions.length - 1; index >= 0; index--) {
      const position = item.positions[index];
      if (position !== null && Number.isFinite(position)) { lastPosition = position; break; }
    }
    return { ...item, lastPosition };
  }), [series]);
  const chartData = useMemo(() => rounds.map((round, roundIndex) => {
    const row: Record<string, string | number | null> = { round: "R" + round.round_number };
    chartSeries.forEach((item) => { row[item.dataKey] = item.positions[roundIndex] ?? null; });
    return row;
  }), [rounds, chartSeries]);
  const hasPositions = series.some((item) => item.positions.some((position) => position !== null));

  return <section className="s5-card s5-progression-card">
    <div className="s5-card-head"><div>
      <span>{kind === "driver" ? "DRIVER CHAMPIONSHIP" : "TEAM CHAMPIONSHIP"} · ROUND 1–25</span>
      <h2>{title}</h2>
      <p>Perubahan posisi klasemen setelah setiap round resmi diproses.</p>
    </div><span className="s5-progression-count">{series.length} {kind === "driver" ? "DRIVERS" : "TEAMS"}</span></div>
    {!rounds.length ? <div className="s5-empty">Jadwal round untuk divisi ini belum tersedia.</div> :
      !series.length ? <div className="s5-empty">Belum ada peserta untuk divisi ini.</div> :
      <div className="s5-progression-scroll" ref={scrollRef}>
        <div className="s5-progression-layout">
          <div className="s5-progression-plot" role="img" aria-label={title + " dari Round 1 sampai Round " + rounds[rounds.length - 1].round_number}>
            <LineChart width={plotWidth} height={plotHeight} data={chartData} margin={{ top: 20, right: 16, bottom: 12, left: 0 }}>
              <CartesianGrid stroke="rgba(255,255,255,.09)" strokeDasharray="3 4" vertical/>
              <XAxis dataKey="round" interval={0} tickLine={false} axisLine={false} tick={{ fill: "#c8cbd0", fontSize: 9, fontWeight: 800 }}/>
              <YAxis reversed domain={[1, Math.max(2, series.length)]} ticks={series.map((_, index) => index + 1)} allowDecimals={false} tickFormatter={(value) => "P" + value} tickLine={false} axisLine={false} width={38} tick={{ fill: "#858b93", fontSize: 10, fontWeight: 700 }}/>
              <Tooltip labelFormatter={(label) => "Round " + String(label).replace(/^R/, "")} formatter={(value: any) => [value == null ? "—" : "P" + value, "Posisi"]} contentStyle={{ background: "#17191d", border: "1px solid rgba(198,163,58,.35)", borderRadius: 5, color: "#f4f0e8", fontSize: 11 }} labelStyle={{ color: "#d8c184", fontWeight: 800 }}/>
              {chartSeries.map((item) => <Line key={item.id} type="linear" dataKey={item.dataKey} name={item.isAI ? item.name + " · AI" : item.name} stroke={item.color} strokeWidth={2.5} dot={squareDot(item.color)} activeDot={{ r: 5, stroke: "#fff", strokeWidth: 1 }} connectNulls={false} isAnimationActive={false}/>)}
            </LineChart>
            {!hasPositions && <div className="s5-progression-empty">Belum ada klasemen round yang dapat divisualisasikan.</div>}
          </div>
          <div className="s5-progression-legend" style={{ height: plotHeight }} aria-label={kind === "driver" ? "Daftar avatar Driver, diurutkan berdasarkan posisi terakhir" : "Daftar logo tim, diurutkan berdasarkan posisi terakhir"}>
            {rankedLegendSeries.map((item, index) => {
              const image = kind === "driver" ? driverAvatars[item.id] || null : item.imageUrl;
              const plotTop = 20;
              const plotBottom = 12;
              const plotRange = Math.max(0, plotHeight - plotTop - plotBottom);
              const fallbackY = plotTop + (rankedLegendSeries.length > 1 ? index / (rankedLegendSeries.length - 1) : 0) * plotRange;
              const markerY = item.lastPosition === null
                ? fallbackY
                : plotTop + ((item.lastPosition - 1) / Math.max(1, series.length - 1)) * plotRange;
              return <div className="s5-progression-legend-item" key={item.id} style={{ top: markerY }}>
                {validImage(image) ? <img className={kind === "driver" ? "is-driver" : "is-team"} src={image!} alt={kind === "driver" ? "Avatar karakter " + item.name : "Logo " + item.name} loading="lazy"/> :
                  <span className={"s5-progression-identity-fallback " + (kind === "driver" ? "is-driver" : "is-team")} style={{ background: kind === "driver" ? "#30343a" : item.color }}>
                    {kind === "driver" ? <svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="8" r="4" fill="#aeb4bd"/><path d="M4 22c.7-5.1 3.3-7.5 8-7.5s7.3 2.4 8 7.5" fill="#aeb4bd"/></svg> : null}
                  </span>}
                <span className="s5-progression-legend-name" title={item.name}>{item.name}{item.isAI&&<> <AIIdentityBadge/></>}</span>
                <strong>{item.lastPosition ? "P" + item.lastPosition : "—"}</strong>
              </div>;
            })}
          </div>
        </div>
      </div>}
    <p className="s5-progression-note">Posisi dihitung dari akumulasi poin resmi. {kind === "driver" ? (avatarFailed ? "Sebagian avatar karakter 3D tidak dapat dirender di perangkat ini." : "Avatar berasal dari karakter Driver 3D Caleris, bukan foto profil member.") : "Poin tim mengikuti tim yang tercatat pada hasil race tiap round."}</p>
  </section>;
}
