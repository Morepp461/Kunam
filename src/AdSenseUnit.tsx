import { useEffect, useRef } from "react";
import { useLocation } from "react-router-dom";
import { isAdSenseEligiblePage } from "./lib/adsensePolicy";
import "./adsense.css";

type Props = { slot: string; label: string; enabled?: boolean; isAuthenticated?: boolean };

declare global {
  interface Window {
    adsbygoogle?: unknown[];
    __calerisAdSenseScriptActive?: boolean;
  }
}

const ADSENSE_SCRIPT =
  "https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=ca-pub-9534343314074858";

export default function AdSenseUnit({ slot, label, enabled = true, isAuthenticated = false }: Props) {
  const adRef = useRef<HTMLModElement | null>(null);
  const { pathname } = useLocation();
  const eligible = enabled && isAdSenseEligiblePage(pathname, isAuthenticated);

  useEffect(() => {
    const element = adRef.current;
    if (!eligible || !element || element.dataset.calAdsInitialized === "true") return;

    let script = document.querySelector<HTMLScriptElement>('script[data-caleris-adsense="true"]');
    if (!script) {
      script = document.createElement("script");
      script.async = true;
      script.crossOrigin = "anonymous";
      script.dataset.calerisAdsense = "true";
      script.src = ADSENSE_SCRIPT;
      script.onerror = () => {
        window.__calerisAdSenseScriptActive = false;
        script?.remove();
      };
      window.__calerisAdSenseScriptActive = true;
      document.head.appendChild(script);
    } else {
      window.__calerisAdSenseScriptActive = true;
    }

    const initialize = () => {
      if (!element.isConnected || element.dataset.calAdsInitialized === "true") return;
      try {
        window.adsbygoogle = window.adsbygoogle || [];
        window.adsbygoogle.push({});
        element.dataset.calAdsInitialized = "true";
      } catch (error) {
        console.warn(`AdSense unit ${slot} could not be initialized.`, error);
      }
    };

    if (script.dataset.calerisLoaded === "true") initialize();
    else {
      script.addEventListener("load", () => {
        script!.dataset.calerisLoaded = "true";
        initialize();
      }, { once: true });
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
