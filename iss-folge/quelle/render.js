const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
(async()=>{
  const mode=process.argv[2];
  const tm=JSON.parse(fs.readFileSync(path.join(__dirname,'timings.json')));
  const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
  const p=await b.newPage({viewport:{width:720,height:1280},deviceScaleFactor:1.5});
  p.on('pageerror',e=>console.log('ERR',e.message));
  await p.goto('file://'+path.join(__dirname,'scene.html'));
  await p.evaluate(()=>document.fonts.ready);
  const info=await p.evaluate(tm=>setup(tm),tm);
  fs.writeFileSync(path.join(__dirname,'info.json'),JSON.stringify(info));
  if(mode==='test'){
    const fr=process.argv.slice(3).map(Number);let n=0;
    for(let i=0;i<info.starts.length;i++)for(const f of fr){
      const end=i+1<info.starts.length?info.starts[i+1]:info.total;
      await p.evaluate(t=>render(t),info.starts[i]+(end-info.starts[i])*f);
      await p.screenshot({path:path.join(__dirname,`test10/t${String(n++).padStart(2,'0')}.jpg`),type:'jpeg',quality:70});}
  }else{
    const from=+process.argv[3],to=+process.argv[4];
    for(let f=from;f<to;f++){await p.evaluate(t=>render(t),f/30);
      await p.screenshot({path:path.join(__dirname,`frames6/f${String(f).padStart(5,'0')}.jpg`),type:'jpeg',quality:93});}
  }
  console.log(JSON.stringify(info));await b.close();
})();
