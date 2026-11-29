import type * as Three from "three";

export const DRIVER_CHARACTER_MODEL_VERSION = "race-suit-v4";
const CHARACTER_CACHE_DB = "caleris-driver-model-cache";
const CHARACTER_CACHE_STORE = "models";
type CachedCharacter = { key: string; driverId: string; fingerprint: string; glb?: ArrayBuffer; glbGzip?: ArrayBuffer; originalByteLength?: number; savedAt: number };
type DriverIdentity = { id?: string; name?: string; character_name?: string; gender?: number | string | null; character_gender?: number | string | null; avatar_url?: string | null; avatar_path?: string | null };
const thumbnailCache = new Map<string, string>();
let renderQueue: Promise<void> = Promise.resolve();

export function buildDriverCharacterInput(driver: DriverIdentity, index = 0) {
  const genderLabel = String(driver.gender ?? driver.character_gender ?? "").toLowerCase();
  const isFemale = driver.gender === 0 || /female|woman|perempuan/.test(genderLabel);
  const stableDriverId = String(driver.id || driver.character_name || index);
  const seed = [...stableDriverId].reduce((hash, char) => (hash * 31 + char.charCodeAt(0)) >>> 0, 7919) % 1000000000;
  const stableVariant = [...stableDriverId].reduce((hash, char) => (hash * 31 + char.charCodeAt(0)) >>> 0, 7);
  const ethnicity = stableVariant % 3;
  const hairStyles = ["short02", "short04", "buzz", "cornrows", "box_braids"];
  return {
    kind: "ara-character",
    version: 1,
    preset: isFemale ? "Athletic woman" : "Athletic man",
    params: {
      name: driver.character_name || driver.name || `Caleris Driver ${index + 1}`,
      seed,
      age: 0.48 + (stableVariant % 9) * 0.012,
      gender: isFemale ? 0 : 1,
      muscle: 0.58 + (stableVariant % 4) * 0.09,
      weight: 0.38 + (stableVariant % 5) * 0.055,
      height: 0.42 + (stableVariant % 4) * 0.045,
      african: ethnicity === 0 ? 0.85 : ethnicity === 1 ? 0.12 : 0.08,
      asian: ethnicity === 1 ? 0.78 : ethnicity === 2 ? 0.72 : 0.08,
      caucasian: ethnicity === 2 ? 0.2 : ethnicity === 0 ? 0.07 : 0.1,
      skin: "auto",
      hair: hairStyles[stableVariant % hairStyles.length],
      hairColor: ["#211812", "#34251d", "#171717", "#3b2922"][stableVariant % 4],
      facialHair: isFemale ? "none" : (stableVariant % 3 === 0 ? "stubble" : "none"),
      outfit: "none",
      top: "techwear_jacket",
      jacket: "none",
      bottom: "techwear_pants",
      underwear: true,
      garmentStyles: {
        techwear_jacket: { pattern: "solid", color: "#8b202b", color2: "#17191d" },
        techwear_pants: { pattern: "solid", color: "#24272c", color2: "#8b202b" },
      },
      outfitTint: "#8b202b",
      shoes: "combat_boots",
      rig: "game",
      faceBones: true,
      faceShapes: true,
      speechShapes: true,
      restPose: "A",
      expression: "neutral",
    },
  };
}

const toArrayBuffer = async (value: unknown): Promise<ArrayBuffer | null> => {
  if (value instanceof Blob) return value.arrayBuffer();
  if (value instanceof ArrayBuffer) return value.slice(0);
  if (ArrayBuffer.isView(value)) return value.buffer.slice(value.byteOffset, value.byteOffset + value.byteLength) as ArrayBuffer;
  return null;
};
const hashFingerprint = async (value: string): Promise<string> => {
  if (!globalThis.crypto?.subtle) return value;
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value));
  return Array.from(new Uint8Array(digest), (byte) => byte.toString(16).padStart(2, "0")).join("");
};
const transformModelBytes = async (bytes: ArrayBuffer, format: "gzip" | "gunzip"): Promise<ArrayBuffer> => {
  const Constructor = format === "gzip" ? globalThis.CompressionStream : globalThis.DecompressionStream;
  if (!Constructor) throw new Error("Browser compression API unavailable");
  const stream = new Blob([bytes]).stream().pipeThrough(new Constructor("gzip"));
  return new Response(stream).arrayBuffer();
};
const openCharacterCache = (): Promise<IDBDatabase> => new Promise((resolve, reject) => {
  if (!("indexedDB" in window)) { reject(new Error("IndexedDB unavailable")); return; }
  const request = indexedDB.open(CHARACTER_CACHE_DB, 2);
  request.onupgradeneeded = () => {
    if (!request.result.objectStoreNames.contains(CHARACTER_CACHE_STORE)) request.result.createObjectStore(CHARACTER_CACHE_STORE, { keyPath: "key" });
  };
  request.onsuccess = () => resolve(request.result);
  request.onerror = () => reject(request.error || new Error("Could not open driver character cache"));
});
const readCharacterCache = async (key: string): Promise<CachedCharacter | null> => {
  const db = await openCharacterCache();
  try {
    return await new Promise((resolve, reject) => {
      const request = db.transaction(CHARACTER_CACHE_STORE, "readonly").objectStore(CHARACTER_CACHE_STORE).get(key);
      request.onsuccess = () => resolve((request.result as CachedCharacter | undefined) || null);
      request.onerror = () => reject(request.error);
    });
  } finally { db.close(); }
};
const writeCharacterCache = async (record: CachedCharacter) => {
  const db = await openCharacterCache();
  try {
    await new Promise<void>((resolve, reject) => {
      const tx = db.transaction(CHARACTER_CACHE_STORE, "readwrite");
      tx.objectStore(CHARACTER_CACHE_STORE).put(record);
      tx.oncomplete = () => resolve();
      tx.onerror = () => reject(tx.error);
      tx.onabort = () => reject(tx.error || new Error("Driver character cache write aborted"));
    });
  } finally { db.close(); }
};

