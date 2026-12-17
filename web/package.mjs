import {readFileSync as read, writeFileSync as write, copyFileSync as copy, cpSync, mkdirSync, rmSync} from 'node:fs';
import {gzipSync} from 'node:zlib';
import {createHash} from 'node:crypto';
import {fileURLToPath} from 'node:url';
process.chdir(fileURLToPath(new URL('..', import.meta.url)));
const src = '.build/export/';
const out = 'web/dist/';
const config = JSON.parse(read(src+'game.html','utf8').match(/const GODOT_CONFIG = (.+);/)[1]);
const manifest = {};
const partSize = 8 * 1024 * 1024;
rmSync(out,{recursive:true,force:true});
mkdirSync(out+'parts',{recursive:true});
cpSync('web/public',out,{recursive:true});
for (const name of ['game.pck','game.wasm']) {
  const packed = gzipSync(read(src+name), {level: 9});
  const parts = [];
  for (let i=0; i<packed.length; i+=partSize) {
    const data = packed.subarray(i,i+partSize);
    const url = 'parts/'+createHash('sha256').update(data).digest('hex').slice(0,20)+'.bin';
    write(out+url,data);
    parts.push(url);
  }
  manifest[name] = {parts,bytes:packed.length};
}
const bootstrap = 'window.release='+JSON.stringify({config,manifest})+';\n';
write(out+'release.js',bootstrap);
// Only Godot's loader sees the chunk-aware fetch. Leave all other page requests alone.
write(out+'game.js','(function(fetch){\n'+read(src+'game.js','utf8')+'\n})(window.fetchGame);');
for (const file of ['game.audio.worklet.js','game.audio.position.worklet.js']) copy(src+file,out+file);
copy('godot_project/assets/fonts/OFL.txt',out+'OFL.txt');
copy('godot_project/assets/ui/icon_bp_gem.png',out+'gem.png');
for (const hero of ['return7','gpt','claude','deepseek']) copy('godot_project/assets/characters/'+hero+'_explore8.png',out+hero+'.png');
console.log(manifest);
