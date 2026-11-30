from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]

def read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")

assets_sql = read("supabase/migrations/20261127140000_assets_marketplace_core.sql")
achievement_sql = read("supabase/migrations/20261127141000_achievement_expansion_digital_id_templates.sql")
midtrans_sql = read("supabase/migrations/20261127142000_midtrans_hq_shop_foundation.sql")
assets_page = read("src/AssetsMarketplace.tsx")
asset_upgrade_sql = read("supabase/migrations/20261130150000_asset_collection_rewards_buyback.sql")
asset_dedupe_sql = read("supabase/migrations/20261130151000_asset_reward_idempotency_reputation_dedupe.sql")
member_directory = read("supabase/functions/member-directory/index.ts")
shop_page = read("src/ShopPage.tsx")
app = read("src/App.tsx")
layout = read("src/MainLayout.tsx")
community = read("src/CommunityProgression.tsx")
public_id = read("src/PublicMemberId.tsx")
digital_css = read("src/community-progression.css")
midtrans_fn = read("supabase/functions/midtrans-hq-shop/index.ts")

# Assets: exactly eight catalogs, five tiers each, with the owner-approved Cars names/prices.
catalog_rows = re.findall(
    r"\('([a-z_]+_tier_([1-5]))','([a-z_]+)',([1-5]),'([^']+)','([^']+)',([0-9]+),([0-9]+)\)",
    assets_sql,
)
assert len(catalog_rows) == 40, f"Expected 40 catalog rows, got {len(catalog_rows)}"
by_category = {}
for code, tier, category, tier_number, brand, asset_class, price, market_value in catalog_rows:
    by_category.setdefault(category, []).append(int(tier_number))
assert len(by_category) == 8
assert all(sorted(tiers) == [1, 2, 3, 4, 5] for tiers in by_category.values())
for fragment in [
    "'cars_tier_1','cars',1,'Avanzo','Compact',250000,250000",
    "'cars_tier_2','cars',2,'Hyande','Executive',750000,750000",
    "'cars_tier_3','cars',3,'GTW','Sports',2000000,2000000",
    "'cars_tier_4','cars',4,'Lambegini','Supercar',6000000,6000000",
    "'cars_tier_5','cars',5,'Farrara','Hypercar',15000000,15000000",
]:
    assert fragment in assets_sql, f"Missing approved Cars catalog row: {fragment}"

assert "private.caleris_assets_reputation_bonus" in assets_sql
assert "private.caleris_assets_reputation_bonus" in asset_dedupe_sql
assert "select 0" in asset_dedupe_sql
assert "'asset_reputation_bonus'" in assets_sql
assert "tax_eur',0" in assets_sql and "individual_asset_tax" not in assets_sql.lower()
assert "caleris_assets_buy_listing" in assets_sql and "sale_transfer" in assets_sql
assert "revoke all on function public.caleris_assets_buy_listing" in asset_upgrade_sql
assert "revoke all on function public.caleris_assets_list" in asset_upgrade_sql
assert "caleris_assets_buyback" in asset_upgrade_sql
assert "asset_buyback" in asset_upgrade_sql and "v_destination.account_kind<>''vreeo_bank''" in asset_upgrade_sql
assert "payout_cap_multiplier between 0.50 and 1.25" in asset_upgrade_sql
assert "ownership_status='sold_back'" in asset_upgrade_sql
assert "least(0.24,v_completed*0.015)" in asset_upgrade_sql
assert "when 1 then 25 when 2 then 50 when 3 then 150 when 4 then 450 else 900" in asset_upgrade_sql
assert "when 1 then 5 when 2 then 10 when 3 then 20 when 4 then 60 else 180" in asset_upgrade_sql
assert "primary key(member_id,asset_code)" in asset_upgrade_sql
assert "reputation_active" in asset_upgrade_sql
assert 'path="/assets"' in app
assert 'to:"/assets"' in layout
assert 'caleris_assets_buy' in assets_page and 'caleris_assets_buyback' in assets_page
assert "caleris_assets_buy_listing" not in assets_page
assert "caleris_assets_list" not in assets_page and "caleris_assets_cancel_listing" not in assets_page
assert "Sell Back to Caleris" in assets_page
assert "jewelry" in assets_page and "fashion_accessories" in assets_page
assert "mobile_phones" in assets_page and "business_hospitality" in assets_page
assert "user_reputation" in asset_upgrade_sql and "total_fans" in asset_upgrade_sql
assert "caleris_team_reputation" in member_directory and "total_fans" in member_directory
assert "profile.reputation" in app and "profile.total_fans" in app
assert 'info("User Reputation"' in app and 'info("Total Fans"' in app
assert "member_purchase_team_hq_project_slot" not in shop_page
assert "caleris_assets_catalog" not in shop_page

