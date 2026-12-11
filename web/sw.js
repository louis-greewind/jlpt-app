const V='nd-v3';
const SHELL=['./','index.html','style.css','app.js','manifest.webmanifest','icon.svg'];
// Pages sends max-age=600, so bypass the HTTP cache for the app shell or updates arrive late.
self.addEventListener('install',e=>{e.waitUntil(caches.open(V).then(c=>Promise.all(SHELL.map(u=>fetch(new Request(u,{cache:'reload'})).then(r=>c.put(u,r))))).then(()=>self.skipWaiting()));});
self.addEventListener('activate',e=>{e.waitUntil(caches.keys().then(ks=>Promise.all(ks.filter(k=>k!==V).map(k=>caches.delete(k)))).then(()=>self.clients.claim()));});
self.addEventListener('fetch',e=>{
  if(e.request.method!=='GET')return;
  const isData=e.request.url.includes('/data/');
  e.respondWith(caches.open(V).then(async c=>{
    const hit=await c.match(e.request);
    // data files are versioned with the cache name: cache-first. App shell: network-first, never the HTTP cache.
    if(isData&&hit)return hit;
    try{const r=await fetch(isData?e.request:new Request(e.request,{cache:'no-cache'}));if(r.ok)c.put(e.request,r.clone());return r;}
    catch(err){if(hit)return hit;throw err;}
  }));
});
