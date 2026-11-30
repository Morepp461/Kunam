import type { CSSProperties, ReactNode } from "react";
import ElectricBorder from "./ReactBitsElectricBorder";
import SoftAurora from "./ReactBitsSoftAurora";
import "./premium-profile-cosmetics.css";

type FramePreset = { color: string; glowColor: string; thickness: number };
type BackgroundPreset = { color1: string; color2: string; base: string };

const FRAME_PRESETS: Record<string, FramePreset> = {
  frame_royal_gold: { color: "#c9a45e", glowColor: "#80602e", thickness: 1.25 },
  frame_crimson_race: { color: "#b84750", glowColor: "#67232c", thickness: 1.2 },
  frame_ice_circuit: { color: "#8bb9ca", glowColor: "#486d82", thickness: 1.15 },
  frame_carbon_fiber: { color: "#aeb3b8", glowColor: "#555b62", thickness: 1.15 },
  frame_emerald_paddock: { color: "#72a88b", glowColor: "#315f49", thickness: 1.15 },
  frame_violet_pulse: { color: "#9d86b7", glowColor: "#57436f", thickness: 1.15 },
};

const BACKGROUND_PRESETS: Record<string, BackgroundPreset> = {
  background_midnight_garage: { color1: "#53606e", color2: "#a2a9ad", base: "linear-gradient(125deg,#10151c,#28313b 52%,#11161c)" },
  background_golden_hour: { color1: "#9b7440", color2: "#d7bb7b", base: "linear-gradient(125deg,#241b12,#604622 54%,#17140f)" },
  background_crimson_grid: { color1: "#7f303a", color2: "#bd6a66", base: "linear-gradient(125deg,#1b1014,#421c24 55%,#140f13)" },
  background_ice_storm: { color1: "#527c91", color2: "#a6c6d1", base: "linear-gradient(125deg,#101923,#263f4b 55%,#10161d)" },
  background_emerald_track: { color1: "#386c52", color2: "#91b99c", base: "linear-gradient(125deg,#101b16,#234332 55%,#111914)" },
  background_violet_nebula: { color1: "#655078", color2: "#b39ac4", base: "linear-gradient(125deg,#17121d,#392b48 55%,#15111b)" },
};

function FrameOrnament({ frameKey }: { frameKey: string | null | undefined }) {
  const key = frameKey || "frame_royal_gold";
  return <svg className={"premium-frame-ornament premium-frame-ornament--" + key} viewBox="0 0 100 100" aria-hidden="true">
    <circle className="ornament-orbit" cx="50" cy="50" r="46" />
    <circle className="ornament-inner" cx="50" cy="50" r="41" />
    {key === "frame_royal_gold" && <g className="ornament-detail"><path d="M50 1 54 8 50 15 46 8Z M50 85 54 92 50 99 46 92Z M1 50 8 46 15 50 8 54Z M85 50 92 46 99 50 92 54Z"/><circle cx="50" cy="8" r="2"/><circle cx="92" cy="50" r="2"/><circle cx="50" cy="92" r="2"/><circle cx="8" cy="50" r="2"/></g>}
    {key === "frame_crimson_race" && <g className="ornament-detail"><path d="M15 30 23 20 31 30 M69 30 77 20 85 30 M15 70 23 80 31 70 M69 70 77 80 85 70"/><path d="M50 2 55 10 50 18 45 10Z M50 82 55 90 50 98 45 90Z"/></g>}
    {key === "frame_ice_circuit" && <g className="ornament-detail"><path d="M50 2 61 8 61 20 50 26 39 20 39 8Z M50 74 61 80 61 92 50 98 39 92 39 80Z M2 50 8 39 20 39 26 50 20 61 8 61Z M74 50 80 39 92 39 98 50 92 61 80 61Z"/><path d="M26 13 33 20 M67 80 74 87 M13 74 20 67 M80 33 87 26"/></g>}
    {key === "frame_carbon_fiber" && <g className="ornament-detail"><path d="M50 2V10 M50 90V98 M2 50H10 M90 50H98 M16 16 22 22 M78 78 84 84 M16 84 22 78 M78 22 84 16"/><circle cx="50" cy="5" r="2"/><circle cx="95" cy="50" r="2"/><circle cx="50" cy="95" r="2"/><circle cx="5" cy="50" r="2"/></g>}
    {key === "frame_emerald_paddock" && <g className="ornament-detail"><path d="M18 68C8 54 12 35 27 25 M82 68C92 54 88 35 73 25 M19 66l9-1-2-9 M81 66l-9-1 2-9 M50 3v10 M50 87v10"/><circle cx="50" cy="8" r="3"/><circle cx="50" cy="92" r="3"/></g>}
    {key === "frame_violet_pulse" && <g className="ornament-detail"><path d="m50 1 3 8 8 3-8 3-3 8-3-8-8-3 8-3Z M50 77l3 8 8 3-8 3-3 8-3-8-8-3 8-3Z M1 50l8-3 3-8 3 8 8 3-8 3-3 8-3-8Z M77 50l8-3 3-8 3 8 8 3-8 3-3 8-3-8Z"/></g>}
  </svg>;
}

