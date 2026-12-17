const $ = id => document.getElementById(id);
const {config,manifest} = window.release;
const total = Object.values(manifest).reduce((sum,x)=>sum+x.bytes,0);
$('size').textContent = Math.ceil(total/1e6);
let started = false;
let ready = false;
let timeout;
let received = 0;
window.fetchGame = async function(file, options) {
  const pack = manifest[file];
  if (!pack) return fetch(file,options);
  const buffers = await Promise.all(pack.parts.map(async url=>{
    const response=await fetch(url);
    if (!response.ok) throw new Error('无法下载游戏资源');
    const data = [];
    for (const reader=response.body.getReader();;) {
      const {done,value}=await reader.read();
      if (done) break;
      data.push(value);
      received += value.byteLength;
      const ratio = Math.min(1,received/total);
      $('bar').value=ratio * 0.7;
      $('status').textContent=ratio===1?'正在启动游戏…':'正在下载游戏  '+Math.floor(ratio*100)+'%';
    }
    return new Blob(data);
  }));
  const stream = new Blob(buffers).stream().pipeThrough(new DecompressionStream('gzip'));
  const binary = await new Response(stream).arrayBuffer();
  if (binary.byteLength !== config.fileSizes[file]) throw new Error('游戏资源不完整');
  return new Response(binary,{headers:{'Content-Type':file.endsWith('.wasm')?'application/wasm':'application/octet-stream'}});
};
const stages = {
  field:'荧光林道', boss:'苍林鹿神', training:'野怪演练', wild:'林间空地',
  snow_trail:'初雪林道', snow_town:'白炉镇', snow_chapel:'白烛教堂',
  snow_boss:'寒月祭坛', snow_wild:'雪松林', town:'森荫镇'
};
window.prepareStage = (key,index,totalStages,optional) => {
  if (ready || !$('retry').hidden) return;
  if (window.skipWinter && optional) return;
  if (window.skipWinter) {
    totalStages = 5;
    if (key==='town') index = 4;
  }
  $('bar').value = 0.7 + 0.3 * index / totalStages;
  $('status').textContent = key==='town' ? '正在进入森荫镇…' :
    '正在准备'+stages[key]+'  ·  '+(index+1)+' / '+totalStages;
  $('skip').hidden = key==='town' || Boolean(window.skipWinter);
};
$('skip').onclick=()=>{
  window.skipWinter = true;
  $('skip').hidden = true;
  $('skip').blur();
};
window.whisperwoodReady = () => {
  clearTimeout(timeout);
  ready=true;
  document.body.classList.add('playing');
  $('game').focus();
};
function failed(error) {
  if (ready) return;
  clearTimeout(timeout);
  console.error(error);
  $('skip').hidden=true;
  $('bar').hidden=true;
  $('status').textContent='加载失败，请检查网络并使用支持 WebGL 2 的新版浏览器。';
  $('retry').hidden=false;
}
async function play() {
  if (started || $('info').open) return;
  started=true;
  $('intro').hidden=true;
  $('loading').hidden=false;
  $('skip').hidden=false;
  timeout=setTimeout(()=>failed(new Error('Timeout')),180000);
  try {
    if (!window.DecompressionStream) throw new Error('DecompressionStream');
    await new Promise((resolve,reject)=>{
      const script=document.createElement('script');
      script.src='game.js';
      script.onload=resolve;
      script.onerror=reject;
      document.head.append(script);
    });
    const missing=Engine.getMissingFeatures({threads:false});
    if (missing.length) throw new Error(missing.join(', '));
    const engine=new Engine({...config,canvas:$('game'),onExit:()=>location.reload()});
    await engine.startGame();
  } catch(error) { failed(error); }
}
function fullscreen(){
  if(document.fullscreenElement) document.exitFullscreen();
  else document.documentElement.requestFullscreen().catch(()=>{});
}
$('start').onclick=play;
$('guide').onclick=()=>$('info').showModal();
$('retry').onclick=()=>location.reload();
$('full').onclick=fullscreen;
if (!document.fullscreenEnabled) $('full').hidden=true;
document.addEventListener('keydown',e=>{
  if (e.key==='Enter' && !started && document.activeElement===document.body) play();
  if (e.code==='KeyF' && !e.ctrlKey && !e.altKey && !e.metaKey && !e.repeat && document.fullscreenEnabled) fullscreen();
},true);
