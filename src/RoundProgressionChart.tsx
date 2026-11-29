import { useEffect, useId, useMemo, useRef, useState } from "react";
import type { RoundProgressionSeries } from "./lib/roundProgression";
import { renderDriverCharacterThumbnails } from "./lib/driverCharacter";

type Round = { id: string; round_number: number; title?: string | null };
type Props = {
  kind: "driver" | "team";
  title: string;
  rounds: Round[];
  series: RoundProgressionSeries[];
};

const LABEL_WIDTH = 42;
const COLUMN_WIDTH = 42;
const LEGEND_WIDTH = 190;
const ROW_HEIGHT = 32;
const TOP = 38;
const BOTTOM = 20;
const validImage = (value: string | null) => !!value && /^(https?:|data:image\/)/i.test(value);

export default function RoundProgressionChart({ kind, title, rounds, series }: Props) {
  const clipId = useId().replace(/:/g, "");
  const scrollRef = useRef<HTMLDivElement>(null);
  const [driverAvatars, setDriverAvatars] = useState<Record<string, string>>({});
  const [avatarFailed, setAvatarFailed] = useState(false);
  const driverSignature = useMemo(() => series.map((item) => [item.id, item.name, item.characterGender ?? ""].join(":")).join("|"), [series]);
  useEffect(() => {
    if (kind !== "driver") return;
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
  const prepared = series;
  const count = Math.max(1, prepared.length);
  const plotWidth = Math.max(0, rounds.length - 1) * COLUMN_WIDTH;
  const legendX = LABEL_WIDTH + plotWidth + 44;
  const width = legendX + LEGEND_WIDTH;
  const height = TOP + count * ROW_HEIGHT + BOTTOM;
  const xAt = (index: number) => LABEL_WIDTH + 12 + index * COLUMN_WIDTH;
  const yAt = (position: number) => TOP + (position - 0.5) * ROW_HEIGHT;
  const hasPositions = prepared.some((item) => item.positions.some((position) => position !== null));

  return <section className="s5-card s5-progression-card">
    <div className="s5-card-head"><div>
      <span>{kind === "driver" ? "DRIVER CHAMPIONSHIP" : "TEAM CHAMPIONSHIP"} · ROUND 1–25</span>
      <h2>{title}</h2>
      <p>Perubahan posisi klasemen setelah setiap round resmi diproses.</p>
    </div><span className="s5-progression-count">{prepared.length} {kind === "driver" ? "DRIVERS" : "TEAMS"}</span></div>
    {!rounds.length ? <div className="s5-empty">Jadwal round untuk divisi ini belum tersedia.</div> :
      !prepared.length ? <div className="s5-empty">Belum ada peserta terdaftar untuk divisi ini.</div> :
      <div className="s5-progression-scroll" ref={scrollRef}>
        <svg className="s5-progression-svg" width={width} height={height} viewBox={`0 0 ${width} ${height}`} role="img" aria-label={title + " dari Round 1 sampai Round " + rounds[rounds.length - 1].round_number}>
          <text x="4" y="17" className="s5-progression-axis-title">POS</text>
          {prepared.map((_, index) => <g key={"grid-" + index}>
            <line x1={LABEL_WIDTH} x2={legendX - 12} y1={yAt(index + 1)} y2={yAt(index + 1)} className="s5-progression-grid"/>
            <text x="4" y={yAt(index + 1) + 4} className="s5-progression-rank">P{index + 1}</text>
          </g>)}
          {rounds.map((round, index) => <g key={round.id}>
            <line x1={xAt(index)} x2={xAt(index)} y1={TOP - 10} y2={TOP + count * ROW_HEIGHT - 10} className="s5-progression-column"/>
            <text x={xAt(index)} y="17" textAnchor="middle" className="s5-progression-round">R{round.round_number}</text>
          </g>)}
          {prepared.map((item, index) => {
            let path = "";
            let previousIndex = -2;
            item.positions.forEach((position, roundIndex) => {
              if (position === null) { previousIndex = -2; return; }
              const command = previousIndex === roundIndex - 1 ? "L" : "M";
              path += `${command}${xAt(roundIndex)} ${yAt(position)} `;
              previousIndex = roundIndex;
            });
            const lastPosition = [...item.positions].reverse().find((position) => position !== null);
            const legendY = TOP + index * ROW_HEIGHT + 5;
            const identityImage = kind === "driver" ? driverAvatars[item.id] || null : item.imageUrl;
            return <g key={item.id}>
              {path && <path d={path} fill="none" stroke={item.color} strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round" opacity=".92"/>}
              {item.positions.map((position, roundIndex) => position === null ? null : <rect key={roundIndex} x={xAt(roundIndex) - 4.5} y={yAt(position) - 4.5} width="9" height="9" rx="1" fill={item.color} stroke="#f7f3e9" strokeWidth=".8"/>)}
              {validImage(identityImage) && <g>
                <defs><clipPath id={clipId + "-" + index}><circle cx={legendX + 12} cy={legendY + 7} r="11"/></clipPath></defs>
                <image href={identityImage!} x={legendX + 1} y={legendY - 4} width="22" height="22" preserveAspectRatio="xMidYMid slice" clipPath={kind === "driver" ? `url(#${clipId}-${index})` : undefined}/>
                <rect x={legendX + 1} y={legendY - 4} width="22" height="22" rx={kind === "driver" ? 11 : 4} fill="none" stroke={item.color} strokeWidth="1.2"/>
              </g>}
              {!validImage(identityImage) && <g>
                <rect x={legendX + 1} y={legendY - 4} width="22" height="22" rx={kind === "driver" ? 11 : 4} fill={kind === "driver" ? "#30343a" : item.color}/>
                {kind === "driver" && <g fill="#aeb4bd"><circle cx={legendX + 12} cy={legendY + 3} r="4.2"/><path d={`M${legendX + 4} ${legendY + 17}c.8-4.2 3.5-6.4 8-6.4s7.2 2.2 8 6.4z`}/></g>}
              </g>}
              <text x={legendX + 30} y={legendY + 5} className="s5-progression-name">{item.name.length > 19 ? item.name.slice(0, 18) + "…" : item.name}</text>
              <text x={legendX + LEGEND_WIDTH - 4} y={legendY + 5} textAnchor="end" className="s5-progression-last">{lastPosition ? "P" + lastPosition : "—"}</text>
            </g>;
          })}
        </svg>
        {!hasPositions && <div className="s5-progression-empty">Belum ada klasemen round yang dapat divisualisasikan.</div>}
      </div>}
    <p className="s5-progression-note">Posisi dihitung dari akumulasi poin resmi. {kind === "driver" ? (avatarFailed ? "Sebagian avatar karakter 3D tidak dapat dirender di perangkat ini." : "Avatar berasal dari karakter Driver 3D Caleris, bukan foto profil member.") : "Poin tim mengikuti tim yang tercatat pada hasil race tiap round."}</p>
  </section>;
}
