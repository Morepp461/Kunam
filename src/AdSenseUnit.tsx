import { useEffect, useRef } from "react";
import { useLocation } from "react-router-dom";
import { isAdSenseEligiblePage } from "./lib/adsensePolicy";
import "./adsense.css";

type Props = { slot: string; label: string; enabled?: boolean };

export default function AdSenseUnit({ slot, label, enabled = true }: Props) {
  const adRef = useRef<HTMLModElement | null>(null);
  const { pathname } = useLocation();
  const eligible = enabled && isAdSenseEligiblePage(pathname, false);

  useEffect(() => {
    const element = adRef.current;
    if (!eligible || !element || element.dataset.calAdsInitialized === "true") return;
    if (!document.querySelector('script[data-caleris-adsense="true"]')) return;
    element.dataset.calAdsInitialized = "true";

    try {
      const adsWindow = window as typeof window & { adsbygoogle?: unknown[] };
      adsWindow.adsbygoogle = adsWindow.adsbygoogle || [];
      adsWindow.adsbygoogle.push({});
    } catch (error) {
      console.warn(`AdSense unit ${slot} could not be initialized.`, error);
    }
  }, [eligible, slot]);

  if (!eligible) return null;

  return (
    <section className="cal-adsense-placement" aria-label={label}>
      <span className="cal-adsense-label">ADVERTISEMENT</span>
      <ins
        ref={adRef}
        className="adsbygoogle cal-adsense-unit"
        style={{ display: "block" }}
        data-ad-client="ca-pub-9534343314074858"
        data-ad-slot={slot}
        data-ad-format="auto"
        data-full-width-responsive="true"
      />
    </section>
  );
}
