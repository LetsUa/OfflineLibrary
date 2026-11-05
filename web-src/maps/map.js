// Offline Manitoba map: MapLibre GL + a local PMTiles archive + the Protomaps basemap style.
// Everything is loaded from this server; nothing comes from the internet.
import { Map, addProtocol, NavigationControl, ScaleControl, AttributionControl, FullscreenControl } from "./vendor/maplibre-gl.mjs";

const here = new URL(".", location.href);
const tilesUrl = new URL("/tiles/manitoba-z15-20261104.pmtiles", location.href).href;
const dark = window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches;
const flavor = dark ? "dark" : "light";

const protocol = new pmtiles.Protocol();
addProtocol("pmtiles", protocol.tile);

const style = {
  version: 8,
  glyphs: new URL("assets/fonts/{fontstack}/{range}.pbf", here).href.replace("%7Bfontstack%7D", "{fontstack}").replace("%7Brange%7D", "{range}"),
  sprite: new URL("assets/sprites/v4/" + flavor, here).href,
  sources: {
    protomaps: {
      type: "vector",
      url: "pmtiles://" + tilesUrl,
      attribution: '© <a href="https://www.openstreetmap.org/copyright">OpenStreetMap contributors</a> (ODbL) · Protomaps',
    },
  },
  layers: basemaps.layers("protomaps", basemaps.namedFlavor(flavor), { lang: "en" }),
};

const map = new Map({
  container: "map",
  style,
  center: [-97.14, 49.9], // Winnipeg
  zoom: 9,
  minZoom: 3,
  maxZoom: 17,
  maxBounds: [[-106, 47.5], [-85, 61.5]],
  hash: true,
  attributionControl: false,
});
map.addControl(new NavigationControl(), "top-right");
map.addControl(new FullscreenControl(), "top-right");
map.addControl(new ScaleControl({ unit: "metric" }), "bottom-left");
map.addControl(new AttributionControl({ compact: false }), "bottom-right");

// Expose a small status hook for automated checks.
window.__mapStatus = { loaded: false, errors: [] };
map.on("load", () => { window.__mapStatus.loaded = true; document.body.dataset.mapLoaded = "1"; });
map.on("idle", () => { document.body.dataset.mapIdle = "1"; window.__mapStatus.tilesLoaded = map.areTilesLoaded(); });
map.on("error", (e) => { window.__mapStatus.errors.push(String(e && e.error && e.error.message || e)); });

const panel = document.getElementById("attribution");
const btn = document.getElementById("about-btn");
function show(open) { panel.hidden = !open; btn.setAttribute("aria-expanded", String(open)); }
btn.addEventListener("click", () => show(panel.hidden));
document.getElementById("about-close").addEventListener("click", () => show(false));
if (location.hash === "#attribution") show(true);
