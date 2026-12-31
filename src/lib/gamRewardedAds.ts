type GPTEvent = { slot?: unknown; makeRewardedVisible?: () => boolean; payload?: unknown };
type GPT = {
  cmd: { push: (callback: () => void) => void };
  enums: { OutOfPageFormat: { REWARDED: unknown } };
  defineOutOfPageSlot: (path: string, format: unknown) => unknown;
  pubads: () => {
    addEventListener: (name: string, callback: (event: GPTEvent) => void) => void;
    removeEventListener?: (name: string, callback: (event: GPTEvent) => void) => void;
  };
  enableServices: () => void;
  display: (slot: unknown) => void;
  destroySlots: (slots: unknown[]) => void;
};
declare global { interface Window { googletag?: GPT & { apiReady?: boolean }; } }

let scriptPromise: Promise<GPT> | null = null;
function loadGPT(): Promise<GPT> {
  if (window.googletag?.apiReady) return Promise.resolve(window.googletag);
  if (scriptPromise) return scriptPromise;
  scriptPromise = new Promise((resolve, reject) => {
    window.googletag = window.googletag || ({ cmd: { push: (fn: () => void) => fn() } } as unknown as GPT);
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
      const cleanup = () => {
        gpt.pubads().removeEventListener?.("rewardedSlotReady", ready);
        gpt.pubads().removeEventListener?.("rewardedSlotGranted", grant);
        gpt.pubads().removeEventListener?.("rewardedSlotClosed", close);
        gpt.destroySlots([slot]);
      };
      const ready = (event: GPTEvent) => {
        if (event.slot !== slot || !event.makeRewardedVisible) return;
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
        gpt.pubads().addEventListener("rewardedSlotReady", ready);
        gpt.pubads().addEventListener("rewardedSlotGranted", grant);
        gpt.pubads().addEventListener("rewardedSlotClosed", close);
        gpt.enableServices();
        gpt.display(slot);
      } catch (error) {
        finished = true; cleanup(); reject(error);
      }
    });
  });
}