async function getDriverCharacterGlb(driver: DriverIdentity, index: number): Promise<ArrayBuffer> {
  const stableDriverId = String(driver.id || driver.character_name || driver.name || index);
  const characterInput = buildDriverCharacterInput(driver, index);
  const detail = "low";
  const cacheKey = stableDriverId + ":" + detail + ":" + DRIVER_CHARACTER_MODEL_VERSION;
  const fingerprintSource = JSON.stringify({ generator: "ara3d@0.7.4", pipeline: DRIVER_CHARACTER_MODEL_VERSION, detail, characterInput });
  const fingerprint = await hashFingerprint(fingerprintSource);
  const saved = await readCharacterCache(cacheKey).catch(() => null);
  if (saved?.fingerprint === fingerprint) {
    if (saved.glbGzip?.byteLength) {
      const restored = await transformModelBytes(saved.glbGzip, "gunzip").catch(() => null);
      if (restored?.byteLength) return restored;
    }
    if (saved.glb?.byteLength) return saved.glb;
  }
  const { createCharacter } = await import("ara3d");
  const character = await createCharacter(characterInput, { detail, animations: ["idle", "look_around", "talk_gestures", "wave"] });
  const bytes = await toArrayBuffer((character as { glb?: unknown }).glb);
  if (!bytes) { character.dispose(); throw new Error("Ara3D did not return a reusable Driver GLB model"); }
  const compressed = await transformModelBytes(bytes, "gzip").catch(() => null);
  await writeCharacterCache({
    key: cacheKey, driverId: stableDriverId, fingerprint,
    glbGzip: compressed || undefined, glb: compressed ? undefined : bytes,
    originalByteLength: bytes.byteLength, savedAt: Date.now(),
  }).catch((error) => console.warn("Could not persist Driver avatar model:", error));
  character.dispose();
  return bytes;
}

function disposeScene(root: Three.Object3D) {
  root.traverse((object) => {
    const mesh = object as Three.Mesh;
    if (!mesh.isMesh) return;
    mesh.geometry?.dispose();
    const materials: Three.Material[] = Array.isArray(mesh.material) ? mesh.material : [mesh.material];
    materials.forEach((material) => {
      Object.values(material).forEach((value) => {
        if (value && typeof value === "object" && "isTexture" in value && (value as Three.Texture).isTexture) (value as Three.Texture).dispose();
      });
      material.dispose();
    });
  });
}

async function renderBatch(drivers: DriverIdentity[], onReady: (id: string, image: string) => void) {
  const pending = drivers.filter((driver, index) => !thumbnailCache.has(String(driver.id || driver.character_name || driver.name || index)));
  drivers.forEach((driver, index) => {
    const id = String(driver.id || driver.character_name || driver.name || index);
    const cached = thumbnailCache.get(id);
    if (cached) onReady(id, cached);
  });
  if (!pending.length) return;
  const THREE = await import("three");
  const { GLTFLoader } = await import("three/addons/loaders/GLTFLoader.js");
  const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true, powerPreference: "low-power" });
  renderer.setPixelRatio(1);
  renderer.setSize(72, 72, false);
  renderer.setClearColor(0x17191d, 0);
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.15;
  const scene = new THREE.Scene();
  scene.add(new THREE.AmbientLight(0xffffff, 1.55));
  const keyLight = new THREE.DirectionalLight(0xffe4c5, 2.0);
  keyLight.position.set(2.5, 3.5, 4);
  scene.add(keyLight);
  const fillLight = new THREE.DirectionalLight(0xb8c3d8, 0.65);
  fillLight.position.set(-3, 1.5, 2);
  scene.add(fillLight);
  const camera = new THREE.PerspectiveCamera(22, 1, 0.1, 30);
  camera.position.set(0, 0.42, 3.7);
  camera.lookAt(0, 0.42, 0);
  const loader = new GLTFLoader();
  try {
    for (let index = 0; index < drivers.length; index++) {
      const driver = drivers[index];
      const id = String(driver.id || driver.character_name || driver.name || index);
      if (thumbnailCache.has(id)) continue;
      let model: Three.Object3D | null = null;
      try {
        const bytes = await getDriverCharacterGlb(driver, index);
        const gltf = await loader.parseAsync(bytes.slice(0), "");
        model = gltf.scene;
        const bounds = new THREE.Box3().setFromObject(model);
        const size = bounds.getSize(new THREE.Vector3());
        const center = bounds.getCenter(new THREE.Vector3());
        const scale = size.y > 0 ? 1.55 / size.y : 1;
        model.scale.setScalar(scale);
        model.position.set(-center.x * scale, -center.y * scale, -center.z * scale);
        scene.add(model);
        renderer.render(scene, camera);
        const image = renderer.domElement.toDataURL("image/webp", 0.84);
        thumbnailCache.set(id, image);
        onReady(id, image);
      } catch (error) {
        console.warn("Could not render Ara3D Driver avatar:", id, error);
      } finally {
        if (model) { scene.remove(model); disposeScene(model); }
      }
    }
  } finally {
    renderer.dispose();
    renderer.forceContextLoss();
  }
}

export function renderDriverCharacterThumbnails(
  drivers: DriverIdentity[],
  onReady: (id: string, image: string) => void,
) {
  const task = renderQueue.then(() => renderBatch(drivers, onReady), () => renderBatch(drivers, onReady));
  renderQueue = task.then(() => undefined, () => undefined);
  return task;
}