# Achievement engine: source-owned rewards stay inside the existing 5–20 XP range.
assert "'achievement'" in achievement_sql
assert "array['race_result','race_result_correction','checkin','quest','milestone','shop_purchase','admin_adjustment','achievement']" in achievement_sql
assert "when 'driver_season_champion' then 20" in achievement_sql
assert "when 'team_champion' then 20" in achievement_sql
assert "between 5 and 20" in achievement_sql
for role in ["role_driver", "role_team_owner", "role_principal", "role_agent"]:
    assert role in achievement_sql
assert "role_fia" not in achievement_sql.lower()
assert "role_admin" not in achievement_sql.lower()
for source in ["caleris_community_votes", "caleris_member_race_checkins", "caleris_quest_assignments", "caleris_race_result_entries"]:
    assert source in achievement_sql

# Digital ID: exactly 14 code-owned templates, 14 distinct CSS compositions.
template_rows = re.findall(r"\('(license|reputation|division)_[a-z0-9_]+','(?:license|reputation|division)'", achievement_sql)
assert len(template_rows) == 14, f"Expected 14 Digital ID templates, got {len(template_rows)}"
template_keys = re.findall(r"\('((?:license|reputation|division)_[a-z0-9_]+)','(?:license|reputation|division)'", achievement_sql)
assert len(set(template_keys)) == 14
for key in template_keys:
    assert f".cp-id-template--{key}" in digital_css, f"Missing visual template for {key}"
    css_start = digital_css.index(f".cp-id-template--{key}")
    rule_start = digital_css.index("{", css_start) + 1
    rule_end = digital_css.index("}", rule_start)
    css_rule = digital_css[rule_start:rule_end]
    area_match = re.search(r'grid-template-areas:"([^"]+)"', css_rule)
    assert area_match, f"Missing layout areas for {key}"
    first_row = area_match.group(1).split('" "')[0].split()
    assert first_row[-1] == "brand", f"CALERIS logo must stay top-right for {key}"
assert "caleris_save_digital_id_v2" in community
assert "p_badge_codes: selectedBadges" in community
assert "selectedBadges.length > 3" in community
assert "Add%20a%20heading_20260907_003952_0000.png" in community
assert "profile-avatars" in public_id
assert "Add%20a%20heading_20260907_003952_0000.png" in public_id
assert "public_visible" in achievement_sql
assert "grid-template-columns:82px minmax(0,1fr) 76px" in digital_css
assert ".cp-id-template .cp-id-brand img{width:65px;height:36px}" in digital_css

# Paid Shop: fixed IDR price, inactive by default, no legacy EUR wallet purchase.
assert "price_idr=29900" in midtrans_sql
assert "is_active=false" in midtrans_sql
assert "revoke all on function public.member_purchase_team_hq_project_slot(text)" in midtrans_sql
assert "grant execute on function public.caleris_midtrans_finalize_order" in midtrans_sql
assert "MIDTRANS_SIGNATURE_KEY" in midtrans_fn
assert "signature_key" in midtrans_fn
assert "/status" in midtrans_fn
assert "caleris_midtrans_finalize_order" in midtrans_fn
assert "window.location.assign(data.redirect_url)" in shop_page
assert "notifikasi pembayaran" in shop_page.lower()
assert "member_purchase_team_hq_project_slot" not in shop_page

new_catalog_rows = re.findall(r"\('([a-z_]+_tier_([1-5]))','(jewelry|fashion_accessories|mobile_phones|business_hospitality)',([1-5]),'([^']+)','([^']+)',([0-9]+),([0-9]+)\)", asset_upgrade_sql)
assert len(new_catalog_rows) == 20, f"Expected 20 new assets, got {len(new_catalog_rows)}"
assert len({row[2] for row in new_catalog_rows}) == 4
assert "create or replace view public.caleris_user_reputation" in asset_dedupe_sql
assert "asset_reputation" in asset_dedupe_sql
print("Assets Marketplace, game-only buyback, asset rewards, public reputation, achievement, Digital ID, and Midtrans checks passed.")
