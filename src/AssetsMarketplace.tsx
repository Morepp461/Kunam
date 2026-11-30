import { useCallback, useEffect, useMemo, useState } from "react";
import { ArrowLeft, BadgeCheck, CarFront, House, Plane, Ship, ShoppingBag, Tag, Watch, Gem, Smartphone, BriefcaseBusiness, Shirt } from "lucide-react";
import { Link } from "react-router-dom";
import { supabase } from "./lib/supabase";
import "./assets-marketplace.css";

type CatalogItem = {
  asset_code: string; category: string; tier: number; brand_name: string; asset_class: string;
  price_eur: number; market_value_eur: number;
};
type OwnedAsset = CatalogItem & {
  id: string; acquired_at: string; acquisition_price_eur: number; current_value_eur?: number; completed_seasons?: number;
};
type Dashboard = {
  member_id: string; member_role: string; wallet_available: boolean; wallet_balance: number;
  asset_market_value_eur: number; asset_reputation_bonus: number;
  catalog: CatalogItem[]; owned: OwnedAsset[];
};

const categories = [
  ["all", "Semua"], ["motorcycles", "Motorcycles"], ["cars", "Cars"], ["ships", "Ships"],
  ["aircraft_jets", "Aircraft & Jets"], ["houses", "Houses"], ["apartments", "Apartments"],
  ["hotels", "Hotels"], ["wristwatches", "Wristwatches"], ["jewelry", "Perhiasan"],
  ["fashion_accessories", "Fashion & Accessories"], ["mobile_phones", "Mobile Phones"],
  ["business_hospitality", "Bisnis & Hospitality"],
] as const;
const categoryIcon: Record<string, any> = {
  motorcycles: CarFront, cars: CarFront, ships: Ship, aircraft_jets: Plane,
  houses: House, apartments: House, hotels: House, wristwatches: Watch, jewelry: Gem,
  fashion_accessories: Shirt, mobile_phones: Smartphone, business_hospitality: BriefcaseBusiness,
};
const money = (value: number) => "€ " + Number(value || 0).toLocaleString("id-ID", { maximumFractionDigits: 2 });
const dateLabel = (value: string) => new Date(value).toLocaleDateString("id-ID", { day: "2-digit", month: "short", year: "numeric" });

