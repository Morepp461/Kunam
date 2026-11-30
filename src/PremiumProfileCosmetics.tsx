import type { ReactNode } from "react";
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
    <div className="premium-avatar-frame-shell profile-avatar-large" style={{ width: size, height: size }}>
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
    <div className={`profile-hero-card premium-profile-visual ${className}`} style={{ background: preset.base }}>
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

export function PremiumProfileCard({ frameKey, backgroundKey, avatarUrl, alt = "Foto profil", fallback, children }: {
  frameKey: string | null | undefined;
  backgroundKey: string | null | undefined;
  avatarUrl?: string | null;
  alt?: string;
  fallback?: ReactNode;
  children: ReactNode;
}) {
  return (
    <PremiumProfileBackdrop backgroundKey={backgroundKey}>
      <PremiumAvatarFrame frameKey={frameKey} avatarUrl={avatarUrl} alt={alt} fallback={fallback} size={82} />
      {children}
    </PremiumProfileBackdrop>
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
