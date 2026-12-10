import { useMemo } from "react";
import { useSearchParams } from "react-router-dom";
import type { Session } from "@supabase/supabase-js";
import { BookOpen, Gift, LifeBuoy, Info } from "lucide-react";
import ReferralCenter from "./ReferralCenter";
import EconomyGuide from "./EconomyGuide";
import SupportCenter from "./SupportCenter";
import AboutUs from "./AboutUs";
import "./caleris-hub.css";

type Section = "referrals" | "economy" | "support" | "about";
const sections: { id: Section; label: string; icon: typeof Gift }[] = [
  { id: "referrals", label: "Referral Program", icon: Gift },
  { id: "economy", label: "Economy Guide", icon: BookOpen },
  { id: "support", label: "Support Center", icon: LifeBuoy },
  { id: "about", label: "About Us", icon: Info },
];

export default function CalerisHub({ session, isAdmin }: { session: Session; isAdmin: boolean }) {
  const [params, setParams] = useSearchParams();
  const section = useMemo<Section>(() => {
    const requested = params.get("section");
    return sections.some((item) => item.id === requested) ? requested as Section : "referrals";
  }, [params]);
  const selectSection = (next: Section) => setParams({ section: next }, { replace: true });

  return <main className="caleris-hub">
    <header className="caleris-hub-header">
      <div><span className="caleris-hub-eyebrow">CALERIS MASTERS</span><h1>Caleris Hub</h1><p>One place for referrals, economy, support, and community information.</p></div>
    </header>
    <nav className="caleris-hub-tabs" aria-label="Caleris Hub sections" role="tablist">
      {sections.map(({ id, label, icon: Icon }) => <button key={id} type="button" role="tab" aria-selected={section === id} className={section === id ? "is-active" : ""} onClick={() => selectSection(id)}><Icon size={17}/><span>{label}</span></button>)}
    </nav>
    <section className="caleris-hub-content" role="tabpanel">
      {section === "referrals" && <ReferralCenter/>}
      {section === "economy" && <EconomyGuide/>}
      {section === "support" && <SupportCenter session={session} isAdmin={isAdmin}/>}
      {section === "about" && <AboutUs/>}
    </section>
  </main>;
}