function framePreset(key: string | null | undefined) {
  return FRAME_PRESETS[key || ""] || FRAME_PRESETS.frame_royal_gold;
}
function backgroundPreset(key: string | null | undefined) {
  return BACKGROUND_PRESETS[key || ""] || BACKGROUND_PRESETS.background_midnight_garage;
}

export function PremiumAvatarFrame({ frameKey, avatarUrl, alt = "Foto profil", fallback, size = 82 }: {
  frameKey: string | null | undefined;
  avatarUrl?: string | null;
  alt?: string;
  fallback?: ReactNode;
  size?: number;
}) {
  const preset = framePreset(frameKey);
  return (
    <div className={"premium-avatar-frame-shell profile-avatar-large premium-avatar-frame-shell--" + (frameKey || "frame_royal_gold")} style={{ width: size, height: size, "--premium-frame-color": preset.color } as CSSProperties}>
      <ElectricBorder
        color={preset.color}
        glowColor={preset.glowColor}
        speed={0.48}
        chaos={0.12}
        spread={0.18}
        thickness={preset.thickness}
        strands={3}
        glow={0.16}
        intensity={0.58}
        arcs={1}
        flicker={0.12}
        borderRadius={size / 2}
        offset={0}
        active
        intro={false}
        interactive={false}
        className="premium-avatar-electric"
        style={{ width: "100%", height: "100%", borderRadius: "50%", overflow: "visible" }}
      >
        <div className="premium-avatar-electric-content">
          {avatarUrl ? <img src={avatarUrl} alt={alt} loading="lazy" /> : fallback}
        </div>
      </ElectricBorder>
      <FrameOrnament frameKey={frameKey} />
    </div>
  );
}

export function PremiumProfileBackdrop({ backgroundKey, children, className = "" }: {
  backgroundKey: string | null | undefined;
  children: ReactNode;
  className?: string;
}) {
  const preset = backgroundPreset(backgroundKey);
  return (
    <div className={`profile-hero-card premium-profile-visual premium-profile-visual--${backgroundKey || "background_midnight_garage"} ${className}`} style={{ background: preset.base }}>
      <SoftAurora
        color1={preset.color1}
        color2={preset.color2}
        speed={0.2}
        scale={0.72}
        brightness={0.62}
        noiseFrequency={1.05}
        noiseAmplitude={0.42}
        bandHeight={0.32}
        bandSpread={0.48}
        octaveDecay={0.58}
        layerOffset={0.16}
        colorSpeed={0.14}
        spectrum={0.24}
        tilt={-0.08}
        enableMouseInteraction={false}
        mouseInfluence={0}
        clickPulse={false}
        intro={false}
        opacity={0.5}
        className="premium-profile-soft-aurora"
        style={{ position: "absolute", inset: 0, zIndex: 0, pointerEvents: "none" }}
      />
      <div className="premium-profile-visual-content">{children}</div>
    </div>
  );
}

export function PremiumCosmeticsPreview({ frameKey, backgroundKey, avatarUrl, displayName = "CALERIS MEMBER" }: {
  frameKey: string | null | undefined;
  backgroundKey: string | null | undefined;
  avatarUrl?: string | null;
  displayName?: string;
}) {
  return (
    <div className="premium-cosmetics-live-preview">
      <span className="section-eyebrow">LIVE PROFILE PREVIEW</span>
      <PremiumProfileBackdrop backgroundKey={backgroundKey} className="premium-cosmetics-preview-card">
        <PremiumAvatarFrame frameKey={frameKey} avatarUrl={avatarUrl} alt={displayName} size={72} />
        <div className="profile-hero-copy">
          <span className="section-eyebrow">CALERIS PREMIUM</span>
          <h2>{displayName || "CALERIS MEMBER"}</h2>
          <p>Profile cosmetics preview</p>
        </div>
      </PremiumProfileBackdrop>
    </div>
  );
}

export function PremiumProfileCard({ frameKey, backgroundKey, avatarUrl, alt, fallback, children }: {
  frameKey: string | null | undefined;
  backgroundKey: string | null | undefined;
  avatarUrl?: string | null;
  alt?: string;
  fallback?: ReactNode;
  children: ReactNode;
}) {
  return (
    <PremiumProfileBackdrop backgroundKey={backgroundKey}>
      <PremiumAvatarFrame frameKey={frameKey} avatarUrl={avatarUrl} alt={alt} fallback={fallback} />
      {children}
    </PremiumProfileBackdrop>
  );
}
