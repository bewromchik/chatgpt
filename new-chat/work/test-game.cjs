const fs = require('fs');
const vm = require('vm');
const html = fs.readFileSync('outputs/Oskolki-rassveta-2.html', 'utf8');
let script = html.match(/<script type="module">([\s\S]*?)<\/script>/)[1];
script = script.replace(
  "const renderer = new THREE.WebGLRenderer({antialias:true, powerPreference:'high-performance'});",
  'const renderer = fakeRenderer;'
);
const canvasContext = new Proxy({}, {get: () => () => {}});
function element() {
  return {
    style: {}, classList: {add(){},remove(){},toggle(){}}, children: [],
    appendChild(e){this.children.push(e)}, addEventListener(){}, remove(){}, blur(){},
    getContext(){return canvasContext}
  };
}
const elements = new Map(), storage = new Map();
const document = {
  querySelector(s){if(!elements.has(s))elements.set(s,element());return elements.get(s)},
  querySelectorAll(){return []}, createElement:element, body:element()
};
const fakeRenderer = {
  domElement:element(),shadowMap:{},setPixelRatio(){},setSize(){},
  render(scene,camera){camera.updateMatrixWorld()}
};
const context = {
  document,fakeRenderer,innerWidth:1280,innerHeight:720,devicePixelRatio:1,
  addEventListener(){},requestAnimationFrame(){},setTimeout(){},confirm(){return true},
  location:{reload(){}},window:{},console,
  localStorage:{getItem:k=>storage.get(k)||null,setItem:(k,v)=>storage.set(k,v)}
};
vm.createContext(context);
vm.runInContext(script,context);
vm.runInContext(`
  function assert(test,msg){if(!test)throw Error(msg)}
  startGame(false);
  player.x=elderPos.x;player.z=elderPos.z;interact();
  assert(state.stage===1,'quest start');
  for(let i=0;i<3;i++){
    let e=wardens[i];player.x=e.x;player.z=e.z;
    for(let n=0;n<12&&e.alive;n++){attackCD=0;melee()}
    assert(!e.alive,'warden defeated '+i);
    update(.01);
    assert(state.claimed[i],'seal collected '+i);
  }
  assert(state.stage===2,'gate unlocked');
  player.x=altar.x;player.z=altar.z;interact();
  assert(state.stage===3,'boss activated');
  for(let n=0;n<30&&boss.alive;n++){attackCD=0;melee()}
  assert(state.stage===4&&!boss.alive,'victory');
  paused=false;frame(16);frame(32);
`,context);
console.log('Quest, combat, seals, boss, victory and frame checks passed.');
