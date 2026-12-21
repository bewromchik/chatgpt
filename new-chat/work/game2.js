// Осколки рассвета — game logic
const $ = s => document.querySelector(s);
const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(52, innerWidth / innerHeight, .1, 180);
const renderer = new THREE.WebGLRenderer({antialias:true, powerPreference:'high-performance'});
renderer.setPixelRatio(Math.min(devicePixelRatio, 1.65));
renderer.setSize(innerWidth, innerHeight);
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.15;
$('#viewport').appendChild(renderer.domElement);
scene.fog = new THREE.FogExp2(0xf5cda9, .0075);
const sky = new THREE.Mesh(new THREE.SphereGeometry(130,32,20),new THREE.ShaderMaterial({
  side:THREE.BackSide, uniforms:{}, vertexShader:`varying vec3 v; void main(){v=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}`,
  fragmentShader:`varying vec3 v; void main(){float h=normalize(v).y;vec3 horizon=vec3(.91,.67,.46);vec3 zenith=vec3(.17,.48,.65);vec3 c=mix(horizon,zenith,smoothstep(-.02,.68,h));gl_FragColor=vec4(c,1.);
  #include <tonemapping_fragment>
  #include <colorspace_fragment>
  }`
}));
scene.add(sky);
scene.add(new THREE.HemisphereLight(0xffe6ca,0x829cc4,1.7));
const sun = new THREE.DirectionalLight(0xffe1ad,2.8);
sun.position.set(-25,48,20); sun.castShadow=true;
sun.shadow.mapSize.set(2048,2048);
Object.assign(sun.shadow.camera,{left:-52,right:52,top:52,bottom:-52,near:1,far:130});
sun.shadow.bias=-.00035; sun.shadow.normalBias=.035; scene.add(sun,sun.target);
const cube = new THREE.BoxGeometry(1,1,1);
const mats = new Map(), batches = new Map();
function material(color,em=0){let key=color+':'+em;if(!mats.has(key))mats.set(key,new THREE.MeshStandardMaterial({color,roughness:.82,metalness:.04,emissive:color,emissiveIntensity:em}));return mats.get(key)}
function block(parent,x,y,z,a,b,c,color,em=0){let o=new THREE.Mesh(cube,material(color,em));o.position.set(x,y,z);o.scale.set(a,b,c);o.castShadow=true;o.receiveShadow=true;parent.add(o);return o}
function group(parent=scene){let g=new THREE.Group();parent.add(g);return g}
function staticBox(x,y,z,a,b,c,color,kind='detail'){if(!batches.has(kind))batches.set(kind,[]);batches.get(kind).push([x,y,z,a,b,c,color])}
let seed=72419;
function random(){seed=(seed*1664525+1013904223)>>>0;return seed/4294967296}
function pick(a){return a[Math.floor(random()*a.length)]}
const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
const distance=(a,b)=>Math.hypot(a.x-b.x,a.z-b.z);
const grass=[0x86b66b,0x91bc74,0x83b16b,0x8db96e], soil=[0xa88365,0x99765d], stone=[0x677e89,0x748b93,0x82979b];
const camps=[{x:-26,z:1,name:'Тихая роща',color:0x65e5aa},{x:25,z:-5,name:'Янтарные кузни',color:0xffae5b},{x:-12,z:-24,name:'Зеркальное плато',color:0x9b9fff}];
const village={x:0,z:24}, altar={x:0,z:-36}, elderPos={x:-3,z:20};
function radius(x,z){return Math.hypot(x/1.05,z/.98)}
function inside(x,z){return radius(x,z)<48+2*Math.sin(x*.31)*Math.cos(z*.27)}
function rawHeight(x,z){
  let r=radius(x,z);
  let h=1.1*Math.sin(x*.17)*Math.cos(z*.14)+.8*Math.sin(z*.19+x*.08);
  if(z < -17)h+=Math.min(3,(-z-17)*.19);
  if(Math.abs(x)<12&&z>12)h=0;
  for(let p of camps)if(Math.hypot(x-p.x,z-p.z)<7)h=p===camps[2]?3.25:0;
  return Math.round(h/.65)*.65 - Math.max(0,Math.floor((r-44)/2))*.65;
}
const tile=2;
function ground(x,z){return rawHeight(Math.round(x/tile)*tile,Math.round(z/tile)*tile)}
const roads=(x,z)=>Math.abs(x)<2.7&&z>-39&&z<34 || Math.abs(z-17)<2.2&&Math.abs(x)<13 || Math.abs(z-(x<0?8:4))<2.1&&Math.abs(x)<27;
const colliders=[];
function collider(x,z,a,c){colliders.push({x,z,a,c})}
for(let x=-52;x<=52;x+=tile)for(let z=-52;z<=52;z+=tile){
  if(!inside(x,z))continue;
  let y=rawHeight(x,z), road=roads(x,z);
  staticBox(x,y-.23,z,1.994,.46,1.994,road?pick([0xd7b583,0xd2ad7c,0xddbd8b]):pick(grass),'ground');
  staticBox(x,y-2.25,z,2,3.6,2,pick(soil),'cliff');
  staticBox(x,y-7-random()*1.5,z,1.99,6+random()*3,1.99,pick(stone),'cliff');
  if(road&&random()<.18)staticBox(x+(random()-.5),y+.015,z+(random()-.5),.45,.035,.32,0xc3a17a);
}
function tree(x,z){
  let y=ground(x,z), c=pick([0x4c9a67,0x58ab70,0x65ac6b,0x38936d]);
  staticBox(x,y+1,z,.65,2,.65,0x79563e);
  staticBox(x,y+2.35,z,2.65,1.55,2.65,c);
  staticBox(x,y+3.45,z,2.05,1,2.05,c);
  staticBox(x-.13,y+4.1,z,1.15,.5,1.2,0x80be79);
  collider(x,z,.55,.55);
}
function cottage(x,z){
  let y=ground(x,z);
  staticBox(x,y+.12,z,6.1,.35,5.4,0x9d8a73);
  staticBox(x,y+1.6,z,5.5,2.8,4.7,0xf0cd91);
  for(let dx of [-2.6,2.6])for(let dz of [-2.2,2.2])staticBox(x+dx,y+1.6,z+dz,.26,3,.26,0x80563c);
  staticBox(x,y+1.05,z+2.38,1.2,2,.16,0x78513a);
  staticBox(x+.4,y+1.05,z+2.5,.15,.15,.12,0xffce73);
  for(let dx of [-1.8,1.8]){
    staticBox(x+dx,y+1.85,z+2.4,1.05,1.05,.14,0x77583e);
    staticBox(x+dx,y+1.85,z+2.5,.83,.83,.1,0x81d0d5);
    staticBox(x+dx,y+1.85,z+2.57,.09,.85,.05,0xf2c986);
  }
  for(let j=0;j<5;j++)staticBox(x,y+3.05+j*.38,z,6.15-j*.98,.43,5.3,pick([0xb85c47,0xc56b4d,0xc66a4b]));
  staticBox(x+1.7,y+3.9,z-1.3,.65,1.7,.65,0x8e7463);
  collider(x,z,3.1,2.8);
}
for(let p of [[-10,23],[10,23],[-10,11],[10,10]])cottage(...p);
for(let i=0;i<520;i++){
  let x=Math.round((random()*88-44)*2)/2,z=Math.round((random()*88-44)*2)/2;
  if(!inside(x,z)||roads(x,z)||Math.abs(x)<16&&z>6||Math.hypot(x+20,z-23)<7||camps.some(p=>distance({x,z},p)<9)||distance({x,z},altar)<10||colliders.some(p=>Math.hypot(x-p.x,z-p.z)<4))continue;
  tree(x,z);
}
for(let i=0;i<1700;i++){
  let x=random()*90-45,z=random()*90-45;
  if(!inside(x,z)||roads(x,z)||colliders.some(p=>Math.abs(x-p.x)<p.a&&Math.abs(z-p.z)<p.c))continue;
  let y=ground(x,z);
  staticBox(x,y+.12,z,.15,.25,.16,0x6da85c);
  if(random()<.53)staticBox(x,y+.27,z,.23,.17,.23,pick([0xffdc83,0xf3a4b7,0xb6a5ed,0xeee7c1]));
}
// Ruined shrines at each camp and the northern gate.
function ruin(x,z,large=false){
  let y=ground(x,z), w=large?5:3, h=large?7:4;
  for(let dx of [-w,w]){
    staticBox(x+dx,y+.25,z,2.2,.5,2.2,0x647783);
    for(let j=0;j<h;j++)staticBox(x+dx,y+.8+j*.9,z,1.45,.86,1.65,pick(stone));
    collider(x+dx,z,.85,1);
  }
  for(let j=0;j<=w*2;j++)staticBox(x-w+j,y+h*.9+.55,z,1.05,1.1,1.7,pick(stone));
  for(let i=0;i<12;i++){
    let dx=(random()-.5)*w*3,dz=(random()-.5)*5;
    if(Math.abs(dx)<w-1)continue;
    staticBox(x+dx,y+.25,z+dz,.65,.5,.75,pick(stone));
  }
}
for(let p of camps)ruin(p.x,p.z-3);
ruin(0,-39,true);
function lantern(x,z){
  let y=ground(x,z);
  staticBox(x,y+.8,z,.18,1.6,.18,0x745343);
  staticBox(x,y+1.65,z,.55,.65,.55,0xffcf78,'lamp');
  staticBox(x,y+2,z,.72,.16,.72,0x795946);
}
for(let z=-30;z<=29;z+=10){lantern(-3.7,z);lantern(3.7,z)}
// Village mill and sanctuary markers.
let mx=-20,mz=23,my=ground(mx,mz);
staticBox(mx,my+.24,mz,6.6,.48,6.4,0x8c8170);
for(let j=0;j<6;j++){
  let w=5.7-j*.42;
  staticBox(mx,my+.85+j*.92,mz,w,.94,w,j%2?0xe5c188:0xeacb95);
}
for(let j=0;j<4;j++)staticBox(mx,my+6.05+j*.38,mz,4.7-j*1.1,.42,4.7-j*1.1,0xb85e49);
staticBox(mx,my+1.05,mz+2.9,1.3,2,.15,0x78513a);
staticBox(mx,my+3.1,mz+2.55,1.15,1.15,.18,0x7bbec5);
collider(mx,mz,3.4,3.4);
for(let p of camps){
  for(let j=0;j<8;j++){
    let a=j*Math.PI/4,x=p.x+Math.cos(a)*5.2,z=p.z+Math.sin(a)*5.2;
    staticBox(x,ground(x,z)+.12,z,.85,.24,.85,0x748588);
    if(j%2===0){
      staticBox(x,ground(x,z)+.65,z,.42,1.1,.42,0x748588);
      staticBox(x,ground(x,z)+1.2,z,.36,.38,.36,p.color,'lamp');
    }
  }
}
for(let [kind,items] of batches){
  let m=new THREE.MeshStandardMaterial({roughness:.88,emissive:kind==='lamp'?0xffa442:0x000000,emissiveIntensity:kind==='lamp'?1.5:0});
  let mesh=new THREE.InstancedMesh(cube,m,items.length), o=new THREE.Object3D(), col=new THREE.Color();
  items.forEach(([x,y,z,a,b,c,color],i)=>{o.position.set(x,y,z);o.scale.set(a,b,c);o.updateMatrix();mesh.setMatrixAt(i,o.matrix);mesh.setColorAt(i,col.setHex(color))});
  mesh.receiveShadow=true;mesh.castShadow=kind==='detail'||kind==='lamp';scene.add(mesh);
}
const water = new THREE.Mesh(new THREE.PlaneGeometry(350,350),new THREE.MeshStandardMaterial({color:0x48a6b0,roughness:.38,metalness:.17}));
water.rotation.x=-Math.PI/2;water.position.y=-12;water.receiveShadow=true;scene.add(water);
const glints=group();
for(let i=0;i<150;i++){
  let x=(random()-.5)*180,z=(random()-.5)*180;
  if(radius(x,z)<49)continue;
  let b=block(glints,x,-11.96,z,1+random()*3,.025,.13,0x83c9cb);b.castShadow=false;
}
const millRotor=group();
millRotor.position.set(mx,my+4.25,mz+3.05);
block(millRotor,0,0,.15,.65,.65,.55,0x83573d);
for(let j=0;j<4;j++){
  let arm=group(millRotor);arm.rotation.z=j*Math.PI/2;
  block(arm,0,1.85,0,.18,3.5,.18,0x81573d);
  block(arm,.44,2.25,0,.75,2.35,.13,0xe9d9a8);
  for(let k=0;k<4;k++)block(arm,.44,1.25+k*.64,.09,.83,.09,.09,0x8e6949);
}
const clouds=group();
for(let i=0;i<36;i++){
  let a=random()*Math.PI*2,r=59+random()*35,x=Math.cos(a)*r,z=Math.sin(a)*r,y=6+random()*19;
  for(let j=0;j<3;j++){let b=block(clouds,x+j*2,y+(j===1?1:0),z,4+random()*3,1.5+random()*1.5,3+random()*3,0xffe5c7);b.castShadow=false}
}
function makeHero(npc=false){
  let root=group(), body=group(root), skin=0xf0b58a, hair=npc?0xe5d9fa:0x443447, coat=npc?0x7955a8:0x2789ae;
  let legs=[],arms=[];
  for(let side of [-1,1]){
    let l=group(body);l.position.set(side*.24,.8,0);legs.push(l);
    block(l,0,-.32,0,.37,.67,.42,0x354362);
    block(l,0,-.67,.08,.42,.25,.6,0x514050);
  }
  block(body,0,1.14,0,.96,.78,.55,coat);
  block(body,0,.86,0,1,.13,.58,0xffcb71);
  block(body,0,1.51,0,1.03,.22,.62,npc?0xe4b5e9:0xffb84f);
  let cape=group(body);cape.position.set(0,1.49,-.29);
  block(cape,0,-.47,-.05,.85,.98,.12,npc?0x5d4289:0xe7983e);
  for(let side of [-1,1]){
    let a=group(body);a.position.set(side*.62,1.43,0);arms.push(a);
    block(a,0,-.31,0,.32,.64,.46,coat);
    block(a,0,-.68,0,.3,.22,.36,skin);
    if(side===1&&!npc)block(a,0,-.55,.02,.37,.24,.46,0x8fece0,.35);
  }
  let head=group(body);head.position.y=1.94;
  block(head,0,0,0,.84,.75,.78,skin);
  block(head,0,.35,-.03,.91,.26,.85,hair);
  block(head,0,.08,-.37,.86,.54,.17,hair);
  for(let side of [-1,1]){
    block(head,side*.19,.01,.399,.12,.17,.035,0x27354d);
    block(head,side*.38,.21,-.13,.14,.28,.49,hair);
  }
  block(head,0,-.2,.399,.18,.045,.025,0xae6d58);
  block(head,-.19,.47,-.08,.38,.09,.64,hair);
  block(cape,0,-.4,-.123,.24,.24,.035,0xffdb8a,.15).rotation.z=Math.PI/4;
  return {root,body,legs,arms,cape,head};
}
const hero=makeHero(), elder=makeHero(true);
elder.root.position.set(elderPos.x,ground(elderPos.x,elderPos.z),elderPos.z);
elder.root.rotation.y=.35;
function disc(radius,color,opacity){
  let o=new THREE.Mesh(new THREE.CircleGeometry(radius,48),new THREE.MeshBasicMaterial({color,transparent:true,opacity,depthWrite:false,side:THREE.DoubleSide}));
  o.rotation.x=-Math.PI/2;scene.add(o);return o;
}
function ring(radius,color){
  let o=new THREE.Mesh(new THREE.RingGeometry(radius-.08,radius,48),new THREE.MeshBasicMaterial({color,transparent:true,opacity:1,depthWrite:false,side:THREE.DoubleSide}));
  o.rotation.x=-Math.PI/2;scene.add(o);return o;
}
let heroShadow=disc(.67,0x233d48,.22);
function guardian(p,boss=false){
  let root=group(), body=group(root), limbs=[], col=boss?0x624b87:0x725d99, trim=boss?0xffae6c:p.color;
  for(let side of [-1,1]){
    block(body,side*.37,.38,0,.52,.76,.64,0x4a4666);
    let a=group(body);a.position.set(side*.84,1.55,0);limbs.push(a);
    block(a,0,-.43,0,.48,.95,.58,col);
    block(a,0,-.91,0,.52,.36,.62,0x4f426c);
  }
  block(body,0,1.22,0,1.3,1.05,.78,col);
  block(body,0,1.35,.405,.42,.42,.09,trim,1.1);
  block(body,0,1.98,0,1,.68,.85,col);
  block(body,0,2.32,0,1.12,.18,.95,0x4b426e);
  for(let side of [-1,1])block(body,side*.24,2.03,.435,.18,.16,.08,trim,1.5);
  if(boss)for(let side of [-1,1])block(body,side*.43,2.57,0,.18,.48,.32,trim,.4);
  let scale=boss?1.75:1.28;root.scale.setScalar(scale);
  let shadow=disc(boss?1.65:1.03,0x23334a,.22);
  return {root,body,limbs,shadow,x:p.x,z:p.z,homeX:p.x,homeZ:p.z,hp:boss?300:90,max:boss?300:90,boss,wind:0,recover:1.2,attackX:0,attackZ:0,attackR:0,dir:0,tele:null,phase:0,alive:true};
}
let wardens=camps.map(p=>guardian(p)), boss=guardian(altar,true);
boss.root.visible=false;boss.shadow.visible=false;
const gate=group();
gate.position.set(0,ground(0,-39),-39);
let portal=new THREE.Mesh(new THREE.PlaneGeometry(7.5,6.6),new THREE.MeshBasicMaterial({color:0x55dedf,transparent:true,opacity:.22,side:THREE.DoubleSide,depthWrite:false}));
portal.position.set(0,3.8,.15);gate.add(portal);
let halo=new THREE.Mesh(new THREE.TorusGeometry(2.7,.075,6,40),material(0x9bfff1,2));
halo.position.set(0,3.8,.25);gate.add(halo);
const seals=camps.map(p=>{
  let g=group();let y=ground(p.x,p.z);
  let crystal=new THREE.Mesh(new THREE.OctahedronGeometry(.48),material(p.color,1.2));
  g.add(crystal);g.position.set(p.x,y+3.9,p.z-3);return {g,crystal};
});
let drops=[];
function dropSeal(i){
  let e=wardens[i],g=group(),c=new THREE.Mesh(new THREE.OctahedronGeometry(.4),material(camps[i].color,1.8));
  g.add(c);let r=ring(1.05,camps[i].color);r.position.set(e.x,ground(e.x,e.z)+.06,e.z);
  drops.push({x:e.x,z:e.z,i,g,r});
}
const effects=[];
function sparkle(x,y,z,color,n=12){
  for(let i=0;i<n;i++){
    let o=new THREE.Mesh(cube,new THREE.MeshBasicMaterial({color,transparent:true}));
    let s=.07+random()*.13;o.scale.setScalar(s);o.position.set(x,y,z);scene.add(o);
    effects.push({o,v:new THREE.Vector3((random()-.5)*5,random()*4,(random()-.5)*5),life:.55+random()*.55,max:1.1,kind:'spark'});
  }
}
function floatText(x,y,z,txt,kind){
  let p=new THREE.Vector3(x,y,z).project(camera);
  if(p.z>1||p.z< -1)return;
  let el=document.createElement('div');
  el.className='float-text '+kind;el.textContent=txt;
  el.style.left=(p.x*.5+.5)*innerWidth+'px';el.style.top=(-p.y*.5+.5)*innerHeight+'px';
  document.body.appendChild(el);
  el.addEventListener('animationend',()=>el.remove(),{once:true});
  setTimeout(()=>el.remove(),1100);
}
function pulse(x,y,z,r,color,life=.4){
  let o=ring(r,color);o.position.set(x,y,z);
  effects.push({o,life,max:life,kind:'ring'});
}
function showTele(e){
  if(e.tele){scene.remove(e.tele);e.tele.geometry.dispose();e.tele.material.dispose()}
  e.tele=disc(e.attackR,0xff665f,.28);
  e.tele.position.set(e.attackX,ground(e.attackX,e.attackZ)+.075,e.attackZ);
}
function clearTele(e){if(e.tele){scene.remove(e.tele);e.tele.geometry.dispose();e.tele.material.dispose();e.tele=null}}
let player={x:0,z:27,y:0,dir:Math.PI,hp:100,max:100,stamina:100,energy:0,level:1,xp:0,coins:0,potions:3,jump:0,vy:0,inv:0,dash:0,dashX:0,dashZ:0};
let state={stage:0,found:[false,false,false],claimed:[false,false,false],started:false,muted:false};
let keys={}, yaw=0, pitch=.48, zoom=12, clock=0, previous=0, attackCD=0, magicCD=0, ultCD=0, swing=0, paused=false, cameraReady=false;
let audio=null;
function sound(freq=440,duration=.12,type='sine',volume=.035){
  if(state.muted)return;
  try{
    audio ||= new (window.AudioContext||window.webkitAudioContext)();
    if(audio.state==='suspended')audio.resume();
    let o=audio.createOscillator(),g=audio.createGain(),t=audio.currentTime;
    o.type=type;o.frequency.setValueAtTime(freq,t);o.frequency.exponentialRampToValueAtTime(freq*.78,t+duration);
    g.gain.setValueAtTime(volume,t);g.gain.exponentialRampToValueAtTime(.001,t+duration);
    o.connect(g);g.connect(audio.destination);o.start(t);o.stop(t+duration);
  }catch{}
}
let toastEnd=0, dialogueEnd=0;
function toast(s){$('#toast').textContent=s;$('#toast').classList.add('visible');toastEnd=clock+3.2}
function dialogue(name,s){$('#speaker').textContent=name;$('#dialogueText').textContent=s;$('#dialogue').classList.add('visible');dialogueEnd=clock+8}
function save(){
  if(!state.started)return;
  try{localStorage.setItem('dawn-rpg-v2',JSON.stringify({stage:state.stage,found:state.found,claimed:state.claimed,level:player.level,xp:player.xp,coins:player.coins,potions:player.potions,bossHP:boss.hp}))}catch{}
}
function quest(){
  let title,desc;
  if(state.stage===0){title='Зов хранительницы';desc='Поговорите с Лирой на площади.'}
  else if(state.stage===1){title='Три печати · '+state.found.filter(Boolean).length+'/3';desc='Победите хранителей в отмеченных святилищах и заберите печати.'}
  else if(state.stage===2){title='Северные врата';desc='Активируйте врата на северном плато.'}
  else if(state.stage===3){title='Сердце бури';desc='Победите Стража Бездны у врат.'}
  else{title='Рассвет возвращён';desc='Долина спасена. Можно исследовать мир.'}
  $('#questTitle').textContent=title;$('#questText').textContent=desc;
  $('#bossHud').classList.toggle('visible',state.stage===3);
}
function interact(){
  if(!state.started||paused)return;
  if(distance(player,elderPos)<3.2){
    if(state.stage===0){state.stage=1;dialogue('Лира','Три печати удерживают бурю. Хранители обезумели. Возьми их печати и открой северные врата.');sound(660,.25);quest();save()}
    else dialogue('Лира',state.stage===4?'Ты вернул свет нашей долине. Спасибо, путник.':'Следи за красными кругами. Уклоняйся рывком и береги силы.');
    return;
  }
  if(state.stage===2&&distance(player,altar)<5){
    state.stage=3;boss.alive=true;boss.root.visible=true;boss.shadow.visible=true;
    dialogue('Голос врат','Ты собрал печати. Теперь выдержи последний бой.');sound(240,.4,'triangle');quest();save();return;
  }
}
function blocked(x,z){
  if(!inside(x,z)||radius(x,z)>46)return true;
  if(Math.abs(ground(x,z)-ground(player.x,player.z))>1.3)return true;
  return colliders.some(p=>Math.abs(x-p.x)<p.a+.28&&Math.abs(z-p.z)<p.c+.28);
}
function movePlayer(dx,dz){
  if(!blocked(player.x+dx,player.z))player.x+=dx;
  if(!blocked(player.x,player.z+dz))player.z+=dz;
}
function activeEnemies(){
  return state.stage===1?wardens.filter(e=>e.alive):state.stage===3&&boss.alive?[boss]:[];
}
function damage(e,n){
  if(!e.alive)return;
  e.hp=Math.max(0,e.hp-n);player.energy=clamp(player.energy+9,0,100);
  sparkle(e.x,ground(e.x,e.z)+1.4,e.z,0x8fffee,5);
  floatText(e.x,ground(e.x,e.z)+(e.boss?5:3.4),e.z,'−'+Math.round(n),'hit');
  if(e.hp<=0){
    e.alive=false;e.root.visible=false;e.shadow.visible=false;clearTele(e);
    sparkle(e.x,ground(e.x,e.z)+1,e.z,0xffcf78,26);
    player.coins+=e.boss?100:25;gainXP(e.boss?150:60);
    if(e.boss){state.stage=4;quest();save();sound(880,.6,'triangle');showVictory()}
    else{let i=wardens.indexOf(e);state.found[i]=true;dropSeal(i);toast('Хранитель повержен · заберите печать');save()}
  }
}
function gainXP(n){
  player.xp+=n;
  while(player.xp>=player.level*70){
    player.xp-=player.level*70;player.level++;player.max+=15;player.hp=player.max;
    toast('Новый уровень · '+player.level);sound(820,.3,'triangle');
  }
}
function melee(){
  if(!state.started||paused||attackCD>0)return;
  attackCD=.46;swing=.32;sound(330,.12,'triangle');
  let nearest=activeEnemies().filter(e=>distance(player,e)<3.2).sort((a,b)=>distance(player,a)-distance(player,b))[0];
  if(nearest&&distance(player,nearest)>.15)player.dir=Math.atan2(nearest.x-player.x,nearest.z-player.z);
  let fx=Math.sin(player.dir),fz=Math.cos(player.dir);
  pulse(player.x,ground(player.x,player.z)+.2,player.z,2.1,0x8ffff0,.25);
  let hits=activeEnemies().filter(e=>{
    let d=distance(player,e);return d<3.2&&(d<.8||((e.x-player.x)*fx+(e.z-player.z)*fz)/d>-.2);
  });
  for(let e of hits)damage(e,18+(player.level-1)*3);
}
const bolts=[];
function magic(){
  if(!state.started||paused||magicCD>0)return;
  magicCD=1.05;sound(610,.18);
  let targets=activeEnemies().filter(e=>distance(player,e)<15).sort((a,b)=>distance(player,a)-distance(player,b));
  let target=targets[0],o=new THREE.Mesh(new THREE.OctahedronGeometry(.22),material(0x6dffe4,2));
  let y=ground(player.x,player.z)+1.35;o.position.set(player.x,y,player.z);scene.add(o);
  bolts.push({o,target,dx:Math.sin(player.dir),dz:Math.cos(player.dir),life:1.5});
}
function dash(){
  if(!state.started||paused||player.stamina<28||player.dash>0)return;
  player.stamina-=28;player.dash=.22;player.inv=.42;
  let dx=(keys.d?1:0)-(keys.a?1:0),dz=(keys.w?1:0)-(keys.s?1:0);
  if(!dx&&!dz){player.dashX=Math.sin(player.dir);player.dashZ=Math.cos(player.dir)}
  else{let l=Math.hypot(dx,dz);dx/=l;dz/=l;player.dashX=dx*Math.cos(yaw)-dz*Math.sin(yaw);player.dashZ=-dx*Math.sin(yaw)-dz*Math.cos(yaw)}
  sparkle(player.x,ground(player.x,player.z)+.7,player.z,0x8fffee,8);sound(180,.1,'triangle');
}
function heal(){
  if(!state.started||paused||player.potions<=0||player.hp>=player.max)return;
  player.potions--;player.hp=Math.min(player.max,player.hp+55);sparkle(player.x,ground(player.x,player.z)+1,player.z,0x9cf7a3,18);sound(720,.2);save();toast('Здоровье восстановлено');
}
function ultimate(){
  if(!state.started||paused||player.energy<100||ultCD>0)return;
  player.energy=0;ultCD=2;let y=ground(player.x,player.z);
  pulse(player.x,y+.12,player.z,7,0xffde80,.7);sparkle(player.x,y+1,player.z,0xffd474,32);
  for(let e of activeEnemies())if(distance(player,e)<7)damage(e,55+player.level*3);
  sound(880,.4,'triangle');
}
function hurt(n){
  if(player.inv>0)return;
  player.hp=Math.max(0,player.hp-n);player.inv=.8;
  $('#damageFlash').classList.add('flash');setTimeout(()=>$('#damageFlash').classList.remove('flash'),170);
  sound(120,.18,'triangle');
  if(player.hp===0){
    player.x=village.x;player.z=27;player.hp=player.max;player.stamina=100;player.inv=2.5;
    for(let e of activeEnemies()){clearTele(e);e.wind=0;e.recover=1.5;e.x=e.homeX;e.z=e.homeZ}
    toast('Вы возродились на площади. Печати сохранены.');save();
  }
}
function updateEnemy(e,dt){
  if(!e.alive)return;
  let d=distance(player,e),home=Math.hypot(e.x-e.homeX,e.z-e.homeZ);
  if(e.wind>0){
    e.wind-=dt;
    if(e.tele)e.tele.material.opacity=.2+.32*(1-Math.max(0,e.wind)/(e.phase||1));
    if(e.wind<=0){
      clearTele(e);
      pulse(e.attackX,ground(e.attackX,e.attackZ)+.09,e.attackZ,e.attackR,0xff8068,.35);
      sparkle(e.attackX,ground(e.attackX,e.attackZ)+.3,e.attackZ,0xff8867,10);
      if(Math.hypot(player.x-e.attackX,player.z-e.attackZ)<e.attackR+.35&&player.jump<.55)hurt(e.boss?24:15);
      e.recover=e.boss?1.15:1.35;
    }
    return;
  }
  e.recover=Math.max(0,e.recover-dt);
  if(d<(e.boss?15:11)&&home<15){
    e.dir=Math.atan2(player.x-e.x,player.z-e.z);
    if(d<(e.boss?6.2:3.9)&&e.recover<=0){
      e.attackX=player.x;e.attackZ=player.z;e.attackR=e.boss?(e.hp<150?5.8:4.7):2.35;
      e.wind=e.boss?(e.hp<150?.8:1.25):1.05;e.phase=e.wind;showTele(e);sound(190,.16,'triangle',.022);
    }else if(d<(e.boss?2.5:1.55)&&d>.01){
      let speed=2.2*dt;e.x+=(e.x-player.x)/d*speed;e.z+=(e.z-player.z)/d*speed;
    }else if(d>(e.boss?3.1:2.1)){
      let speed=(e.boss?1.75:2)*dt;
      e.x+=(player.x-e.x)/d*speed;e.z+=(player.z-e.z)/d*speed;
    }
  }else if(home>.3){
    let s=Math.min(home,dt*2);e.x+=(e.homeX-e.x)/home*s;e.z+=(e.homeZ-e.z)/home*s;
    e.dir=Math.atan2(e.homeX-e.x,e.homeZ-e.z);
  }
}
function update(dt){
  attackCD=Math.max(0,attackCD-dt);magicCD=Math.max(0,magicCD-dt);ultCD=Math.max(0,ultCD-dt);swing=Math.max(0,swing-dt);
  player.inv=Math.max(0,player.inv-dt);player.stamina=Math.min(100,player.stamina+dt*19);
  let dx=(keys.d||keys.arrowright?1:0)-(keys.a||keys.arrowleft?1:0);
  let f=(keys.w||keys.arrowup?1:0)-(keys.s||keys.arrowdown?1:0);
  let len=Math.hypot(dx,f),moving=!!len;
  if(len){dx/=len;f/=len}
  let vx=dx*Math.cos(yaw)-f*Math.sin(yaw),vz=-dx*Math.sin(yaw)-f*Math.cos(yaw);
  if(player.dash>0){
    player.dash-=dt;movePlayer(player.dashX*18*dt,player.dashZ*18*dt);
  }else if(moving){
    let speed=5.1;
    if((keys.control||keys.c)&&player.stamina>2){speed=7.6;player.stamina=Math.max(0,player.stamina-27*dt)}
    movePlayer(vx*speed*dt,vz*speed*dt);
    let target=Math.atan2(vx,vz),delta=Math.atan2(Math.sin(target-player.dir),Math.cos(target-player.dir));
    player.dir+=delta*Math.min(1,dt*16);
  }
  if(player.vy||player.jump>0){player.vy-=dt*20;player.jump=Math.max(0,player.jump+player.vy*dt);if(player.jump===0)player.vy=0}
  if(keys.j||mouseAttack)melee();
  let y=ground(player.x,player.z)+player.jump;
  hero.root.position.set(player.x,y,player.z);hero.root.rotation.y=player.dir;
  let gait=moving?Math.sin(clock*12)*.62:0;
  hero.legs[0].rotation.x=gait;hero.legs[1].rotation.x=-gait;
  hero.arms[0].rotation.x=-gait*.55;hero.arms[1].rotation.x=swing>0?-Math.sin(swing/.32*Math.PI)*2.1:gait*.55;
  hero.cape.rotation.x=.12+Math.abs(gait)*.22+Math.sin(clock*3)*.035;
  heroShadow.position.set(player.x,ground(player.x,player.z)+.035,player.z);
  hero.root.visible=player.inv<=0||Math.floor(clock*15)%3!==0;
  for(let e of activeEnemies())updateEnemy(e,dt);
  for(let i=0;i<drops.length;i++){
    let d=drops[i];d.g.position.set(d.x,ground(d.x,d.z)+1.15+Math.sin(clock*3)*.16,d.z);d.g.rotation.y=clock*1.6;
    if(distance(player,d)<1.9){
      state.claimed[d.i]=true;scene.remove(d.g,d.r);d.r.geometry.dispose();d.r.material.dispose();drops.splice(i--,1);
      sparkle(player.x,y+1,player.z,camps[d.i].color,22);sound(790,.25);toast('Печать получена');
      if(state.claimed.every(Boolean)){state.stage=2;dialogue('Лира','Все три печати у тебя. Северные врата ждут.')}
      quest();save();
    }
  }
  for(let i=bolts.length-1;i>=0;i--){
    let b=bolts[i];b.life-=dt;
    if(b.target&&b.target.alive){
      let tx=b.target.x-b.o.position.x,tz=b.target.z-b.o.position.z,l=Math.hypot(tx,tz);
      if(l<.8){damage(b.target,26+player.level*2);b.life=0}
      else{b.dx=tx/l;b.dz=tz/l}
    }
    b.o.position.x+=b.dx*dt*15;b.o.position.z+=b.dz*dt*15;b.o.rotation.y+=dt*8;
    if(b.life<=0){scene.remove(b.o);b.o.geometry.dispose();bolts.splice(i,1)}
  }
}
function animateWorld(dt){
  millRotor.rotation.z=clock*.19;
  for(let e of [...wardens,boss]){
    e.root.visible=e.alive&&(e.boss?state.stage===3:state.stage===1);
    e.shadow.visible=e.root.visible;
    let y=ground(e.x,e.z);e.root.position.set(e.x,y,e.z);e.root.rotation.y=e.dir;
    e.shadow.position.set(e.x,y+.035,e.z);
    let walk=e.wind>0?Math.sin(clock*18)*.14:Math.sin(clock*3)*.045;
    e.limbs[0].rotation.x=walk;e.limbs[1].rotation.x=e.wind>0?-1.4: -walk;
  }
  seals.forEach((s,i)=>{
    s.g.visible=!state.claimed[i];s.crystal.rotation.y=clock*1.5;s.crystal.position.y=Math.sin(clock*2+i)*.15;
    if(state.stage===0)s.g.visible=false;
  });
  portal.opacity=.17+.045*Math.sin(clock*2);halo.rotation.z=clock*.15;
  sky.position.copy(camera.position);clouds.position.x=Math.sin(clock*.035)*3;
  for(let i=effects.length-1;i>=0;i--){
    let e=effects[i];e.life-=dt;
    if(e.life<=0){scene.remove(e.o);if(e.kind==='ring')e.o.geometry.dispose();e.o.material.dispose();effects.splice(i,1);continue}
    if(e.kind==='spark'){e.o.position.addScaledVector(e.v,dt);e.v.y-=dt*7;e.o.material.opacity=clamp(e.life*2,0,1)}
    else{let t=1-e.life/e.max;e.o.scale.set(1+t*.35,1+t*.35,1);e.o.material.opacity=1-t}
  }
}
let mouseAttack=false,dragging=false,dragX=0,dragY=0,touchDrag=false,saveClock=0;
const ray=new THREE.Raycaster(),pointer=new THREE.Vector2(),plane=new THREE.Plane(new THREE.Vector3(0,1,0),0),point=new THREE.Vector3();
function aimAt(x,y){
  pointer.set(x/innerWidth*2-1,-y/innerHeight*2+1);ray.setFromCamera(pointer,camera);
  plane.constant=-ground(player.x,player.z);
  if(ray.ray.intersectPlane(plane,point)&&Math.hypot(point.x-player.x,point.z-player.z)>.4)player.dir=Math.atan2(point.x-player.x,point.z-player.z);
}
renderer.domElement.addEventListener('contextmenu',e=>e.preventDefault());
renderer.domElement.addEventListener('pointerdown',e=>{
  if(!state.started||paused)return;
  if(e.pointerType==='touch'||e.button===2){dragging=true;touchDrag=e.pointerType==='touch';dragX=e.clientX;dragY=e.clientY;renderer.domElement.setPointerCapture(e.pointerId)}
  else if(e.button===0){aimAt(e.clientX,e.clientY);mouseAttack=true;melee()}
});
renderer.domElement.addEventListener('pointermove',e=>{
  if(!dragging)return;
  yaw-=(e.clientX-dragX)*.006;pitch=clamp(pitch+(e.clientY-dragY)*.004,.18,1.05);dragX=e.clientX;dragY=e.clientY;
});
addEventListener('pointerup',()=>{mouseAttack=false;dragging=false});
addEventListener('pointercancel',()=>{mouseAttack=false;dragging=false});
renderer.domElement.addEventListener('wheel',e=>{e.preventDefault();zoom=clamp(zoom+e.deltaY*.012,7,18)},{passive:false});
function togglePause(value){
  if(!state.started)return;
  paused=value;keys={};mouseAttack=false;dragging=false;
  $('#pauseMenu').classList.toggle('visible',paused);$('#pauseButton').blur();
}
function jump(){if(state.started&&!paused&&player.jump===0){player.vy=7.1;player.jump=.02;sound(430,.08)}}
addEventListener('keydown',e=>{
  let k=e.key.toLowerCase();
  if(state.started&&[' ','arrowup','arrowdown','arrowleft','arrowright','control'].includes(k))e.preventDefault();
  if(!state.started)return;
  if(k==='escape'&&!e.repeat){togglePause(!paused);return}
  if(paused)return;
  keys[k]=true;if(e.repeat)return;
  if(k==='e')interact();if(k==='q')magic();if(k==='r')ultimate();if(k==='1')heal();
  if(k==='shift')dash();if(k===' ')jump();if(k==='j')melee();
});
addEventListener('keyup',e=>keys[e.key.toLowerCase()]=false);
addEventListener('blur',()=>{keys={};mouseAttack=false;dragging=false;if(state.started&&!paused&&state.stage!==4)togglePause(true)});
document.querySelectorAll('[data-action]').forEach(b=>{
  let action=b.dataset.action,actions={attack:melee,magic,heal,ultimate,dash,jump,interact};
  b.addEventListener('pointerdown',e=>{
    e.preventDefault();e.stopPropagation();
    if(action.startsWith('move-')){keys[action.slice(5)]=true;b.setPointerCapture(e.pointerId)}
    else actions[action]?.();
  });
  let release=()=>{if(action.startsWith('move-'))keys[action.slice(5)]=false};
  b.addEventListener('pointerup',release);b.addEventListener('pointercancel',release);
});
let snapshot=null;
try{snapshot=JSON.parse(localStorage.getItem('dawn-rpg-v2')||'null')}catch{}
if(!snapshot)$('#continue').hidden=true;
function startGame(resume){
  if(!resume&&snapshot&&!confirm('Начать заново? Текущее сохранение будет заменено.'))return;
  if(resume&&snapshot){
    state.stage=clamp(Number(snapshot.stage)||0,0,4);
    state.found=[0,1,2].map(i=>!!snapshot.found?.[i]);
    state.claimed=[0,1,2].map(i=>!!snapshot.claimed?.[i]);
    player.level=Math.max(1,Number(snapshot.level)||1);player.max=100+(player.level-1)*15;player.hp=player.max;
    player.xp=Math.max(0,Number(snapshot.xp)||0);player.coins=Math.max(0,Number(snapshot.coins)||0);
    player.potions=clamp(Number(snapshot.potions)||0,0,3);
    wardens.forEach((e,i)=>{
      if(state.found[i]||state.claimed[i]){
        e.alive=false;e.hp=0;
        if(!state.claimed[i]&&state.stage===1)dropSeal(i);
      }
    });
    if(state.stage===3){boss.hp=clamp(Number(snapshot.bossHP)||300,1,300);boss.alive=true;player.z=-29}
    if(state.stage===2)player.z=-27;
  }
  state.started=true;paused=false;cameraReady=false;hero.root.rotation.y=player.dir;
  document.body.classList.add('in-game');$('#mainMenu').classList.remove('visible');$('#victory').classList.remove('visible');
  quest();save();sound(580,.25,'triangle');toast('Добро пожаловать в долину');
}
$('#newGame').onclick=()=>startGame(false);
$('#continue').onclick=()=>startGame(true);
$('#pauseButton').onclick=()=>togglePause(true);
$('#resume').onclick=()=>togglePause(false);
$('#returnMenu').onclick=()=>{save();location.reload()};
function toggleSound(){state.muted=!state.muted;document.querySelectorAll('.soundToggle').forEach(b=>b.textContent=state.muted?'Звук: выкл.':'Звук: вкл.');if(!state.muted)sound()}
document.querySelectorAll('.soundToggle').forEach(b=>b.onclick=toggleSound);
function showVictory(){save();paused=true;$('#victory').classList.add('visible')}
$('#keepPlaying').onclick=()=>{paused=false;$('#victory').classList.remove('visible');toast('Исследование долины')};
$('#victoryMenu').onclick=()=>{save();location.reload()};
let markerPool=[];
function marker(txt,x,y,z,cls=''){
  let v=new THREE.Vector3(x,y,z).project(camera);
  if(v.z>1||v.z< -1||Math.abs(v.x)>1.05||Math.abs(v.y)>1.05)return;
  let el=markerPool[markerIndex++];
  if(!el){el=document.createElement('div');$('#markers').appendChild(el);markerPool.push(el)}
  el.className='world-label '+cls;el.textContent=txt;
  el.style.left=(v.x*.5+.5)*innerWidth+'px';el.style.top=(-v.y*.5+.5)*innerHeight+'px';el.style.display='block';
}
let markerIndex=0;
function updateMarkers(){
  markerIndex=0;
  if(state.started&&!paused){
    if(state.stage===0)marker('◆ Лира · '+Math.round(distance(player,elderPos))+' м',elderPos.x,ground(elderPos.x,elderPos.z)+2.9,elderPos.z,'gold');
    if(state.stage===1){
      wardens.forEach((e,i)=>{
        if(!state.found[i])marker('◆ '+camps[i].name+' · '+Math.round(distance(player,camps[i]))+' м',camps[i].x,ground(camps[i].x,camps[i].z)+5,camps[i].z,'gold');
      });
      for(let e of wardens)if(e.alive&&distance(player,e)<18)marker('Хранитель · '+Math.ceil(e.hp)+' / '+e.max,e.x,ground(e.x,e.z)+3.5,e.z,'enemy');
      for(let d of drops)marker('◆ Печать',d.x,ground(d.x,d.z)+2,d.z,'gold');
    }
    if(state.stage===2)marker('◆ Северные врата · '+Math.round(distance(player,altar))+' м',0,ground(0,-39)+8,-39,'gold');
  }
  for(let i=markerIndex;i<markerPool.length;i++)markerPool[i].style.display='none';
}
const mapCanvas=$('#mapCanvas'),mc=mapCanvas.getContext('2d');
let mapClock=0;
function drawMap(){
  let S=mapCanvas.width,k=S/104,X=x=>(x+52)*k,Z=z=>(z+52)*k;
  mc.clearRect(0,0,S,S);mc.save();mc.beginPath();mc.arc(S/2,S/2,S/2,0,Math.PI*2);mc.clip();
  mc.fillStyle='#386d7a';mc.fillRect(0,0,S,S);
  for(let x=-52;x<=52;x+=4)for(let z=-52;z<=52;z+=4)if(inside(x,z)){
    mc.fillStyle=roads(x,z)?'#c2a277':z< -17?'#82978c':'#80a56e';mc.fillRect(X(x-2),Z(z-2),4*k+.5,4*k+.5);
  }
  mc.fillStyle='#82614d';for(let p of [[-10,23],[10,23],[-10,11],[10,10]])mc.fillRect(X(p[0]-3),Z(p[1]-2),6*k,4*k);
  function dot(x,z,c,r){mc.beginPath();mc.arc(X(x),Z(z),r,0,Math.PI*2);mc.fillStyle=c;mc.fill()}
  if(state.stage===0)dot(elderPos.x,elderPos.z,'#ffe094',3.3);
  if(state.stage===1)camps.forEach((p,i)=>{if(!state.claimed[i])dot(wardens[i].x,wardens[i].z,'#ffd57d',3.3)});
  if(state.stage>=2)dot(0,-36,'#ffe094',3.5);
  mc.translate(X(player.x),Z(player.z));mc.rotate(Math.PI-player.dir);
  mc.beginPath();mc.moveTo(0,-6);mc.lineTo(4.5,4.5);mc.lineTo(0,2.4);mc.lineTo(-4.5,4.5);mc.closePath();mc.fillStyle='#fff5d5';mc.strokeStyle='#284855';mc.lineWidth=1.5;mc.fill();mc.stroke();mc.restore();
}
const camTarget=new THREE.Vector3(),desired=new THREE.Vector3(),look=new THREE.Vector3();
function frame(ms){
  requestAnimationFrame(frame);
  let dt=Math.min(.05,(ms-(previous||ms))/1000);previous=ms;clock+=dt;
  if(state.started&&!paused){update(dt);saveClock+=dt;if(saveClock>6){saveClock=0;save()}}
  let py=ground(player.x,player.z)+player.jump;
  if(!state.started){
    hero.root.position.set(player.x,ground(player.x,player.z),player.z);hero.root.rotation.y=0;
    hero.cape.rotation.x=.12+Math.sin(clock*2)*.04;
    heroShadow.position.set(player.x,ground(player.x,player.z)+.035,player.z);
  }
  if(state.started){
    desired.set(player.x+Math.sin(yaw)*Math.cos(pitch)*zoom,py+1.7+Math.sin(pitch)*zoom,player.z+Math.cos(yaw)*Math.cos(pitch)*zoom);
    look.set(player.x-Math.sin(yaw)*1.1,py+1.35,player.z-Math.cos(yaw)*1.1);
  }else{
    desired.set(8+Math.sin(clock*.16)*1.4,ground(0,27)+7.1,39);
    look.set(0,ground(0,27)+1.4,21);
  }
  let a=cameraReady?1-Math.exp(-dt*9):1;camera.position.lerp(desired,a);camTarget.lerp(look,a);camera.lookAt(camTarget);cameraReady=true;
  animateWorld(paused?0:dt);
  if(state.started){
    $('#hpFill').style.width=player.hp/player.max*100+'%';$('#hpValue').textContent=Math.ceil(player.hp)+' / '+player.max;
    $('#staminaFill').style.width=player.stamina+'%';$('#energyFill').style.width=player.energy+'%';
    $('#level').textContent='Ур. '+player.level;$('#xpFill').style.width=player.xp/(player.level*70)*100+'%';
    $('#coins').textContent=player.coins;$('#potions').textContent=player.potions;
    $('#bossFill').style.width=boss.hp/boss.max*100+'%';
    $('#magicCd').textContent=magicCD>0?magicCD.toFixed(1):'Q';
    $('#attackCd').textContent=attackCD>0?'·':'ЛКМ';
    $('#ultSlot').classList.toggle('ready',player.energy>=100);
    let hint=distance(player,elderPos)<3.2?'E · Поговорить с Лирой':state.stage===2&&distance(player,altar)<5?'E · Открыть врата':'';
    $('#context').textContent=hint;$('#context').classList.toggle('visible',!!hint&&!paused);
    if(clock>toastEnd)$('#toast').classList.remove('visible');
    if(clock>dialogueEnd)$('#dialogue').classList.remove('visible');
    mapClock+=dt;if(mapClock>.12){drawMap();mapClock=0}
    updateMarkers();
  }
  renderer.render(scene,camera);
}
addEventListener('resize',()=>{camera.aspect=innerWidth/innerHeight;camera.updateProjectionMatrix();renderer.setSize(innerWidth,innerHeight)});
quest();requestAnimationFrame(frame);