export default function AssetsMarketplace() {
  const [data, setData] = useState<Dashboard | null>(null);
  const [category, setCategory] = useState<string>("all");
  const [busy, setBusy] = useState<string>("");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");
  const [selling, setSelling] = useState<string>("");

  const load = useCallback(async () => {
    if (!supabase) { setError("Supabase belum terhubung."); setLoading(false); return; }
    setLoading(true);
    setError("");
    const { data: result, error: loadError } = await supabase.rpc("caleris_assets_get_dashboard");
    if (loadError) setError(loadError.message);
    else setData(result as Dashboard);
    setLoading(false);
  }, []);

  useEffect(() => { void load(); }, [load]);

  const visibleCatalog = useMemo(
    () => (data?.catalog ?? []).filter(item => category === "all" || item.category === category),
    [data, category],
  );

  const buy = async (item: CatalogItem) => {
    if (!supabase || busy) return;
    if (!data?.wallet_available) { setError("Wallet pribadi belum tersedia untuk akun ini."); return; }
    if (!window.confirm("Beli " + item.brand_name + " " + item.asset_class + " seharga " + money(item.price_eur) + "?")) return;
    setBusy(item.asset_code); setError(""); setNotice("");
    const { data: result, error: purchaseError } = await supabase.rpc("caleris_assets_buy", {
      p_asset_code: item.asset_code, p_idempotency_key: crypto.randomUUID(),
    });
    setBusy("");
    if (purchaseError) { setError(purchaseError.message); return; }
    setNotice(result?.status === "duplicate" ? "Pembelian ini sudah tercatat sebelumnya." : item.brand_name + " berhasil ditambahkan ke garasi asetmu.");
    await load();
  };

  const sellBack = async (asset: OwnedAsset) => {
    if (!supabase || busy || selling) return;
    const estimate = Number(asset.current_value_eur ?? asset.market_value_eur);
    if (!window.confirm("Jual kembali " + asset.brand_name + " " + asset.asset_class + " ke Caleris? Nilai estimasi saat ini " + money(estimate) + ". Nilai final dihitung server berdasarkan tier dan depresiasi musim.")) return;
    setSelling(asset.id); setError(""); setNotice("");
    const { data: result, error: sellError } = await supabase.rpc("caleris_assets_buyback", {
      p_asset_id: asset.id, p_idempotency_key: crypto.randomUUID(),
    });
    setSelling("");
    if (sellError) { setError(sellError.message); return; }
    setNotice("Buyback berhasil. Saldo bertambah " + money(Number(result?.payout_eur || 0)) + ".");
    await load();
  };

  return <main className="workspace assets-marketplace-page">
    <Link className="back-link" to="/dashboard"><ArrowLeft size={16} /> Dashboard</Link>
    <header className="assets-marketplace-header">
      <div><span className="section-eyebrow">CALERIS PRIVATE COLLECTION</span><h1 className="page-title">Assets Marketplace</h1>
        <p className="page-description">Koleksi pribadi member. Beli menggunakan saldo EUR dan jual kembali aset ke Caleris.</p></div>
      <div className="assets-header-mark"><ShoppingBag size={25} /><span>INDIVIDUAL OWNERSHIP</span></div>
    </header>

    {error && <p className="assets-message is-error" role="alert">{error}</p>}
    {notice && <p className="assets-message is-success" role="status">{notice}</p>}

    {loading ? <section className="workspace-card assets-loading">Memuat Assets Marketplace...</section> : data && <>
      <section className="assets-overview">
        <article><span>Personal Wallet</span><strong>{data.wallet_available ? money(data.wallet_balance) : "Unavailable"}</strong><small>Saldo EUR milik member</small></article>
        <article><span>Owned Asset Value</span><strong>{money(data.asset_market_value_eur)}</strong><small>Nilai pasar aset yang masih dimiliki</small></article>
        <article><span>User Reputation Bonus</span><strong>+{data.asset_reputation_bonus}</strong><small>Kontribusi aset pribadi pada reputasi member</small></article>
      </section>

      {!data.wallet_available && <p className="assets-message">Akun ini belum memiliki wallet pribadi yang terhubung. Katalog tetap bisa dilihat, tetapi transaksi belum tersedia.</p>}

      <section className="workspace-card assets-catalog-section">
        <div className="assets-section-heading"><div><span className="section-eyebrow">COLLECTION CATALOG</span><h2>Browse Assets</h2></div><span className="assets-count">{data.catalog.length} tiers</span></div>
        <nav className="assets-category-filter" aria-label="Filter kategori aset">
          {categories.map(([key, label]) => <button type="button" key={key} className={category === key ? "active" : ""} onClick={() => setCategory(key)}>{label}</button>)}
        </nav>
        <div className="assets-product-grid">
          {visibleCatalog.map(item => {
            const Icon = categoryIcon[item.category] ?? Tag;
            return <article className="assets-product-card" key={item.asset_code}>
              <div className="assets-product-art"><span>TIER {item.tier}</span><Icon size={31} strokeWidth={1.35} /></div>
              <div className="assets-product-copy"><span className="assets-product-category">{item.category.replace("_", " ")}</span>
                <h3>{item.brand_name}</h3><p>{item.asset_class}</p>
                <strong>{money(item.price_eur)}</strong>
                <small>Initial market value · {money(item.market_value_eur)}</small>
              </div>
              <button type="button" disabled={!data.wallet_available || busy === item.asset_code} onClick={() => void buy(item)}>
                {busy === item.asset_code ? "Processing..." : "Buy Asset"}
              </button>
            </article>;
          })}
        </div>
      </section>

      <section className="workspace-card assets-owned-section">
        <div className="assets-section-heading"><div><span className="section-eyebrow">YOUR COLLECTION</span><h2>Owned Assets</h2></div><span className="assets-count">{data.owned.length} owned</span></div>
        <div className="assets-owned-list">
          {data.owned.map(asset => <article className="assets-owned-row" key={asset.id}>
            <div><span className="assets-product-category">{asset.category.replace("_", " ")} · Tier {asset.tier}</span><strong>{asset.brand_name} {asset.asset_class}</strong>
              <small>Acquired {dateLabel(asset.acquired_at)} · Market value {money(asset.market_value_eur)}</small></div>
            <div className="assets-owned-actions">
              <span className="assets-listing-state">Nilai saat ini {money(asset.current_value_eur ?? asset.market_value_eur)}</span>
              <small>Depresiasi: {Number(asset.completed_seasons || 0) * 1.5}% · Maks. 24%</small>
              <button type="button" disabled={!!selling || !!busy} onClick={() => void sellBack(asset)}>
                {selling === asset.id ? "Processing..." : "Sell Back to Caleris"}
              </button>
            </div>
          </article>)}
          {!data.owned.length && <p className="assets-empty">Belum ada aset. Mulai koleksi dari katalog di atas.</p>}
        </div>
      </section>

      <footer className="assets-marketplace-footnote"><BadgeCheck size={15} /> Aset hanya dapat dijual kembali ke game. Perdagangan antar-member tidak tersedia.</footer>
    </>}
  </main>;
}
