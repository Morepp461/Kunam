import React, { useEffect } from "react";
import { useLocation } from "react-router-dom";

declare global {
  interface Window {
    dataLayer?: unknown[];
    gtag?: (...args: unknown[]) => void;
  }
}

const env = import.meta.env as ImportMetaEnv & {
  VITE_GA_MEASUREMENT_ID?: string;
  VITE_POSTHOG_KEY?: string;
  VITE_POSTHOG_HOST?: string;
  VITE_SENTRY_DSN?: string;
};
const measurementId = env.VITE_GA_MEASUREMENT_ID?.trim();
const posthogKey = env.VITE_POSTHOG_KEY?.trim();
const posthogHost = env.VITE_POSTHOG_HOST?.trim() || "https://us.i.posthog.com";
const sentryDsn = env.VITE_SENTRY_DSN?.trim();
let posthogInitialized = false;
let sentryInitialized = false;

export function AnalyticsTracker() {
  const location = useLocation();

  useEffect(() => {
    let cancelled = false;
    const sendPageView = () => {
      const consent = localStorage.getItem("caleris-analytics-consent");
      if (consent !== "granted") {
        if (posthogInitialized) void import("posthog-js").then(({ default: posthog }) => posthog.opt_out_capturing());
        return;
      }

      if (measurementId) {
        if (!document.getElementById("caleris-ga-script")) {
          window.dataLayer = window.dataLayer || [];
          window.gtag = window.gtag || function (...args: unknown[]) { window.dataLayer?.push(args); };
          const script = document.createElement("script");
          script.id = "caleris-ga-script";
          script.async = true;
          script.src = "https://www.googletagmanager.com/gtag/js?id=" + encodeURIComponent(measurementId);
          document.head.appendChild(script);
          window.gtag("js", new Date());
          window.gtag("config", measurementId, { send_page_view: false });
        }
        window.gtag?.("event", "page_view", { page_path: location.pathname });
      }

      const projectKey = posthogKey;
      if (projectKey) {
        void import("posthog-js").then(({ default: posthog }) => {
          if (cancelled || localStorage.getItem("caleris-analytics-consent") !== "granted") return;
          if (!posthogInitialized) {
            posthog.init(projectKey, {
              api_host: posthogHost,
              autocapture: false,
              capture_pageview: false,
              capture_pageleave: false,
              disable_session_recording: true,
              disable_surveys: true,
              person_profiles: "never",
              persistence: "memory",
              opt_out_capturing_by_default: true,
              respect_dnt: true,
            });
            posthogInitialized = true;
          }
          posthog.opt_in_capturing();
          posthog.capture("$pageview", { $current_url: window.location.origin + location.pathname });
        }).catch(() => undefined);
      }

      if (sentryDsn && !sentryInitialized) {
        sentryInitialized = true;
        void import("@sentry/react").then((Sentry) => {
          if (cancelled) return;
          Sentry.init({
            dsn: sentryDsn,
            environment: import.meta.env.MODE,
            tracesSampleRate: 0,
            beforeSend(event) {
              if (localStorage.getItem("caleris-analytics-consent") !== "granted") return null;
              event.request = undefined;
              event.user = undefined;
              event.breadcrumbs = undefined;
              event.extra = undefined;
              event.contexts = undefined;
              event.tags = undefined;
              for (const exception of event.exception?.values ?? []) {
                exception.value = exception.type || "Client exception";
              }
              return event;
            },
          });
        }).catch(() => { sentryInitialized = false; });
      }
    };

    const onConsentChange = () => sendPageView();
    sendPageView();
    window.addEventListener("caleris-analytics-consent-changed", onConsentChange);
    return () => {
      cancelled = true;
      window.removeEventListener("caleris-analytics-consent-changed", onConsentChange);
    };
  }, [location.pathname]);

  return null;
}

export function AnalyticsConsentSettings() {
  const [consent, setConsent] = React.useState<"granted" | "denied">(() =>
    localStorage.getItem("caleris-analytics-consent") === "granted" ? "granted" : "denied"
  );
  const update = (value: "granted" | "denied") => {
    localStorage.setItem("caleris-analytics-consent", value);
    setConsent(value);
    window.dispatchEvent(new Event("caleris-analytics-consent-changed"));
  };
  return <div className="admin-section">
    <h2>Analytics Privacy</h2>
    <p className="field-hint">CALERIS hanya mengirim statistik kunjungan dan laporan error teknis jika kamu mengizinkan. Tidak ada session replay, autocapture, identitas akun, atau query URL yang dikirim. Tanpa persetujuan, pengumpulan data dinonaktifkan.</p>
    <div className="admin-actions">
      <button className={consent === "granted" ? "action primary" : "action"} onClick={() => update("granted")}>Izinkan analytics</button>
      <button className={consent === "denied" ? "action primary" : "action"} onClick={() => update("denied")}>Tolak analytics</button>
    </div>
    <span className="field-hint">Status: {consent === "granted" ? "Diizinkan" : "Tidak diizinkan"}</span>
  </div>;
}
