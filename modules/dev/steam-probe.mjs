// Reports the dates shown on the pages open in Steam, through Steam's DevTools
// port (Steam started with `steam -dev`). Exits 1 when a page shows a US-style
// date ("Dec 9, 2026"), so it can tell whether a date fix works in Steam.
//
// Usage: steam-probe [URL regex]   (default: Store pages)
const pattern = new RegExp(process.argv[2] ?? "store\\.steampowered\\.com");
const port = process.env.STEAM_DEVTOOLS_PORT ?? "8080";

let targets;
try {
  targets = await (await fetch(`http://127.0.0.1:${port}/json`)).json();
} catch {
  console.error(`No DevTools port on 127.0.0.1:${port}: start Steam with \`steam -dev\`.`);
  process.exit(2);
}
const pages = targets.filter((t) => t.type === "page" && pattern.test(t.url));
if (pages.length === 0) {
  console.error(`No open page matches ${pattern}. Open pages:`);
  for (const t of targets.filter((t) => t.type === "page")) console.error(`  ${t.title}  ${t.url}`);
  process.exit(2);
}

const months = "(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*";
const probe = `(() => {
  const text = document.body ? document.body.innerText : "";
  const found = (re) => [...new Set(text.match(re) ?? [])].slice(0, 8);
  return {
    languages: navigator.languages,
    plugins: window.PLUGIN_LIST ? Object.keys(window.PLUGIN_LIST) : null,
    usDates: found(/\\b${months} \\d{1,2}, \\d{4}\\b/g),
    dayFirstDates: found(/\\b\\d{1,2} ${months},? \\d{4}\\b/g),
  };
})()`;

let red = false;
for (const page of pages) {
  const ws = new WebSocket(page.webSocketDebuggerUrl);
  await new Promise((ok, ko) => { ws.onopen = ok; ws.onerror = ko; });
  const reply = new Promise((ok) => { ws.onmessage = (m) => ok(JSON.parse(m.data)); });
  ws.send(JSON.stringify({ id: 1, method: "Runtime.evaluate", params: { expression: probe, returnByValue: true } }));
  const result = (await reply).result?.result?.value ?? {};
  ws.close();
  console.log(`${page.title}\n  ${page.url}`);
  for (const [key, value] of Object.entries(result)) console.log(`  ${key}: ${JSON.stringify(value)}`);
  if (result.usDates?.length) red = true;
}
console.log(red ? "RED: a page shows US-style dates" : "GREEN: no US-style dates");
process.exit(red ? 1 : 0);
