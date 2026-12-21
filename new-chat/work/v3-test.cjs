const fs=require('fs'),vm=require('vm');
const html=fs.readFileSync('outputs/Oskolki-rassveta-3.html','utf8');
const scripts=[...html.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m=>m[1]);
if(scripts.length!==3)throw Error('Missing scripts');
const game=scripts[2].replace(
  "new B.Engine(canvas,true,{stencil:true,preserveDrawingBuffer:false,powerPreference:'high-performance'})",
  "new B.NullEngine({renderWidth:1280,renderHeight:720,textureSize:512,deterministicLockstep:false})"
).replace('engine.runRenderLoop(()=>{','fakeLoop(()=>{');
let cb,now=0;
const context2d=new Proxy({}, {get:()=>()=>{}});
function element(){
  return {style:{},classList:{add(){},remove(){},toggle(){}},dataset:{},children:[],
    addEventListener(){},appendChild(o){this.children.push(o)},remove(){},setPointerCapture(){},
    getContext(){return context2d},getBoundingClientRect(){return {left:0,top:0,width:1280,height:720}}}
}
const elements=new Map(),storage=new Map();
const document={body:element(),querySelector(s){if(!elements.has(s))elements.set(s,element());return elements.get(s)},
  querySelectorAll(){return []},createElement:element};
const ctx={document,console,devicePixelRatio:1,innerWidth:1280,innerHeight:720,
  performance:{now:()=>now},navigator:{userAgent:'test'},addEventListener(){},setTimeout(){},
  confirm:()=>true,location:{reload(){}},fakeLoop:f=>cb=f,
  localStorage:{getItem:k=>storage.get(k)||null,setItem:(k,v)=>storage.set(k,v)}};
ctx.window=ctx;ctx.self=ctx;vm.createContext(ctx);
vm.runInContext(scripts[1],ctx,{timeout:30000});
vm.runInContext(game,ctx,{timeout:30000});
vm.runInContext(`
  function check(v,msg){if(!v)throw Error(msg)}
  start(false);player.x=elderPos.x;player.z=elderPos.z;use();check(state.stage===1,'quest');
  for(let i=0;i<3;i++){
    let e=wardens[i];player.x=e.x;player.z=e.z;
    for(let n=0;n<12&&e.alive;n++){attackCD=0;attack()}
    check(!e.alive,'warden '+i);tick(.01);check(state.claimed[i],'seal '+i)
  }
  check(state.stage===2&&state.inventory.length===3,'seals and loot');
  state.equipped.heart='leaf';refreshStats();check(player.max===classes[selected].hp+(player.level-1)*12+25,'equipment');
  player.x=gatePos.x;player.z=gatePos.z;use();check(state.stage===3,'dungeon');
  player.x=runePos[0].x;player.z=runePos[0].z;use();check(state.runeStep===0,'wrong rune');
  for(let i of runeOrder){player.x=runePos[i].x;player.z=runePos[i].z;use()}
  check(state.stage===4&&state.unlocked,'runes');
  player.parry=.3;hitPlayer(boss,25);check(boss.stun>0,'parry');
  player.x=boss.x;player.z=boss.z;
  for(let n=0;n<30&&boss.alive;n++){attackCD=0;attack()}
  check(state.stage===5&&!boss.alive,'victory');
  closeModal();player.x=0;player.z=-59;use();check(player.z===-32,'exit');
  player.x=gatePos.x;player.z=gatePos.z;use();check(player.z===-61,'reentry');
`,ctx,{timeout:30000});
now=16;cb();now=32;cb();
if(!storage.has('echo-depths-v3'))throw Error('save missing');
console.log('PASS: combat, loot, equipment, dungeon, puzzle, parry, boss, victory, reentry, save, render.');
