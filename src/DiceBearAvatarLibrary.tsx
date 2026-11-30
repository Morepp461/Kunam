import { useEffect, useState } from "react";
import { Avatar } from "@dicebear/core";
import "./dicebear-avatar-library.css";

type StyleLoader = () => Promise<any>;
const AVATAR_STYLES = [
  { id: "lorelei", label: "Lorelei", category: "People", load: () => import("@dicebear/styles/lorelei.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "notionists", label: "Notionists", category: "People", load: () => import("@dicebear/styles/notionists.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "open-peeps", label: "Open Peeps", category: "People", load: () => import("@dicebear/styles/open-peeps.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "pixel-art", label: "Pixel Art", category: "Pixel", load: () => import("@dicebear/styles/pixel-art.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "thumbs", label: "Thumbs", category: "Characters", load: () => import("@dicebear/styles/thumbs.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "blobs", label: "Blobs", category: "Abstract", load: () => import("@dicebear/styles/blobs.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "cameo", label: "Cameo", category: "People", load: () => import("@dicebear/styles/cameo.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "shadows", label: "Shadows", category: "Abstract", load: () => import("@dicebear/styles/shadows.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "clay", label: "Clay", category: "Characters", load: () => import("@dicebear/styles/clay.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "constellation", label: "Constellation", category: "Abstract", load: () => import("@dicebear/styles/constellation.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "critters", label: "Critters", category: "Characters", load: () => import("@dicebear/styles/critters.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "cutouts", label: "Cutouts", category: "People", load: () => import("@dicebear/styles/cutouts.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "disco", label: "Disco", category: "Abstract", load: () => import("@dicebear/styles/disco.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "slice", label: "Slice", category: "Abstract", load: () => import("@dicebear/styles/slice.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "gaze", label: "Gaze", category: "Abstract", load: () => import("@dicebear/styles/gaze.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "glass", label: "Glass", category: "Abstract", load: () => import("@dicebear/styles/glass.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "initial-face", label: "Initial Face", category: "Minimal", load: () => import("@dicebear/styles/initial-face.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "initials", label: "Initials", category: "Minimal", load: () => import("@dicebear/styles/initials.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "line-face", label: "Line Face", category: "Minimal", load: () => import("@dicebear/styles/line-face.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "loops", label: "Loops", category: "Abstract", load: () => import("@dicebear/styles/loops.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "marbles", label: "Marbles", category: "Abstract", load: () => import("@dicebear/styles/marbles.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "moods", label: "Moods", category: "Characters", load: () => import("@dicebear/styles/moods.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "patchwork", label: "Patchwork", category: "Abstract", load: () => import("@dicebear/styles/patchwork.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "pixel-art-neutral", label: "Pixel Art Neutral", category: "Pixel", load: () => import("@dicebear/styles/pixel-art-neutral.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "sprouts", label: "Sprouts", category: "Characters", load: () => import("@dicebear/styles/sprouts.json", { with: { type: "json" } }).then((module) => module.default) },
  { id: "waves", label: "Waves", category: "Abstract", load: () => import("@dicebear/styles/waves.json", { with: { type: "json" } }).then((module) => module.default) },
] as const;

type AvatarStyle = (typeof AVATAR_STYLES)[number];
type Props = { seed: string; onSeedChange: (value: string) => void; onApply: (dataUri: string, style: string) => Promise<void>; applying: boolean };

function DiceBearStylePreview({ style, seed, selected, disabled, onSelect }: {
  style: AvatarStyle; seed: string; selected: boolean; disabled: boolean; onSelect: (id: AvatarStyle["id"]) => void;
}) {
  const [dataUri, setDataUri] = useState("");
  useEffect(() => {
    let active = true;
    setDataUri("");
    style.load().then((definition) => {
      const next = new Avatar(definition as any, { seed: seed.trim() || "CALERIS", size: 128 } as any).toDataUri();
      if (active) setDataUri(next);
    }).catch(() => { if (active) setDataUri(""); });
    return () => { active = false; };
  }, [style, seed]);
  return (
    <button type="button" className="dicebear-avatar-option" aria-pressed={selected} onClick={() => onSelect(style.id)} disabled={disabled}>
      <span className="dicebear-avatar-preview">{dataUri ? <img src={dataUri} alt={style.label + " avatar preview"} loading="lazy"/> : <span className="dicebear-avatar-loading">...</span>}</span>
      <span>{style.label}</span>
    </button>
  );
}

export default function DiceBearAvatarLibrary({ seed, onSeedChange, onApply, applying }: Props) {
  const [selectedStyle, setSelectedStyle] = useState<AvatarStyle["id"]>("lorelei");
  const [category, setCategory] = useState("All");
  const [search, setSearch] = useState("");
  const [showCount, setShowCount] = useState(6);
  const [selectedDataUri, setSelectedDataUri] = useState("");
  const categories = ["All", "People", "Characters", "Pixel", "Abstract", "Minimal"];
  const selected = AVATAR_STYLES.find((style) => style.id === selectedStyle);
  const visibleAvatars = AVATAR_STYLES.filter((style) =>
    (category === "All" || style.category === category) &&
    style.label.toLowerCase().includes(search.trim().toLowerCase())
  );
  const displayedAvatars = visibleAvatars.slice(0, showCount);

  useEffect(() => {
    let active = true;
    setSelectedDataUri("");
    if (!selected) return () => { active = false; };
    selected.load().then((definition) => {
      const next = new Avatar(definition as any, { seed: seed.trim() || "CALERIS", size: 128 } as any).toDataUri();
      if (active) setSelectedDataUri(next);
    }).catch(() => { if (active) setSelectedDataUri(""); });
    return () => { active = false; };
  }, [selectedStyle, seed]);

  return (
    <section className="dicebear-library" aria-label="Library avatar DiceBear">
      <div className="dicebear-library-heading"><div><strong>Avatar Library · DiceBear</strong><p>26 gaya avatar CC0. Pilih kategori, cari gaya, lalu ubah seed untuk membuat variasi langsung di browser.</p></div><span className="dicebear-library-count">26 STYLES</span></div>
      <label className="dicebear-seed-field">Nama atau seed avatar
        <input value={seed} onChange={(event) => onSeedChange(event.target.value)} maxLength={64} placeholder="Masukkan nama atau seed"/>
      </label>
      <div className="dicebear-library-tools">
        <div className="dicebear-category-tabs" role="group" aria-label="Kategori avatar">
          {categories.map((item) => <button type="button" key={item} className={category===item?"is-active":""} onClick={()=>{setCategory(item);setShowCount(6);}}>{item}</button>)}
        </div>
        <input className="dicebear-style-search" value={search} onChange={event=>{setSearch(event.target.value);setShowCount(6);}} placeholder="Cari gaya avatar..." aria-label="Cari gaya avatar"/>
      </div>
      <div className="dicebear-avatar-grid">
        {displayedAvatars.map((avatar) => <DiceBearStylePreview key={avatar.id} style={avatar} seed={seed} selected={selectedStyle===avatar.id} disabled={applying} onSelect={setSelectedStyle}/>)}
      </div>
      {visibleAvatars.length===0&&<p className="dicebear-empty">Tidak ada gaya yang cocok dengan pencarian.</p>}
      {visibleAvatars.length>showCount&&<button type="button" className="dicebear-show-more" onClick={()=>setShowCount((count)=>Math.min(count+6,visibleAvatars.length))}>Tampilkan {Math.min(6,visibleAvatars.length-showCount)} gaya lainnya</button>}
      <div className="dicebear-apply-row"><small>26 gaya avatar berlisensi CC0 1.0. File disimpan sebagai WebP di penyimpanan profil privat.</small>
        <button type="button" className="action primary" onClick={()=>selectedDataUri&&void onApply(selectedDataUri,selectedStyle)} disabled={applying||!selectedDataUri}>{applying?"Menyimpan avatar...":!selectedDataUri?"Menyiapkan avatar...":"Gunakan avatar"}</button>
      </div>
    </section>
  );
}
