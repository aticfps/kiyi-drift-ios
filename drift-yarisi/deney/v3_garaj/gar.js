const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const c=await b.newContext({viewport:{width:896,height:414},deviceScaleFactor:2});const p=await c.newPage();
p.on('pageerror',e=>console.log('HATA',e.message));p.on('requestfailed',r=>console.log('YOK',r.url()));
for(const s of (process.argv[2]||'ana,parcaA,parcaB,ayar,boya,plaka,fark,profil').split(',')){await p.goto('file://'+__dirname+`/gar.html?s=${s}`);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(120);await p.screenshot({path:__dirname+`/g_${s}.png`})}
await b.close()})()
