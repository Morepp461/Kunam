import { useEffect, useRef } from "react";

type Props = { slot: string; label: string };

export default function AdSenseUnit({ slot, label }: Props) {
  const adRef = useRef<HTMLElement | null>(null);

  useEffect(() => {
    const element = adRef.current;
    if (!element || element.dataset.calAdsInitialized === "true") return;
    element.dataset.calAdsInitialized = "true";

    try {
      const adsWindow = window as typeof window & { adsbygoogle?: unknown[] };
      adsWindow.adsbygoogle = adsWindow.adsbygoogle || [];
      adsWindow.adsbygoogle.push({});
    } catch (error) {
      console.warn(`AdSense unit ${slot} could not be initialized.`, error);
    }
  }, [slot]);

  return (
    <section className="cal-adsense-placement" aria-label={label}>
      <span className="cal-adsense-label">ADVERTISEMENT</span>
      <ins
        ref={adRef as React.RefObject<HTMLModElement>}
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
