from pathlib import Path
import json
import unittest

ROOT = Path(__file__).resolve().parents[1]

class SeoPrivacyRegressionTests(unittest.TestCase):
    def test_robots_does_not_block_vite_assets(self):
        robots = (ROOT / "public/robots.txt").read_text()
        self.assertIn("Allow: /assets/", robots)
        self.assertIn("Disallow: /assets$", robots)
        self.assertNotIn("Disallow: /assets/\n", robots)

    def test_sitemap_contains_only_public_routes(self):
        sitemap = (ROOT / "public/sitemap.xml").read_text()
        for private in ["/dashboard", "/admin", "/member-id/"]:
            self.assertNotIn(private, sitemap)
        self.assertIn("/help-center", sitemap)
        self.assertIn("https://calerismasters.com/privacy-policy", sitemap)
        self.assertIn("https://calerismasters.com/terms-and-conditions", sitemap)

    def test_private_vercel_headers_are_noindex_and_no_store(self):
        config = json.loads((ROOT / "vercel.json").read_text())
        routes = {entry["source"]: {h["key"].lower(): h["value"] for h in entry["headers"]} for entry in config["headers"]}
        for path in ["/dashboard", "/admin", "/driver-panel", "/team-panel", "/fia-panel", "/account", "/paddock-access", "/transfer-market", "/member/:memberId", "/member-id/:memberCode", "/team/:teamId"]:
            self.assertIn("noindex", routes[path]["x-robots-tag"])
            self.assertIn("no-store", routes[path]["cache-control"])

    def test_llms_excludes_private_routes(self):
        llms = (ROOT / "public/llms.txt").read_text()
        self.assertIn("Privacy and access boundaries", llms)
        self.assertNotIn("/dashboard](", llms)
        self.assertNotIn("/admin](", llms)

    def test_indexnow_automation_waits_for_published_key_and_sitemap(self):
        script = (ROOT / "scripts/submit-indexnow.mjs").read_text()
        workflow = (ROOT / ".github/workflows/indexnow-submit.yml").read_text()
        self.assertIn("keyLocation", script)
        self.assertIn("publishedKey !== key", script)
        self.assertIn("for (let attempt = 1; attempt <= 10", script)
        self.assertIn("branches:\\n      - main", workflow)

    def test_prerender_script_uses_public_allowlist_only(self):
        script = (ROOT / "scripts/prerender-public-seo.mjs").read_text()
        self.assertIn("/main-event/global", script)
        self.assertNotIn('path: "/dashboard"', script)
        self.assertNotIn('path: "/admin"', script)

if __name__ == "__main__":
    unittest.main()
