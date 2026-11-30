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
  frame_obsidian_apex: { color: "#b7c1cc", glowColor: "#434b56", thickness: 1.18 },
  frame_titanium_halo: { color: "#d5d9df", glowColor: "#747d88", thickness: 1.12 },
  frame_monaco_crest: { color: "#d7b56d", glowColor: "#76532d", thickness: 1.22 },
  frame_pitlane_heritage: { color: "#e3e0d4", glowColor: "#817a6b", thickness: 1.12 },
  frame_carbon_vector: { color: "#a9b3bd", glowColor: "#3e454e", thickness: 1.18 },
  frame_scarlet_velocity: { color: "#ee646b", glowColor: "#76232b", thickness: 1.2 },
  frame_glacier_crown: { color: "#a7e0f1", glowColor: "#47798d", thickness: 1.15 },
  frame_aurora_circuit: { color: "#8ed9c4", glowColor: "#346f66", thickness: 1.15 },
  frame_emerald_sovereign: { color: "#9acb9d", glowColor: "#3b6849", thickness: 1.16 },
  frame_amethyst_crown: { color: "#c6a5ec", glowColor: "#654b83", thickness: 1.15 },
  frame_copper_heritage: { color: "#d49a70", glowColor: "#75442f", thickness: 1.15 },
  frame_platinum_laureate: { color: "#d9dce1", glowColor: "#69717b", thickness: 1.12 },
  frame_midnight_chronograph: { color: "#8ca3bb", glowColor: "#35475e", thickness: 1.18 },
  frame_racing_stripes: { color: "#f2f2ec", glowColor: "#777d83", thickness: 1.2 },
  frame_royal_laurel: { color: "#cdb77d", glowColor: "#75602e", thickness: 1.15 },
  frame_celestial_grid: { color: "#b7a8e8", glowColor: "#554b7d", thickness: 1.15 },
  frame_desert_endurance: { color: "#d7bd91", glowColor: "#816346", thickness: 1.12 },
  frame_oceanic_motorsport: { color: "#80c5d9", glowColor: "#315d78", thickness: 1.16 },
};

const BACKGROUND_PRESETS: Record<string, BackgroundPreset> = {
  background_midnight_garage: { color1: "#53606e", color2: "#a2a9ad", base: "linear-gradient(125deg,#10151c,#28313b 52%,#11161c)" },
  background_golden_hour: { color1: "#9b7440", color2: "#d7bb7b", base: "linear-gradient(125deg,#241b12,#604622 54%,#17140f)" },
  background_crimson_grid: { color1: "#7f303a", color2: "#bd6a66", base: "linear-gradient(125deg,#1b1014,#421c24 55%,#140f13)" },
  background_ice_storm: { color1: "#527c91", color2: "#a6c6d1", base: "linear-gradient(125deg,#101923,#263f4b 55%,#10161d)" },
  background_emerald_track: { color1: "#386c52", color2: "#91b99c", base: "linear-gradient(125deg,#101b16,#234332 55%,#111914)" },
  background_violet_nebula: { color1: "#655078", color2: "#b39ac4", base: "linear-gradient(125deg,#17121d,#392b48 55%,#15111b)" },
  background_paddock_noir: { color1: "#788797", color2: "#c2c8d0", base: "linear-gradient(125deg,#0d1117,#1d2732 54%,#090d12)" },
  background_monaco_riviera: { color1: "#5b9bb3", color2: "#a9d4d8", base: "linear-gradient(125deg,#10232c,#285363 54%,#101820)" },
  background_desert_dusk: { color1: "#a47b50", color2: "#e0bd86", base: "linear-gradient(125deg,#251b14,#68482b 54%,#17120e)" },
  background_alpine_frost: { color1: "#6b9eb4", color2: "#c5e4ef", base: "linear-gradient(125deg,#111d28,#315064 54%,#10161f)" },
  background_forest_runoff: { color1: "#4c9874", color2: "#a2d0a8", base: "linear-gradient(125deg,#101e18,#2c503b 54%,#0e1712)" },
  background_purple_sector: { color1: "#8064a6", color2: "#c2a5dc", base: "linear-gradient(125deg,#1b1424,#443057 54%,#120f19)" },
  background_copper_sunset: { color1: "#a96c4c", color2: "#e3a77a", base: "linear-gradient(125deg,#211511,#623923 54%,#150f0c)" },
  background_silverstone_rain: { color1: "#657b91", color2: "#b4c6d6", base: "linear-gradient(125deg,#111820,#344555 54%,#0d1218)" },
  background_suzuka_night: { color1: "#4b8e87", color2: "#9ac9bd", base: "linear-gradient(125deg,#0d1b1a,#244643 54%,#0c1415)" },
  background_spa_mist: { color1: "#789a9b", color2: "#c3d2c8", base: "linear-gradient(125deg,#14201e,#344c48 54%,#101715)" },
  background_marina_lights: { color1: "#547cae", color2: "#c1a5ca", base: "linear-gradient(125deg,#111827,#343b62 54%,#0d111c)" },
  background_carbon_workshop: { color1: "#6c737b", color2: "#b6bdc4", base: "linear-gradient(125deg,#101316,#30373d 54%,#0b0d10)" },
  background_champagne_podium: { color1: "#9c8150", color2: "#e2d2a0", base: "linear-gradient(125deg,#211b10,#554528 54%,#15120c)" },
  background_redline_tunnel: { color1: "#a74650", color2: "#e18b83", base: "linear-gradient(125deg,#210e13,#541d28 54%,#160c11)" },
  background_coastal_blue: { color1: "#4e8ba7", color2: "#b2d8e3", base: "linear-gradient(125deg,#0e1b25,#27485a 54%,#0c131b)" },
  background_emerald_nightfall: { color1: "#3e8968", color2: "#8fc9a3", base: "linear-gradient(125deg,#0b1b14,#1f4934 54%,#0b130f)" },
  background_aurora_borealis: { color1: "#648d9a", color2: "#b2a4d7", base: "linear-gradient(125deg,#101820,#2a3e4b 54%,#10121c)" },
  background_sandstone_circuit: { color1: "#a28b68", color2: "#d8c4a0", base: "linear-gradient(125deg,#211d17,#51432f 54%,#15120e)" },
};

