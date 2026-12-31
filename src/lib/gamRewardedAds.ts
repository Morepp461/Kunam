type GPTEvent = { slot?: unknown; makeRewardedVisible?: () => boolean };
type GPTSlot = { addService: (service: unknown) => GPTSlot };
type GPT = {
  cmd: { push: (callback: () => void) => void };
  enums: { OutOfPageFormat: { REWARDED: unknown } };
  defineOutOfPageSlot: (path: string, format: unknown) => GPTSlot | null;
  pubads: () => {
    addEventListener: (name: string, callback: (event: GPTEvent) => void) => void;
    removeEventListener?: (name: string, callback: (event: GPTEvent) => void) => void;
  };
  enableServices: () => void;
  display: (slot: GPTSlot) => void;
  destroySlots: (slots: GPTSlot[]) => void;
};
declare global { interface Window { googletag?: GPT & { apiReady?: boolean }; } }

let scriptPromise: Promise<GPT> | null = null;
let servicesEnabled = false;
function loadGPT(): Promise<GPT> {
  if (window.googletag?.apiReady) return Promise.resolve(window.googletag);
  if (scriptPromise) return scriptPromise;
  scriptPromise = new Promise((resolve, reject) => {
    window.googletag = window.googletag || ({ cmd: [] } as unknown as GPT);
    const script = document.createElement("script");
    script.async = true;
    script.src = "https://securepubads.g.doubleclick.net/tag/js/gpt.js";
    script.onload = () => {
      const gpt = window.googletag;
      if (!gpt) return reject(new Error("Google Publisher Tag gagal dimuat."));
      gpt.cmd.push(() => resolve(gpt));
    };
    script.onerror = () => { scriptPromise = null; reject(new Error("Google Publisher Tag gagal dimuat.")); };
    document.head.appendChild(script);
  });
  return scriptPromise;
}

export type RewardedResult = "granted" | "closed" | "unavailable";
export async function showGAMRewardedAd(adUnitPath: string, onGranted: () => void): Promise<RewardedResult> {
  if (!adUnitPath.startsWith("/") || adUnitPath.split("/").filter(Boolean).length < 2) {
    throw new Error("GAM Ad Unit Path tidak valid.");
  }
  const gpt = await loadGPT();
  return new Promise((resolve, reject) => {
    gpt.cmd.push(() => {
      const slot = gpt.defineOutOfPageSlot(adUnitPath, gpt.enums.OutOfPageFormat.REWARDED);
      if (!slot) return resolve("unavailable");
      let finished = false;
      let granted = false;
      let timeoutId: number | undefined;
      const service = gpt.pubads();
      const cleanup = () => {
        if (timeoutId !== undefined) window.clearTimeout(timeoutId);
        service.removeEventListener?.("rewardedSlotReady", ready);
        service.removeEventListener?.("rewardedSlotGranted", grant);
        service.removeEventListener?.("rewardedSlotClosed", close);
        gpt.destroySlots([slot]);
      };
      const ready = (event: GPTEvent) => {
        if (event.slot !== slot || !event.makeRewardedVisible || finished) return;
        if (!event.makeRewardedVisible()) {
          finished = true; cleanup(); resolve("unavailable");
        }
      };
      const grant = (event: GPTEvent) => {
        if (event.slot !== slot || finished || granted) return;
        granted = true;
        onGranted();
      };
      const close = (event: GPTEvent) => {
        if (event.slot !== slot || finished) return;
        finished = true; cleanup(); resolve(granted ? "granted" : "closed");
      };
      try {
        slot.addService(service);
        service.addEventListener("rewardedSlotReady", ready);
        service.addEventListener("rewardedSlotGranted", grant);
        service.addEventListener("rewardedSlotClosed", close);
        timeoutId = window.setTimeout(() => {
          if (finished) return;
          finished = true;
          cleanup();
          resolve(granted ? "granted" : "unavailable");
        }, 30000);
        if (!servicesEnabled) { gpt.enableServices(); servicesEnabled = true; }
        gpt.display(slot);
      } catch (error) {
        finished = true; cleanup(); reject(error);
      }
    });
  });
}
