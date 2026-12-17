const key = process.env.INDEXNOW_KEY || "calerismasters-indexnow-2026-12-17";
const host = "calerismasters.com";
const sitemapUrl = "https://" + host + "/sitemap.xml";
const keyUrl = "https://" + host + "/" + key + ".txt";
let sitemapResponse;
let urls = [];

for (let attempt = 1; attempt <= 10; attempt += 1) {
  try {
    const [sitemap, keyFile] = await Promise.all([
      fetch(sitemapUrl, { signal: AbortSignal.timeout(15000) }),
      fetch(keyUrl, { signal: AbortSignal.timeout(15000) })
    ]);
    if (!sitemap.ok || !keyFile.ok) throw new Error("Production SEO files are not ready yet.");
    const publishedKey = (await keyFile.text()).trim();
    if (publishedKey !== key) throw new Error("IndexNow verification key does not match the published key file.");
    sitemapResponse = sitemap;
    const xml = await sitemap.text();
    urls = [...xml.matchAll(/<loc>([^<]+)<\\/loc>/g)].map((match) => match[1]);
    if (!urls.length) throw new Error("Production sitemap contains no URLs.");
    break;
  } catch (error) {
    if (attempt === 10) throw error;
    console.log("Production deploy not ready for IndexNow (attempt " + attempt + "/10); retrying in 15 seconds.");
    await new Promise((resolve) => setTimeout(resolve, 15000));
  }
}

const payload = { host, key, keyLocation: keyUrl, urlList: urls };
const response = await fetch("https://api.indexnow.org/indexnow", {
  method: "POST",
  headers: { "content-type": "application/json; charset=utf-8" },
  body: JSON.stringify(payload),
  signal: AbortSignal.timeout(30000)
});
if (![200, 202].includes(response.status)) {
  throw new Error("IndexNow rejected submission: HTTP " + response.status + " " + await response.text());
}
console.log("IndexNow accepted " + urls.length + " public sitemap URLs (HTTP " + response.status + ").");