const FRAME_ORNAMENTS: Record<string, string[]> = {
  frame_obsidian_apex: ["M50 1 56 13 50 25 44 13Z M50 75 56 87 50 99 44 87Z M1 50 13 44 25 50 13 56Z M75 50 87 44 99 50 87 56Z"],
  frame_titanium_halo: ["M12 26 Q50 -2 88 26 M12 74 Q50 102 88 74 M26 12 Q-2 50 26 88 M74 12 Q102 50 74 88"],
  frame_monaco_crest: ["M8 18H28V8 M72 8V28H92 M8 82H28V92 M72 92V72H92"],
  frame_pitlane_heritage: ["M50 3L60 18 50 33 40 18Z M50 67L60 82 50 97 40 82Z M3 50L18 40 33 50 18 60Z M67 50L82 40 97 50 82 60Z"],
  frame_carbon_vector: ["M16 16L30 30 M70 70L84 84 M84 16L70 30 M30 70L16 84 M50 2V18 M50 82V98"],
  frame_scarlet_velocity: ["M20 8L25 22 40 27 25 32 20 46 15 32 0 27 15 22Z M80 54L85 68 100 73 85 78 80 92 75 78 60 73 75 68Z"],
  frame_glacier_crown: ["M50 2L57 8 57 20 50 26 43 20 43 8Z M50 74L57 80 57 92 50 98 43 92 43 80Z"],
  frame_aurora_circuit: ["M12 50C20 25 35 12 50 12S80 25 88 50 M12 50C20 75 35 88 50 88S80 75 88 50"],
  frame_emerald_sovereign: ["M18 30Q30 8 50 18Q70 8 82 30 M18 70Q30 92 50 82Q70 92 82 70"],
  frame_amethyst_crown: ["M50 2L54 13 66 16 54 19 50 30 46 19 34 16 46 13Z M50 70L54 81 66 84 54 87 50 98 46 87 34 84 46 81Z"],
  frame_copper_heritage: ["M10 35L25 20 40 35 M60 65L75 80 90 65 M10 65L25 80 40 65 M60 35L75 20 90 35"],
  frame_platinum_laureate: ["M50 4V18 M50 82V96 M4 50H18 M82 50H96 M17 17L27 27 M73 73L83 83 M17 83L27 73 M73 27L83 17"],
  frame_midnight_chronograph: ["M22 10Q50 25 78 10 M22 90Q50 75 78 90 M10 22Q25 50 10 78 M90 22Q75 50 90 78"],
  frame_racing_stripes: ["M10 28H35L28 10 M90 72H65L72 90 M28 90L35 72H10 M72 10L65 28H90"],
  frame_royal_laurel: ["M50 4C32 18 22 30 18 50C22 70 32 82 50 96 M50 4C68 18 78 30 82 50C78 70 68 82 50 96"],
  frame_celestial_grid: ["M15 15H35V35H15Z M65 65H85V85H65Z M65 15H85V35H65Z M15 65H35V85H15Z"],
  frame_desert_endurance: ["M50 3L62 20 50 37 38 20Z M50 63L62 80 50 97 38 80Z M3 50L20 38 37 50 20 62Z M63 50L80 38 97 50 80 62Z"],
  frame_oceanic_motorsport: ["M10 50Q25 25 50 10Q75 25 90 50Q75 75 50 90Q25 75 10 50Z"],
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
    {FRAME_ORNAMENTS[key]?.map((path, index) => <path key={index} className="ornament-detail" d={path} />)}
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

export function PremiumFrameSwatch({ frameKey, avatarUrl }: { frameKey: string; avatarUrl?: string | null }) { return <span className={"premium-frame-swatch-render premium-avatar-frame-shell--" + frameKey}><span className="premium-frame-swatch-core">{avatarUrl ? <img src={avatarUrl} alt="" loading="lazy"/> : "CM"}</span><FrameOrnament frameKey={frameKey}/></span>; }

export function PremiumBackgroundSwatch({ backgroundKey }: { backgroundKey: string }) { const preset = backgroundPreset(backgroundKey); return <span className={"premium-cosmetic-background-swatch premium-profile-background--" + backgroundKey} style={{ background: preset.base, "--background-accent": preset.color1 } as CSSProperties} />; }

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
