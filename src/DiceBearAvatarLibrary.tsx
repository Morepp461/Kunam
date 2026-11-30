import { useMemo, useState } from "react";
import { Avatar } from "@dicebear/core";
import blobs from "@dicebear/styles/blobs.json" with { type: "json" };
import cameo from "@dicebear/styles/cameo.json" with { type: "json" };
import shadows from "@dicebear/styles/shadows.json" with { type: "json" };
import clay from "@dicebear/styles/clay.json" with { type: "json" };
import constellation from "@dicebear/styles/constellation.json" with { type: "json" };
import critters from "@dicebear/styles/critters.json" with { type: "json" };
import cutouts from "@dicebear/styles/cutouts.json" with { type: "json" };
import disco from "@dicebear/styles/disco.json" with { type: "json" };
import slice from "@dicebear/styles/slice.json" with { type: "json" };
import gaze from "@dicebear/styles/gaze.json" with { type: "json" };
import glass from "@dicebear/styles/glass.json" with { type: "json" };
import initialFace from "@dicebear/styles/initial-face.json" with { type: "json" };
import initials from "@dicebear/styles/initials.json" with { type: "json" };
import lineFace from "@dicebear/styles/line-face.json" with { type: "json" };
import loops from "@dicebear/styles/loops.json" with { type: "json" };
import marbles from "@dicebear/styles/marbles.json" with { type: "json" };
import moods from "@dicebear/styles/moods.json" with { type: "json" };
import patchwork from "@dicebear/styles/patchwork.json" with { type: "json" };
import pixelArtNeutral from "@dicebear/styles/pixel-art-neutral.json" with { type: "json" };
import sprouts from "@dicebear/styles/sprouts.json" with { type: "json" };
import waves from "@dicebear/styles/waves.json" with { type: "json" };
import lorelei from "@dicebear/styles/lorelei.json" with { type: "json" };
import notionists from "@dicebear/styles/notionists.json" with { type: "json" };
import openPeeps from "@dicebear/styles/open-peeps.json" with { type: "json" };
import pixelArt from "@dicebear/styles/pixel-art.json" with { type: "json" };
import thumbs from "@dicebear/styles/thumbs.json" with { type: "json" };
import "./dicebear-avatar-library.css";

const AVATAR_STYLES = [
  { id: "lorelei", label: "Lorelei", category: "People", definition: lorelei },
  { id: "notionists", label: "Notionists", category: "People", definition: notionists },
  { id: "open-peeps", label: "Open Peeps", category: "People", definition: openPeeps },
  { id: "pixel-art", label: "Pixel Art", category: "Pixel", definition: pixelArt },
  { id: "thumbs", label: "Thumbs", category: "Characters", definition: thumbs },
  { id: "blobs", label: "Blobs", category: "Abstract", definition: blobs },
  { id: "cameo", label: "Cameo", category: "People", definition: cameo },
  { id: "shadows", label: "Shadows", category: "Abstract", definition: shadows },
  { id: "clay", label: "Clay", category: "Characters", definition: clay },
  { id: "constellation", label: "Constellation", category: "Abstract", definition: constellation },
  { id: "critters", label: "Critters", category: "Characters", definition: critters },
  { id: "cutouts", label: "Cutouts", category: "People", definition: cutouts },
  { id: "disco", label: "Disco", category: "Abstract", definition: disco },
  { id: "slice", label: "Slice", category: "Abstract", definition: slice },
  { id: "gaze", label: "Gaze", category: "Abstract", definition: gaze },
  { id: "glass", label: "Glass", category: "Abstract", definition: glass },
  { id: "initial-face", label: "Initial Face", category: "Minimal", definition: initialFace },
  { id: "initials", label: "Initials", category: "Minimal", definition: initials },
  { id: "line-face", label: "Line Face", category: "Minimal", definition: lineFace },
  { id: "loops", label: "Loops", category: "Abstract", definition: loops },
  { id: "marbles", label: "Marbles", category: "Abstract", definition: marbles },
  { id: "moods", label: "Moods", category: "Characters", definition: moods },
  { id: "patchwork", label: "Patchwork", category: "Abstract", definition: patchwork },
  { id: "pixel-art-neutral", label: "Pixel Art Neutral", category: "Pixel", definition: pixelArtNeutral },
  { id: "sprouts", label: "Sprouts", category: "Characters", definition: sprouts },
  { id: "waves", label: "Waves", category: "Abstract", definition: waves },
] as const;

