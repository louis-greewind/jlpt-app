const V='nd-v1';
const SHELL=['./','index.html','style.css','app.js','manifest.webmanifest','icon.svg'];
self.addEventListener('install',e=>{e.waitUntil(caches.open(V).then(c=>c.addAll(SHELL)).then(()=>self.skipWaiting()));});
self.addEventListener('activate',e=>{e.waitUntil(caches.keys().then(ks=>Promise.all(ks.filter(k=>k!==V).map(k=>caches.delete(k)))).then(()=>self.clients.claim()));});
self.addEventListener('fetch',e=>{
  if(e.request.method!=='GET')return;
  const isData=e.request.url.includes('/data/');
  e.respondWith(caches.open(V).then(async c=>{
    const hit=await c.match(e.request);
    // data is immutable per version: cache-first. shell: network-first so updates arrive.
    if(isData&&hit)return hit;
    try{const r=await fetch(e.request);if(r.ok)c.put(e.request,r.clone());return r;}
    catch(err){if(hit)return hit;throw err;}
  }));
});
