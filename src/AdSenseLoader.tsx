import { useEffect } from "react";
import { useLocation } from "react-router-dom";
import type { Session } from "@supabase/supabase-js";
import { isAdSenseEligiblePage } from "./lib/adsensePolicy";

declare global {
  interface Window {
    __calerisAdSenseScriptActive?: boolean;
    __calerisAdSenseReloading?: boolean;
  }
}

const ADSENSE_SCRIPT =
  "https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=ca-pub-9534343314074858";

export default function AdSenseLoader({ session }: { session: Session | null }) {
  const { pathname } = useLocation();
  const eligible = isAdSenseEligiblePage(pathname, Boolean(session));

  useEffect(() => {
    if (!eligible) {
      // AdSense's page-level script cannot be reliably unloaded inside an SPA.
      // Reload once when leaving the approved public surface so it cannot keep
      // observing authenticated, navigation, or utility screens.
      if (window.__calerisAdSenseScriptActive && !window.__calerisAdSenseReloading) {
        window.__calerisAdSenseReloading = true;
        window.location.reload();
      }
      return;
    }

    if (document.querySelector('script[data-caleris-adsense="true"]')) {
      window.__calerisAdSenseScriptActive = true;
      return;
    }

    const script = document.createElement("script");
    script.async = true;
    script.crossOrigin = "anonymous";
    script.dataset.calerisAdsense = "true";
    script.src = ADSENSE_SCRIPT;
    script.onload = () => {
      script.dataset.calerisLoaded = "true";
    };
    script.onerror = () => {
      window.__calerisAdSenseScriptActive = false;
      script.remove();
    };
    window.__calerisAdSenseScriptActive = true;
    document.head.appendChild(script);
  }, [eligible, pathname]);

  return null;
}
