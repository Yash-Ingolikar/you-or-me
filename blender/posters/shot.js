// node shot.js page.html out.png width height [query] [scale]
const {chromium}=require('playwright');const path=require('path');
(async()=>{const [,,p,o,w,h,q='',s='1']=process.argv;const b=await chromium.launch();const g=await b.newPage({viewport:{width:+w,height:+h},deviceScaleFactor:+s});
g.on('requestfailed',r=>console.log('MISSING',r.url()));
await g.goto('file://'+path.resolve(p)+q);await g.evaluate(()=>document.fonts.ready);await g.screenshot({path:o,type:o.endsWith('jpg')?'jpeg':'png',...(o.endsWith('jpg')?{quality:92}:{})});await b.close()})()