type Props = { seed: string; onSeedChange: (value: string) => void; onApply: (dataUri: string, style: string) => Promise<void>; applying: boolean };

export default function DiceBearAvatarLibrary({ seed, onSeedChange, onApply, applying }: Props) {
  const [selectedStyle, setSelectedStyle] = useState<(typeof AVATAR_STYLES)[number]["id"]>("lorelei");
  const [category, setCategory] = useState("All");
  const [search, setSearch] = useState("");
  const categories = ["All", "People", "Characters", "Pixel", "Abstract", "Minimal"];
  const avatars = useMemo(() => AVATAR_STYLES.map((style) => ({
    ...style,
    dataUri: new Avatar(style.definition as any, { seed: seed.trim() || "CALERIS", size: 128 } as any).toDataUri(),
  })), [seed]);
  const selected = avatars.find((avatar) => avatar.id === selectedStyle);
  const visibleAvatars = avatars.filter((avatar) =>
    (category === "All" || avatar.category === category) &&
    avatar.label.toLowerCase().includes(search.trim().toLowerCase())
  );
  return (
    <section className="dicebear-library" aria-label="Library avatar DiceBear">
      <div className="dicebear-library-heading"><div><strong>Avatar Library · DiceBear</strong><p>26 gaya avatar CC0. Pilih kategori, cari gaya, lalu ubah seed untuk membuat variasi langsung di browser.</p></div><span className="dicebear-library-count">26 STYLES</span></div>
      <label className="dicebear-seed-field">Nama atau seed avatar
        <input value={seed} onChange={(event) => onSeedChange(event.target.value)} maxLength={64} placeholder="Masukkan nama atau seed"/>
      </label>
      <div className="dicebear-library-tools">
        <div className="dicebear-category-tabs" role="group" aria-label="Kategori avatar">
          {categories.map((item) => <button type="button" key={item} className={category===item?"is-active":""} onClick={()=>setCategory(item)}>{item}</button>)}
        </div>
        <input className="dicebear-style-search" value={search} onChange={event=>setSearch(event.target.value)} placeholder="Cari gaya avatar..." aria-label="Cari gaya avatar"/>
      </div>
      <div className="dicebear-avatar-grid">
        {visibleAvatars.map((avatar) => <button key={avatar.id} type="button" className="dicebear-avatar-option" aria-pressed={selectedStyle===avatar.id} onClick={()=>setSelectedStyle(avatar.id)} disabled={applying}>
          <img src={avatar.dataUri} alt={avatar.label+" avatar preview"} loading="lazy"/><span>{avatar.label}</span>
        </button>)}
      </div>
      {visibleAvatars.length===0&&<p className="dicebear-empty">Tidak ada gaya yang cocok dengan pencarian.</p>}\n      {visibleAvatars.length===0&&<p className="dicebear-empty">Tidak ada gaya yang cocok dengan pencarian.</p>}
      <div className="dicebear-apply-row"><small>26 gaya avatar berlisensi CC0 1.0. File disimpan sebagai WebP di penyimpanan profil privat.</small>
        <button type="button" className="action primary" onClick={()=>selected&&void onApply(selected.dataUri,selected.id)} disabled={applying||!selected}>{applying?"Menyimpan avatar...":"Gunakan avatar"}</button>
      </div>
    </section>
  );
}
