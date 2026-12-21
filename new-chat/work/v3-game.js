// Echo of the Depths — Babylon.js game
const B=BABYLON, $=s=>document.querySelector(s), canvas=$('#game');
let engine;
try{engine=new B.Engine(canvas,true,{stencil:true,preserveDrawingBuffer:false,powerPreference:'high-performance'})}
catch(e){document.body.innerHTML='<div style="padding:30px">Для игры нужен браузер с WebGL.</div>';throw e}
engine.setHardwareScalingLevel(Math.max(1,devicePixelRatio/1.5));
const scene=new B.Scene(engine);
scene.imageProcessingConfiguration.toneMappingEnabled=true;
scene.imageProcessingConfiguration.toneMappingType=B.ImageProcessingConfiguration.TONEMAPPING_ACES;
scene.imageProcessingConfiguration.exposure=.95;
scene.imageProcessingConfiguration.contrast=1.08;
scene.clearColor=new B.Color4(.62,.79,.83,1);
scene.fogMode=B.Scene.FOGMODE_EXP2;scene.fogColor=new B.Color3(.72,.79,.76);scene.fogDensity=.008;
const V=(x,y,z)=>new B.Vector3(x,y,z), C=h=>B.Color3.FromHexString('#'+h.toString(16).padStart(6,'0'));
const camera=new B.FreeCamera('camera',V(8,9,39),scene);
camera.inputs.clear();camera.minZ=.1;camera.maxZ=180;camera.fov=.94;scene.activeCamera=camera;
const hemi=new B.HemisphericLight('sky',V(0,1,0),scene);
hemi.intensity=.82;hemi.groundColor=C(0x7794ad);hemi.diffuse=C(0xffe6c6);
const sun=new B.DirectionalLight('sun',V(.45,-1,-.38),scene);
sun.position=V(-23,48,20);sun.intensity=1.1;sun.diffuse=C(0xffdfad);
const shadows=new B.ShadowGenerator(1024,sun);
shadows.usePercentageCloserFiltering=true;shadows.filteringQuality=B.ShadowGenerator.QUALITY_LOW;
shadows.bias=.003;shadows.normalBias=.085;
sun.shadowFrustumSize=85;
sun.shadowMinZ=1;sun.shadowMaxZ=140;
const mats=new Map();
function mat(color,glow=0){
  let k=color+':'+glow;if(mats.has(k))return mats.get(k);
  let m=new B.StandardMaterial('mat'+k,scene);m.diffuseColor=C(color);
  m.specularColor=new B.Color3(.06,.06,.06);m.emissiveColor=C(color).scale(glow);
  mats.set(k,m);return m
}
function node(name,parent=null){let n=new B.TransformNode(name,scene);n.parent=parent;return n}
function box(parent,x,y,z,a,b,c,color,glow=0){
  let o=B.MeshBuilder.CreateBox('block',{size:1},scene);o.parent=parent;
  o.position.set(x,y,z);o.scaling.set(a,b,c);o.material=mat(color,glow);o.receiveShadows=true;
  o.isPickable=false;return o
}
function gem(parent,x,y,z,r,color){
  let o=B.MeshBuilder.CreatePolyhedron('crystal',{type:1,size:r},scene);o.parent=parent;
  o.position.set(x,y,z);o.scaling.y=1.5;o.material=mat(color,.55);o.isPickable=false;return o
}
function ring(x,y,z,r,color,alpha=.8){
  let o=B.MeshBuilder.CreateTorus('ring',{diameter:r*2,thickness:.07,tessellation:48},scene);
  o.position.set(x,y,z);o.material=mat(color,.45);o.isPickable=false;return o
}
function danger(x,z,r){
  let o=B.MeshBuilder.CreateDisc('warning',{radius:r,tessellation:48,sideOrientation:B.Mesh.DOUBLESIDE},scene);
  o.rotation.x=Math.PI/2;o.position.set(x,height(x,z)+.08,z);
  let m=new B.StandardMaterial('warningMat',scene);m.diffuseColor=C(0xff594c);m.emissiveColor=C(0xb72d20);m.alpha=.35;m.disableLighting=true;
  o.material=m;o.isPickable=false;return o
}
let seed=145372;
function rnd(){seed=(seed*1664525+1013904223)>>>0;return seed/4294967296}
function pick(a){return a[Math.floor(rnd()*a.length)]}
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v));
const dist=(a,b)=>Math.hypot(a.x-b.x,a.z-b.z);
const camps=[
  {x:-25,z:2,name:'Изумрудная роща',color:0x68e4a5},
  {x:25,z:-5,name:'Янтарные кузни',color:0xffa75a},
  {x:-12,z:-24,name:'Зеркальное плато',color:0x9c9bff}
];
const elderPos={x:-3,z:20},gatePos={x:0,z:-36},runePos=[{x:-8,z:-77},{x:0,z:-84},{x:8,z:-77}];
const colliders=[];
function solid(x,z,a,c){colliders.push({x,z,a,c})}
function island(x,z){return Math.hypot(x/1.06,z/.98)<47+1.6*Math.sin(x*.31)*Math.cos(z*.27)}
function raw(x,z){
  if(z< -53)return 0;
  let h=1.05*Math.sin(x*.16)*Math.cos(z*.14)+.65*Math.sin(z*.19+x*.08);
  if(z< -16)h+=Math.min(3,(-z-16)*.2);
  if(Math.abs(x)<15&&z>8)h=0;
  for(let p of camps){
    let d=dist({x,z},p),t=clamp((10-d)/4,0,1),level=p===camps[2]?3.25:0;
    h=h*(1-t)+level*t;
  }
  return Math.round(h/.6)*.6;
}
function height(x,z){return raw(Math.round(x/2)*2,Math.round(z/2)*2)}
function road(x,z){return Math.abs(x)<2.8&&z> -40&&z<34 || Math.abs(z-17)<2.5&&Math.abs(x)<15 || Math.abs(z-(x<0?8:4))<2.1&&Math.abs(x)<28}
const batches=new Map();
function stamp(x,y,z,a,b,c,color,kind='detail',rot=0){
  let k=color+':'+kind;if(!batches.has(k))batches.set(k,{color,kind,matrices:[]});
  let m=B.Matrix.Compose(V(a,b,c),B.Quaternion.RotationAxis(V(0,1,0),rot),V(x,y,z));
  batches.get(k).matrices.push(...m.m);
}
const grass=[0x86b871,0x90bc77,0x83b36c,0x8bb971],rock=[0x687d86,0x748a92,0x80969a];
for(let x=-50;x<=50;x+=2)for(let z=-50;z<=50;z+=2){
  if(!island(x,z))continue;
  let y=raw(x,z),r=Math.hypot(x/1.06,z/.98);
  stamp(x,y-.22,z,1.996,.44,1.996,road(x,z)?pick([0xd6b583,0xddbd8b,0xd1ae7c]):pick(grass),'ground');
  stamp(x,y-2.1,z,2,3.35,2,pick([0x9b785e,0xa58265]),'ground');
  if(r>37)stamp(x,y-6.1,z,1.99,5.4+rnd()*3,1.99,pick(rock),'ground');
  if(road(x,z)&&rnd()<.17)stamp(x+(rnd()-.5),y+.015,z+(rnd()-.5),.44,.035,.28,0xbfa079);
}
function tree(x,z){
  let y=height(x,z),co=pick([0x3e9865,0x4ca66b,0x62ad6c]);
  stamp(x,y+1,z,.66,2,.66,0x79553e);
  stamp(x,y+2.35,z,2.7,1.55,2.7,co);
  stamp(x,y+3.45,z,2.05,1,2.05,co);
  stamp(x-.12,y+4.1,z,1.1,.5,1.1,0x79bc79);solid(x,z,.58,.58);
}
function house(x,z){
  let y=height(x,z);
  stamp(x,y+.15,z,6.1,.3,5.4,0x948574);
  stamp(x,y+1.6,z,5.5,2.8,4.7,0xf0cd91);
  for(let dx of [-2.6,2.6])for(let dz of [-2.2,2.2])stamp(x+dx,y+1.6,z+dz,.26,3,.26,0x80563c);
  stamp(x,y+1,z+2.4,1.2,2,.15,0x79533c);
  for(let dx of [-1.8,1.8]){
    stamp(x+dx,y+1.85,z+2.4,1.05,1.05,.14,0x77583e);
    stamp(x+dx,y+1.85,z+2.5,.83,.83,.1,0x83cbd2);
    stamp(x+dx,y+1.85,z+2.57,.09,.85,.05,0xf2c986);
  }
  for(let j=0;j<5;j++)stamp(x,y+3.05+j*.38,z,6.15-j*.98,.43,5.3,pick([0xb85c47,0xc56b4d]));
  stamp(x+1.7,y+3.9,z-1.3,.65,1.7,.65,0x8e7463);solid(x,z,3.1,2.8);
}
for(let p of [[-10,23],[10,23],[-10,11],[10,10]])house(...p);
for(let i=0;i<380;i++){
  let x=Math.round((rnd()*86-43)*2)/2,z=Math.round((rnd()*86-43)*2)/2;
  if(!island(x,z)||road(x,z)||Math.abs(x)<16&&z>6||Math.hypot(x+20,z-24)<7||camps.some(p=>dist({x,z},p)<10)||dist({x,z},gatePos)<12||colliders.some(p=>dist({x,z},p)<4))continue;
  tree(x,z);
}
for(let i=0;i<1350;i++){
  let x=rnd()*88-44,z=rnd()*88-44;
  if(!island(x,z)||road(x,z)||colliders.some(p=>Math.abs(x-p.x)<p.a&&Math.abs(z-p.z)<p.c))continue;
  let y=height(x,z);stamp(x,y+.12,z,.15,.25,.16,0x6da85c);
  if(rnd()<.55)stamp(x,y+.27,z,.23,.17,.23,pick([0xffdc83,0xf3a4b7,0xb6a5ed,0xeee7c1]));
}
function shrine(x,z,w,h,color){
  let y=height(x,z);
  for(let dx of [-w,w]){
    stamp(x+dx,y+.25,z,2.1,.5,2.1,0x677c83);
    for(let j=0;j<h;j++)stamp(x+dx,y+.8+j*.9,z,1.45,.86,1.65,pick(rock));
    solid(x+dx,z,.85,1);
  }
  for(let j=0;j<=2*w;j++)stamp(x-w+j,y+h*.9+.55,z,1.05,1.1,1.7,pick(rock));
  for(let j=0;j<8;j++){
    let a=j*Math.PI/4,px=x+Math.cos(a)*5.3,pz=z+Math.sin(a)*5.3,py=height(px,pz);
    stamp(px,py+.15,pz,.85,.3,.85,0x748588);
    if(j%2===0){stamp(px,py+.7,pz,.4,1.1,.4,0x748588);stamp(px,py+1.3,pz,.35,.4,.35,color,'glow')}
  }
}
for(let p of camps)shrine(p.x,p.z-3,3,4,p.color);
shrine(0,-39,5,7,0x75e5e2);
for(let z=-30;z<=29;z+=10)for(let x of [-3.7,3.7]){
  let y=height(x,z);stamp(x,y+.8,z,.18,1.6,.18,0x745343);
  stamp(x,y+1.65,z,.55,.65,.55,0xffcf78,'glow');stamp(x,y+2,z,.72,.16,.72,0x795946);
}
// The underground sanctuary is a separate, enclosed location.
for(let x=-13;x<=13;x+=2)for(let z=-91;z<=-57;z+=2){
  stamp(x,-.22,z,1.99,.44,1.99,pick([0x495770,0x52617a,0x56647b]),'ground');
  if((x+z)%6===0)stamp(x,.015,z,.38,.03,.38,0x8293ad,'glow');
}
for(let z=-91;z<=-57;z+=2)for(let x of [-14,14]){
  for(let y=.8;y<7;y+=1.2)stamp(x,y,z,1.95,1.15,1.98,pick([0x465269,0x505c73]));
}
for(let x=-14;x<=14;x+=2)for(let z of [-92,-56]){
  if(z===-56&&Math.abs(x)<3)continue;
  for(let y=.8;y<7;y+=1.2)stamp(x,y,z,1.98,1.15,1.95,pick([0x465269,0x505c73]));
}
for(let x of [-11,11])for(let z=-87;z<=-61;z+=5){
  stamp(x,1.8,z,.8,3.6,.8,0x66758b);stamp(x,3.8,z,.55,.55,.55,0x91bcff,'glow');
}
for(let [k,b] of batches){
  let m=B.MeshBuilder.CreateBox('batch'+k,{size:1},scene);
  m.material=mat(b.color,b.kind==='glow'?.7:0);m.receiveShadows=true;m.isPickable=false;
  m.thinInstanceSetBuffer('matrix',new Float32Array(b.matrices),16,true);
  if(b.kind==='detail')shadows.addShadowCaster(m);
}
const water=B.MeshBuilder.CreateGround('sea',{width:400,height:400},scene);
water.position.y=-10;water.material=mat(0x449fa9);water.receiveShadows=true;water.isPickable=false;
const glints=node('glints');
for(let i=0;i<80;i++){
  let a=rnd()*Math.PI*2,r=51+rnd()*42;
  let o=box(glints,Math.cos(a)*r,-9.96,Math.sin(a)*r,1+rnd()*3,.025,.13,0x83c9cb,.1);
}
// Sky gradient follows the camera.
B.Effect.ShadersStore.echoSkyVertexShader=`
precision highp float;attribute vec3 position;uniform mat4 worldViewProjection;varying float h;
void main(){h=normalize(position).y;gl_Position=worldViewProjection*vec4(position,1.0);}`;
B.Effect.ShadersStore.echoSkyFragmentShader=`
precision highp float;varying float h;uniform vec3 horizon;uniform vec3 zenith;
void main(){gl_FragColor=vec4(mix(horizon,zenith,smoothstep(-.02,.65,h)),1.0);}`;
const sky=B.MeshBuilder.CreateSphere('sky',{diameter:250,segments:24,sideOrientation:B.Mesh.BACKSIDE},scene);
const skyMat=new B.ShaderMaterial('skyMat',scene,{vertex:'echoSky',fragment:'echoSky'},{attributes:['position'],uniforms:['worldViewProjection','horizon','zenith']});
skyMat.backFaceCulling=false;skyMat.setColor3('horizon',new B.Color3(.9,.73,.55));skyMat.setColor3('zenith',new B.Color3(.27,.57,.72));
sky.material=skyMat;sky.infiniteDistance=true;sky.isPickable=false;sky.renderingGroupId=0;
const classes={
  mage:{name:'Маг',color:0x369bc5,hp:100,speed:5.1,attack:18,spell:30,cd:1.05},
  rogue:{name:'Ловкач',color:0x62a76e,hp:90,speed:5.9,attack:24,spell:22,cd:2.1},
  guard:{name:'Хранитель',color:0xb98748,hp:135,speed:4.7,attack:21,spell:24,cd:3.2}
};
function rig(color,npc=false,monster=false,big=false){
  let root=node('actor'),body=node('body',root),legs=[],arms=[];
  let skin=npc?0xe9b58e:0xf0b58a,hair=npc?0xd9c8ef:0x483544;
  if(monster){color=big?0x654b89:color;skin=color;hair=0x493d70}
  for(let side of [-1,1]){
    let l=node('leg',body);l.position.set(side*.24,.8,0);legs.push(l);
    box(l,0,-.32,0,.37,.67,.42,monster?0x49446b:0x354362);
    box(l,0,-.67,.08,.42,.25,.6,0x514050);
  }
  box(body,0,1.14,0,.96,.78,.55,color);
  box(body,0,.86,0,1,.13,.58,monster?0x9c80c4:0xffcb71);
  box(body,0,1.51,0,1.03,.22,.62,monster?0x504374:0xffb84f);
  let cape=node('cape',body);cape.position.set(0,1.49,-.29);
  box(cape,0,-.47,-.05,.85,.98,.12,monster?0x49376c:0xe7983e);
  let emblem=box(cape,0,-.4,-.123,.24,.24,.035,0xffdb8a,.15);emblem.rotation.z=Math.PI/4;
  for(let side of [-1,1]){
    let a=node('arm',body);a.position.set(side*.62,1.43,0);arms.push(a);
    box(a,0,-.31,0,.32,.64,.46,color);box(a,0,-.68,0,.3,.22,.36,skin);
    if(side===1)box(a,0,-.55,.02,.37,.24,.46,monster?0x9e81cc:0x8fece0,.35);
  }
  let head=node('head',body);head.position.y=1.94;
  box(head,0,0,0,.84,.75,.78,skin);box(head,0,.35,-.03,.91,.26,.85,hair);
  box(head,0,.08,-.37,.86,.54,.17,hair);box(head,-.19,.47,-.08,.38,.09,.64,hair);
  for(let side of [-1,1])box(head,side*.19,.01,.399,.12,.17,.035,monster?0xffb07f:0x27354d,monster?1:0);
  if(monster)box(body,0,1.2,.3,.4,.4,.12,0xffb07f,1);
  let scale=big?1.95:monster?1.35:1;root.scaling.setAll(scale);
  return {root,body,legs,arms,cape,head};
}
let hero=rig(classes.mage.color),elder=rig(0x7955a8,true);
elder.root.position.set(elderPos.x,height(elderPos.x,elderPos.z),elderPos.z);elder.root.rotation.y=.3;
function actorShadows(r){r.root.getChildMeshes().forEach(m=>shadows.addShadowCaster(m,false))}
actorShadows(hero);actorShadows(elder);
let blob=B.MeshBuilder.CreateDisc('shadow',{radius:.66,tessellation:32,sideOrientation:B.Mesh.DOUBLESIDE},scene);
blob.rotation.x=Math.PI/2;let blobMat=new B.StandardMaterial('blob',scene);blobMat.diffuseColor=C(0x203846);blobMat.disableLighting=true;blobMat.alpha=.22;blob.material=blobMat;
let player={x:0,z:27,y:0,dir:Math.PI,hp:100,max:100,st:100,energy:0,level:1,xp:0,coins:0,potions:3,
  jump:0,vy:0,inv:0,dash:0,dashX:0,dashZ:0,parry:0,velocityX:0,velocityZ:0};
let selected='mage',state={started:false,stage:0,found:[false,false,false],claimed:[false,false,false],
  runeStep:0,unlocked:false,points:0,skills:{power:0,focus:0,vigor:0},inventory:[],equipped:{},muted:false};
const relics=[
  {id:'leaf',name:'Сердце рощи',slot:'heart',desc:'+25 здоровья',color:0x68e4a5},
  {id:'ember',name:'Янтарное ядро',slot:'core',desc:'+6 к атаке',color:0xffa75a},
  {id:'mirror',name:'Зеркальная призма',slot:'prism',desc:'−20% перезарядки класса',color:0x9c9bff},
  {id:'wind',name:'Перо ветра',slot:'heart',desc:'+12% к скорости',color:0x82e4ef},
  {id:'sun',name:'Солнечная печать',slot:'core',desc:'+8 к магии',color:0xffcf77}
];
let enemies=[],drops=[],effects=[],bolts=[],warnings=[];
function enemy(x,z,type,id,color){
  let boss=type==='boss',small=type==='mote',r=rig(color,false,true,boss);
  if(small)r.root.scaling.setAll(.85);
  actorShadows(r);
  let e={id,type,rig:r,x,z,hx:x,hz:z,hp:boss?340:small?38:100,max:boss?340:small?38:100,
    alive:true,dir:0,wind:0,recover:1,stun:0,respawn:0,phase:1,attack:null};
  enemies.push(e);return e
}
const wardens=camps.map((p,i)=>enemy(p.x,p.z,'warden',i,p.color));
const motes=[[-17,11],[-33,-7],[17,5],[31,-14],[-4,-13],[9,-22]].map((p,i)=>enemy(p[0],p[1],'mote',i+3,0x7868aa));
const boss=enemy(0,-87,'boss',9,0x79599e);
const gate=node('gate');gate.position.set(0,height(0,-39),-39);
let portal=B.MeshBuilder.CreatePlane('portal',{width:7.5,height:6.5},scene);portal.parent=gate;portal.position.set(0,3.8,0);
let pm=new B.StandardMaterial('portalMat',scene);pm.diffuseColor=C(0x58ddd8);pm.emissiveColor=C(0x36bcb9);pm.alpha=.23;pm.backFaceCulling=false;portal.material=pm;
let halo=B.MeshBuilder.CreateTorus('halo',{diameter:4.7,thickness:.1,tessellation:48},scene);halo.parent=gate;
halo.position.set(0,3.8,0);halo.rotation.x=Math.PI/2;halo.material=mat(0x8affdf,1);
let campGems=camps.map(p=>gem(null,p.x,height(p.x,p.z)+4.8,p.z-3,.42,p.color));
const runeMeshes=runePos.map((p,i)=>{
  let r=ring(p.x,.07,p.z,1.5,0x8a9db7);
  let g=gem(null,p.x,1.25,p.z,.48,[0x80e5c1,0xffce84,0xaaa1ff][i]);return {r,g}
});
let doorRing=ring(0,.08,-87,4,0x65c9d4);
let seedEvent={active:false,timer:42,x:0,z:0,life:0,g:null};
function makeEvent(){
  let p=pick([{x:-15,z:12},{x:13,z:7},{x:7,z:-19},{x:-22,z:-13}]);
  seedEvent.x=p.x;seedEvent.z=p.z;seedEvent.life=32;seedEvent.active=true;
  seedEvent.g=node('fallen star');seedEvent.g.position.set(p.x,height(p.x,p.z),p.z);
  gem(seedEvent.g,0,1.4,0,.65,0xffd476);box(seedEvent.g,0,.22,0,1.3,.44,1.3,0x695b62);
  toast('Звёздный осколок упал в долине')
}
function disposeTree(n){n.getChildMeshes().forEach(m=>m.dispose());n.dispose()}
function spark(x,y,z,color,n=12){
  for(let i=0;i<n;i++){
    let o=B.MeshBuilder.CreateBox('spark',{size:1},scene);o.material=mat(color,1);o.scaling.setAll(.07+rnd()*.12);o.position.set(x,y,z);
    effects.push({o,v:V((rnd()-.5)*5,rnd()*4,(rnd()-.5)*5),life:.5+rnd()*.6,kind:'spark'})
  }
}
function shock(x,z,r,color){
  let o=ring(x,height(x,z)+.12,z,r,color);effects.push({o,life:.45,max:.45,kind:'ring'})
}
function floatText(x,y,z,s){
  let p=B.Vector3.Project(V(x,y,z),B.Matrix.Identity(),scene.getTransformMatrix(),camera.viewport.toGlobal(engine.getRenderWidth(),engine.getRenderHeight()));
  if(p.z<0||p.z>1)return;
  let el=document.createElement('div');el.className='float';el.textContent=s;
  el.style.left=p.x/engine.getRenderWidth()*innerWidth+'px';el.style.top=p.y/engine.getRenderHeight()*innerHeight+'px';
  $('#markers').appendChild(el);setTimeout(()=>el.remove(),900)
}
let keys={},yaw=0,pitch=.43,zoom=12,elapsed=0,worldTime=0,paused=true,modalKind='',camReady=false;
let attackCD=0,classCD=0,parryCD=0,dashCD=0,swing=0,mouseDown=false,drag=false,px=0,py=0;
let toastUntil=0,dialogueUntil=0,saveTimer=0,eventTimer=38,day=0;
let audio;
function sound(freq=440,d=.12,type='sine'){
  if(state.muted)return;
  try{
    audio||=new (window.AudioContext||window.webkitAudioContext)();
    if(audio.state==='suspended')audio.resume();
    let o=audio.createOscillator(),g=audio.createGain(),t=audio.currentTime;
    o.type=type;o.frequency.value=freq;o.frequency.exponentialRampToValueAtTime(freq*.78,t+d);
    g.gain.setValueAtTime(.035,t);g.gain.exponentialRampToValueAtTime(.001,t+d);
    o.connect(g);g.connect(audio.destination);o.start();o.stop(t+d);
  }catch{}
}
function toast(s){$('#toast').textContent=s;$('#toast').classList.add('on');toastUntil=elapsed+3}
function dialogue(w,s){$('#speaker').textContent=w;$('#dialogueText').textContent=s;$('#dialogue').classList.add('on');dialogueUntil=elapsed+8}
function stats(){
  let c=classes[selected],eq=Object.values(state.equipped);
  return {max:c.hp+(player.level-1)*12+(eq.includes('leaf')?25:0)+state.skills.vigor*10,
    speed:c.speed*(eq.includes('wind')?1.12:1)+state.skills.vigor*.12,
    attack:c.attack+(player.level-1)*2+(eq.includes('ember')?6:0)+state.skills.power*3,
    spell:c.spell+(player.level-1)*2+(eq.includes('sun')?8:0)+state.skills.focus*3,
    cd:c.cd*(eq.includes('mirror')?.8:1)*(1-state.skills.focus*.06)}
}
function refreshStats(full=false){
  let s=stats(),old=player.max;player.max=s.max;
  player.hp=full?s.max:clamp(player.hp+Math.max(0,s.max-old),0,s.max);
}
function gainXP(n){
  player.xp+=n;
  while(player.xp>=player.level*65){
    player.xp-=player.level*65;player.level++;state.points++;refreshStats(true);
    player.potions=Math.min(5,player.potions+1);toast('Уровень '+player.level+' · очко навыка');sound(820,.3,'triangle')
  }
}
function active(e){
  if(!e.alive)return false;
  if(e.type==='boss')return state.stage===4;
  if(e.type==='warden')return state.stage===1;
  return state.started&&player.z> -53;
}
function nearby(r){return enemies.filter(e=>active(e)&&dist(player,e)<r).sort((a,b)=>dist(player,a)-dist(player,b))}
function clearWarnings(e){
  if(!e.attack)return;
  for(let w of e.attack){let m=w.mesh.material;w.mesh.dispose();m.dispose()}
  e.attack=null;e.wind=0;
}
function damage(e,n){
  if(!active(e))return;
  n=Math.round(n*(e.stun>0?1.5:1));e.hp=Math.max(0,e.hp-n);
  player.energy=clamp(player.energy+8,0,100);
  floatText(e.x,height(e.x,e.z)+(e.type==='boss'?5:3),e.z,'−'+n);
  spark(e.x,height(e.x,e.z)+1.4,e.z,0x8fffee,5);
  if(e.hp>0)return;
  e.alive=false;e.rig.root.setEnabled(false);clearWarnings(e);
  spark(e.x,height(e.x,e.z)+1,e.z,0xffd476,24);shock(e.x,e.z,2.4,0xffd476);
  if(e.type==='warden'){
    state.found[e.id]=true;
    let root=node('seal');gem(root,0,0,0,.52,camps[e.id].color);
    drops.push({x:e.x,z:e.z,id:e.id,root});player.coins+=25;gainXP(55);
    toast('Хранитель повержен · заберите печать');
  }else if(e.type==='boss'){
    state.stage=5;player.coins+=120;gainXP(150);save();victory();
  }else{
    e.respawn=45;player.coins+=6;gainXP(14);
  }
  save()
}
function attack(){
  if(paused||!state.started||attackCD>0)return;
  attackCD=selected==='rogue'?.34:.46;swing=.3;sound(330,.12,'triangle');
  let near=nearby(3.3),e=near[0];
  if(e&&dist(player,e)>.1)player.dir=Math.atan2(e.x-player.x,e.z-player.z);
  shock(player.x,player.z,2.1,0x8fffee);
  for(let t of near){
    let d=dist(player,t)||1,forward=((t.x-player.x)*Math.sin(player.dir)+(t.z-player.z)*Math.cos(player.dir))/d;
    if(d<.8||forward>-.1)damage(t,stats().attack)
  }
}
function isBlocked(x,z){
  if(z< -53){
    if(x< -12||x>12||z< -90||z> -58)return true;
    return !state.unlocked&&z< -86;
  }
  if(!island(x,z)||Math.hypot(x/1.06,z/.98)>45.5)return true;
  if(Math.abs(height(x,z)-height(player.x,player.z))>1.3)return true;
  return colliders.some(p=>Math.abs(x-p.x)<p.a+.28&&Math.abs(z-p.z)<p.c+.28)
}
function move(dx,dz){
  if(!isBlocked(player.x+dx,player.z))player.x+=dx;
  if(!isBlocked(player.x,player.z+dz))player.z+=dz
}
function cast(){
  if(paused||!state.started||classCD>0)return;
  let s=stats();classCD=s.cd;sound(580,.18);
  if(selected==='mage'){
    let target=nearby(16)[0],o=gem(null,player.x,height(player.x,player.z)+1.35,player.z,.22,0x74ffe0);
    bolts.push({o,target,dx:Math.sin(player.dir),dz:Math.cos(player.dir),life:1.6});
  }else if(selected==='rogue'){
    let t=nearby(8)[0];
    if(t){let dx=t.x-player.x,dz=t.z-player.z,d=Math.hypot(dx,dz)||1;
      player.dir=Math.atan2(dx,dz);for(let i=0;i<8;i++)move(dx/d*.45,dz/d*.45);
      damage(t,s.spell);player.inv=.3
    }else dash();
    shock(player.x,player.z,2,0x9be5ad)
  }else{
    player.inv=.65;shock(player.x,player.z,5,0xffcf77);
    for(let t of nearby(5))damage(t,s.spell);
  }
}
function parry(){
  if(paused||!state.started||parryCD>0)return;
  player.parry=.34;parryCD=.85;shock(player.x,player.z,1.4,0x8fffee);sound(480,.12,'triangle')
}
function dash(){
  if(paused||!state.started||player.st<28||dashCD>0)return;
  let dx=(keys.d||keys.arrowright?1:0)-(keys.a||keys.arrowleft?1:0);
  let f=(keys.w||keys.arrowup?1:0)-(keys.s||keys.arrowdown?1:0),l=Math.hypot(dx,f);
  if(l){dx/=l;f/=l;player.dashX=dx*Math.cos(yaw)-f*Math.sin(yaw);player.dashZ=-dx*Math.sin(yaw)-f*Math.cos(yaw)}
  else{player.dashX=Math.sin(player.dir);player.dashZ=Math.cos(player.dir)}
  player.st-=28;player.dash=.22;player.inv=.44;dashCD=.5;
  spark(player.x,height(player.x,player.z)+.6,player.z,0x8fffee,8);sound(200,.1,'triangle')
}
function heal(){
  if(paused||!state.started||player.potions<=0||player.hp>=player.max)return;
  player.potions--;player.hp=Math.min(player.max,player.hp+55);spark(player.x,height(player.x,player.z)+1,player.z,0x9cf7a3,18);
  sound(720,.2);toast('Здоровье восстановлено');save()
}
function ultimate(){
  if(paused||!state.started||player.energy<100)return;
  player.energy=0;shock(player.x,player.z,7,0xffd476);spark(player.x,height(player.x,player.z)+1,player.z,0xffd476,30);
  for(let t of nearby(7))damage(t,stats().spell*2+10);
  sound(880,.4,'triangle')
}
function hitPlayer(e,n){
  if(player.inv>0||player.jump>.8)return;
  if(player.parry>0){
    e.stun=2.1;player.energy=clamp(player.energy+26,0,100);player.inv=.25;
    toast('Идеальное парирование');shock(player.x,player.z,2.4,0x9affdd);sound(900,.2,'triangle');return
  }
  player.hp=Math.max(0,player.hp-n);player.inv=.75;
  $('#flash').classList.add('on');setTimeout(()=>$('#flash').classList.remove('on'),160);sound(120,.18,'triangle');
  if(player.hp===0){
    player.x=0;player.z=27;player.hp=player.max;player.st=100;player.inv=2;player.jump=0;player.vy=0;
    for(let t of enemies){clearWarnings(t);if(active(t)){t.x=t.hx;t.z=t.hz;t.recover=1.5}}
    if(state.stage===3||state.stage===4){player.z=-60}
    toast('Возрождение · прогресс сохранён');save()
  }
}
function beginWind(e){
  let boss=e.type==='boss',phase=e.hp<e.max*.3?3:e.hp<e.max*.65?2:1;
  if(boss&&phase>e.phase){e.phase=phase;toast('Страж Бездны · фаза '+phase);sound(160,.35,'triangle')}
  e.wind=boss?(1.4-phase*.19):e.type==='mote'?.85:1.12;
  let targets=[{x:player.x,z:player.z,r:boss?4.3+phase*.6:e.type==='mote'?1.7:2.4}];
  if(boss&&phase>=2)targets.push({x:e.x,z:e.z,r:3.1});
  if(boss&&phase===3)targets.push({x:player.x+Math.sin(player.dir)*4,z:player.z+Math.cos(player.dir)*4,r:2.8});
  e.attack=targets.map(w=>({...w,mesh:danger(w.x,w.z,w.r)}));sound(190,.14,'triangle')
}
function updateEnemy(e,dt){
  if(!e.alive){
    if(e.type==='mote'&&e.respawn>0){e.respawn-=dt;if(e.respawn<=0){e.alive=true;e.hp=e.max;e.x=e.hx;e.z=e.hz;e.rig.root.setEnabled(true)}}
    return
  }
  if(!active(e))return;
  if(e.stun>0){e.stun=Math.max(0,e.stun-dt);return}
  if(e.wind>0){
    e.wind-=dt;
    for(let w of e.attack||[])w.mesh.material.alpha=.22+.20*(1-clamp(e.wind/1.2,0,1));
    if(e.wind<=0){
      for(let w of e.attack||[]){
        shock(w.x,w.z,w.r,0xff8068);
        if(Math.hypot(player.x-w.x,player.z-w.z)<w.r+.3)hitPlayer(e,e.type==='boss'?25:e.type==='mote'?10:16);
      }
      clearWarnings(e);e.recover=e.type==='boss'?1.1-e.phase*.17:1.35
    }
    return
  }
  e.recover=Math.max(0,e.recover-dt);
  let d=dist(e,player),home=Math.hypot(e.x-e.hx,e.z-e.hz),boss=e.type==='boss';
  if(d<(boss?17:10)&&home<16){
    e.dir=Math.atan2(player.x-e.x,player.z-e.z);
    if(d<(boss?6.5:3.8)&&e.recover<=0){beginWind(e);return}
    if(d>(boss?4:2.2)&&d>0){
      let speed=(boss?1.9+e.phase*.22:e.type==='mote'?2.7:2.1)*dt;
      let nx=e.x+(player.x-e.x)/d*speed,nz=e.z+(player.z-e.z)/d*speed;
      if(Math.abs(height(nx,nz)-height(e.x,e.z))<1.3){e.x=nx;e.z=nz}
    }
  }else if(home>.3){
    let s=Math.min(home,dt*2);e.x+=(e.hx-e.x)/home*s;e.z+=(e.hz-e.z)/home*s;
    e.dir=Math.atan2(e.hx-e.x,e.hz-e.z)
  }
}
const runeOrder=[1,0,2];
let portalReady=false;
function use(){
  if(paused||!state.started)return;
  if(player.z> -53&&dist(player,elderPos)<3.3){
    if(state.stage===0){
      state.stage=1;dialogue('Лира','Три хранителя несут печати. Собери их, открой северные врата и прочти порядок рун в святилище.');
      sound(660,.25);save();
    }else openModal('shop');
    return
  }
  if(seedEvent.active&&dist(player,seedEvent)<2.7&&player.z> -53){
    player.coins+=30;gainXP(25);
    let options=['wind','sun','mirror'].filter(id=>!state.inventory.includes(id));
    if(options.length)state.inventory.push(pick(options));
    disposeTree(seedEvent.g);seedEvent.active=false;seedEvent.timer=55;
    toast('Звёздный осколок · награда получена');spark(player.x,height(player.x,player.z)+1,player.z,0xffd476,25);save();return
  }
  for(let i=0;i<drops.length;i++)if(dist(player,drops[i])<2.2){
    collect(drops[i]);return
  }
  if(state.stage>=2&&dist(player,gatePos)<5){
    let first=state.stage===2;if(first)state.stage=3;
    player.x=0;player.z=-61;player.jump=0;player.vy=0;camReady=false;
    if(first)dialogue('Голос святилища','На стене три знака. Активируй руны в порядке: центр, левая, правая.');
    sound(240,.4,'triangle');save();return
  }
  if(player.z< -53){
    if(dist(player,{x:0,z:-59})<2.8){
      player.x=0;player.z=-32;player.jump=0;player.vy=0;camReady=false;save();toast('Возвращение в долину');return
    }
    if(state.stage===3){
      let i=runePos.findIndex(p=>dist(player,p)<2.3);
      if(i>=0){
        if(i===runeOrder[state.runeStep]){
          state.runeStep++;sound(520+state.runeStep*90,.2);shock(runePos[i].x,runePos[i].z,1.6,0x8fffee);
          if(state.runeStep===3){state.unlocked=true;state.stage=4;toast('Печать снята · Страж пробудился');dialogue('Голос святилища','Буря обрела форму. Берегись её ударов.')}
          else toast('Руна принята · '+state.runeStep+'/3');
        }else{state.runeStep=0;toast('Порядок нарушен · начни с центральной руны');sound(180,.2,'triangle')}
        save();return
      }
    }
  }
  toast('Подойди ближе к цели')
}
function collect(d){
  let i=d.id;state.claimed[i]=true;disposeTree(d.root);drops.splice(drops.indexOf(d),1);
  let id=['leaf','ember','mirror'][i];if(!state.inventory.includes(id))state.inventory.push(id);
  state.points++;spark(player.x,height(player.x,player.z)+1,player.z,camps[i].color,22);
  sound(790,.25);toast('Печать и реликвия получены · очко навыка');
  if(state.claimed.every(Boolean)){state.stage=2;dialogue('Лира','Все печати собраны. Открой врата на севере. Реликвии можно надеть в сумке.')}
  save()
}
function jump(){
  if(paused||!state.started||player.jump>0)return;
  player.vy=7.1;player.jump=.02;sound(430,.08)
}
function tick(dt){
  attackCD=Math.max(0,attackCD-dt);classCD=Math.max(0,classCD-dt);parryCD=Math.max(0,parryCD-dt);
  dashCD=Math.max(0,dashCD-dt);swing=Math.max(0,swing-dt);
  player.inv=Math.max(0,player.inv-dt);player.parry=Math.max(0,player.parry-dt);player.st=Math.min(100,player.st+dt*19);
  let dx=(keys.d||keys.arrowright?1:0)-(keys.a||keys.arrowleft?1:0);
  let f=(keys.w||keys.arrowup?1:0)-(keys.s||keys.arrowdown?1:0),len=Math.hypot(dx,f);
  if(len){dx/=len;f/=len}
  let vx=dx*Math.cos(yaw)-f*Math.sin(yaw),vz=-dx*Math.sin(yaw)-f*Math.cos(yaw);
  if(player.dash>0){
    player.dash-=dt;move(player.dashX*19*dt,player.dashZ*19*dt);
  }else{
    let speed=stats().speed;
    if((keys.control||keys.c)&&len&&player.st>2){speed*=1.47;player.st=Math.max(0,player.st-dt*28)}
    let targetX=vx*speed,targetZ=vz*speed,a=1-Math.exp(-dt*15);
    player.velocityX+=(targetX-player.velocityX)*a;player.velocityZ+=(targetZ-player.velocityZ)*a;
    move(player.velocityX*dt,player.velocityZ*dt);
    if(len){
      let target=Math.atan2(vx,vz),delta=Math.atan2(Math.sin(target-player.dir),Math.cos(target-player.dir));
      player.dir+=delta*Math.min(1,dt*17)
    }
  }
  if(player.jump>0||player.vy){player.vy-=20*dt;player.jump=Math.max(0,player.jump+player.vy*dt);if(!player.jump)player.vy=0}
  if(keys.j||mouseDown)attack();
  for(let e of enemies)updateEnemy(e,dt);
  for(let i=bolts.length-1;i>=0;i--){
    let b=bolts[i];b.life-=dt;
    if(b.target&&b.target.alive){
      let dx=b.target.x-b.o.position.x,dz=b.target.z-b.o.position.z,d=Math.hypot(dx,dz);
      if(d<.85){damage(b.target,stats().spell);b.life=0}
      else{b.dx=dx/d;b.dz=dz/d}
    }
    b.o.position.x+=b.dx*dt*16;b.o.position.z+=b.dz*dt*16;b.o.rotation.y+=dt*8;
    if(b.life<=0){b.o.dispose();bolts.splice(i,1)}
  }
  for(let i=drops.length-1;i>=0;i--){
    let d=drops[i];d.root.position.set(d.x,height(d.x,d.z)+1.2+Math.sin(elapsed*3)*.14,d.z);d.root.rotation.y=elapsed*1.6;
    if(dist(player,d)<1.5)collect(d)
  }
  if(player.z> -53){
    if(seedEvent.active){
      seedEvent.life-=dt;seedEvent.g.rotation.y=elapsed*.8;
      if(seedEvent.life<=0){disposeTree(seedEvent.g);seedEvent.active=false;seedEvent.timer=55}
    }else{seedEvent.timer-=dt;if(seedEvent.timer<=0)makeEvent()}
  }
}
function animate(dt){
  let y=height(player.x,player.z)+player.jump;
  hero.root.position.set(player.x,y,player.z);hero.root.rotation.y=state.started?player.dir:0;
  let gait=Math.min(1,Math.hypot(player.velocityX,player.velocityZ)/4)*Math.sin(elapsed*12)*.63;
  hero.legs[0].rotation.x=gait;hero.legs[1].rotation.x=-gait;
  hero.arms[0].rotation.x=-gait*.55;hero.arms[1].rotation.x=swing>0?-Math.sin(swing/.3*Math.PI)*2.1:gait*.55;
  hero.cape.rotation.x=.12+Math.abs(gait)*.22+Math.sin(elapsed*3)*.035;
  blob.position.set(player.x,height(player.x,player.z)+.035,player.z);
  hero.root.setEnabled(player.inv<=0||Math.floor(elapsed*15)%3!==0);
  for(let e of enemies){
    e.rig.root.setEnabled(active(e));
    e.rig.root.position.set(e.x,height(e.x,e.z),e.z);e.rig.root.rotation.y=e.dir;
    e.rig.arms[1].rotation.x=e.wind>0?-1.4:e.stun>0?.6:Math.sin(elapsed*3)*.06;
  }
  campGems.forEach((g,i)=>{g.setEnabled(state.stage===1&&!state.found[i]);g.rotation.y=elapsed*1.4});
  runeMeshes.forEach((r,i)=>{
    r.g.rotation.y=elapsed*.8;
    r.r.material=mat(state.runeStep>0&&runeOrder.slice(0,state.runeStep).includes(i)?0x8fffd1:0x8a9db7,.45);
  });
  portal.material.alpha=.21+Math.sin(elapsed*2)*.04;halo.rotation.z=elapsed*.15;
  for(let i=effects.length-1;i>=0;i--){
    let e=effects[i];e.life-=dt;
    if(e.life<=0){e.o.dispose();effects.splice(i,1);continue}
    if(e.kind==='spark'){e.o.position.addInPlace(e.v.scale(dt));e.v.y-=dt*7}
    else{let t=1-e.life/e.max;e.o.scaling.x=1+t*.3;e.o.scaling.z=1+t*.3}
  }
}
function quest(){
  let t,d;
  switch(state.stage){
    case 0:t='Зов Лиры';d='Поговори с хранительницей на площади.';break;
    case 1:t='Три печати · '+state.claimed.filter(Boolean).length+'/3';d='Победи хранителей в отмеченных святилищах и забери печати.';break;
    case 2:t='Северные врата';d='Открой врата на северном плато.';break;
    case 3:t='Порядок рун · '+state.runeStep+'/3';d='Активируй руны по порядку. Подсказка на стене.';break;
    case 4:t='Сердце бури';d='Победи Стража Бездны.';break;
    default:t='Рассвет возвращён';d='Исследуй долину и собирай реликвии.';
  }
  $('#questTitle').textContent=t;$('#questText').textContent=d;
  $('#bossbar').classList.toggle('on',state.stage===4);
}
function save(){
  if(!state.started)return;
  try{
    localStorage.setItem('echo-depths-v3',JSON.stringify({
      classId:selected,state,player:{x:player.x,z:player.z,hp:player.hp,level:player.level,xp:player.xp,
        coins:player.coins,potions:player.potions,energy:player.energy},bossHP:boss.hp,worldTime
    }))
  }catch{}
}
let snapshot=null;
try{snapshot=JSON.parse(localStorage.getItem('echo-depths-v3')||'null')}catch{}
$('#continue').hidden=!snapshot;
function start(resume=false){
  if(!resume&&snapshot&&!confirm('Начать заново и заменить сохранение?'))return;
  if(resume&&snapshot){
    selected=classes[snapshot.classId]?snapshot.classId:'mage';
    let s=snapshot.state||{};
    state.stage=clamp(Number(s.stage)||0,0,5);
    state.found=[0,1,2].map(i=>!!s.found?.[i]);state.claimed=[0,1,2].map(i=>!!s.claimed?.[i]);
    state.runeStep=clamp(Number(s.runeStep)||0,0,3);state.unlocked=!!s.unlocked;
    state.points=Math.max(0,Number(s.points)||0);
    for(let k of ['power','focus','vigor'])state.skills[k]=clamp(Number(s.skills?.[k])||0,0,3);
    state.inventory=Array.isArray(s.inventory)?s.inventory.filter(id=>relics.some(r=>r.id===id)):[];
    for(let r of relics)if(s.equipped?.[r.slot]===r.id&&state.inventory.includes(r.id))state.equipped[r.slot]=r.id;
    state.muted=!!s.muted;
    let p=snapshot.player||{};
    player.level=Math.max(1,Number(p.level)||1);player.xp=Math.max(0,Number(p.xp)||0);
    player.coins=Math.max(0,Number(p.coins)||0);player.potions=clamp(Number(p.potions)||0,0,5);
    player.energy=clamp(Number(p.energy)||0,0,100);
    player.x=Number.isFinite(p.x)?p.x:0;player.z=Number.isFinite(p.z)?p.z:27;
    if(isBlocked(player.x,player.z)){player.x=0;player.z=state.stage===3||state.stage===4?-61:27}
    worldTime=Number(snapshot.worldTime)||0;
    wardens.forEach((e,i)=>{
      if(state.found[i]||state.claimed[i]){
        e.alive=false;e.rig.root.setEnabled(false);
        if(!state.claimed[i]&&state.stage===1){
          let root=node('seal');gem(root,0,0,0,.52,camps[i].color);
          drops.push({x:e.x,z:e.z,id:i,root})
        }
      }
    });
    boss.hp=clamp(Number(snapshot.bossHP)||boss.max,1,boss.max);refreshStats();player.hp=clamp(Number(p.hp)||player.max,1,player.max)
  }else{selected=selected||'mage';refreshStats(true)}
  let old=hero;old.root.getChildMeshes().forEach(m=>shadows.removeShadowCaster(m,false));old.root.dispose();
  hero=rig(classes[selected].color);actorShadows(hero);
  state.started=true;paused=false;camReady=false;modalKind='';
  document.body.classList.add('playing');$('#mainMenu').classList.remove('on');$('#modal').classList.remove('on');
  $('#heroName').textContent=classes[selected].name;quest();save();toast('Добро пожаловать в долину');sound(580,.2);
}
const helpHTML='<div class="keys"><span><kbd>WASD</kbd> Движение</span><span><kbd>ПКМ</kbd> Камера</span><span><kbd>ЛКМ / J</kbd> Атака</span><span><kbd>Q</kbd> Класс</span><span><kbd>F</kbd> Парирование</span><span><kbd>Shift</kbd> Рывок</span><span><kbd>Пробел</kbd> Прыжок</span><span><kbd>Ctrl</kbd> Бег</span><span><kbd>R</kbd> Вспышка</span><span><kbd>1</kbd> Лечение</span><span><kbd>E</kbd> Действие</span><span><kbd>I / K</kbd> Сумка / навыки</span></div><p>Парируй удар в момент вспышки красного круга. Успешное парирование оглушает врага. Рывок даёт краткую неуязвимость. Попадания заряжают вспышку. Колесо меняет масштаб.</p>';
function openModal(kind){
  modalKind=kind;paused=true;keys={};mouseDown=false;drag=false;renderModal();$('#modal').classList.add('on')
}
function closeModal(){
  $('#modal').classList.remove('on');modalKind='';paused=!state.started
}
function button(txt,cmd,cls='secondary'){return '<button class="'+cls+'" data-cmd="'+cmd+'">'+txt+'</button>'}
function renderModal(){
  let html='',kind=modalKind;
  if(kind==='help'){html='<div class="eyebrow">Справка</div><h2>Управление</h2>'+helpHTML}
  if(kind==='pause'){
    html='<div class="eyebrow">Приключение приостановлено</div><h2>Пауза</h2>'+
      button('Продолжить','close','primary')+button(state.muted?'Звук выключен':'Звук включён','mute')+
      button('Управление','help')+button('В главное меню','menu')
  }
  if(kind==='bag'){
    html='<div class="eyebrow">Снаряжение</div><h2>Сумка реликвий</h2><p>Можно надеть по одной реликвии каждого типа.</p>';
    if(!state.inventory.length)html+='<p>Побеждай хранителей и собирай звёздные осколки, чтобы найти реликвии.</p>';
    for(let id of state.inventory){
      let r=relics.find(x=>x.id===id);if(!r)continue;
      let eq=state.equipped[r.slot]===id;
      html+='<div class="item"><div><b style="color:#'+r.color.toString(16)+'">'+r.name+'</b><small>'+r.desc+'</small></div>'+button(eq?'Снять':'Надеть','equip:'+id,eq?'primary':'secondary')+'</div>'
    }
  }
  if(kind==='skills'){
    html='<div class="eyebrow">Развитие</div><h2>Дерево навыков</h2><p>Свободные очки · '+state.points+'</p>';
    let nodes=[['power','Сила света','+3 к атаке за ранг'],['focus','Средоточие','+3 к магии, −6% перезарядки за ранг'],['vigor','Стойкость','+10 здоровья и +0,12 скорости за ранг']];
    for(let [id,name,desc] of nodes){
      let rank=state.skills[id];html+='<div class="item"><div><b>'+name+' · '+rank+'/3</b><small>'+desc+'</small></div>'+
        (rank<3&&state.points>0?button('+ Ранг','skill:'+id,'primary'):'<small>—</small>')+'</div>'
    }
  }
  if(kind==='shop'){
    html='<div class="eyebrow">Лира · площадь</div><h2>Лавка хранительницы</h2><p>Монет · '+player.coins+' · Зелья · '+player.potions+'/5</p>'+
      '<div class="item"><div><b>Зелье света</b><small>Восстанавливает 55 здоровья</small></div>'+button('20 монет','buy','primary')+'</div>'
  }
  if(kind==='victory'){
    html='<div class="eyebrow">История завершена</div><h2>Рассвет возвращён</h2><p>Буря утихла. Долина снова свободна, и её дороги открыты.</p>'+
      button('Исследовать долину','explore','primary')+button('В главное меню','menu')
  }else html+=button('Закрыть','close');
  $('#modalCard').innerHTML=html
}
$('#modalCard').addEventListener('click',e=>{
  let b=e.target.closest('[data-cmd]');if(!b)return;
  let [cmd,id]=b.dataset.cmd.split(':');
  if(cmd==='close'){closeModal();return}
  if(cmd==='menu'){save();location.reload();return}
  if(cmd==='help'){openModal('help');return}
  if(cmd==='mute'){state.muted=!state.muted;save();renderModal();return}
  if(cmd==='equip'){
    let r=relics.find(x=>x.id===id);if(!r||!state.inventory.includes(id))return;
    if(state.equipped[r.slot]===id)delete state.equipped[r.slot];else state.equipped[r.slot]=id;
    refreshStats();save();renderModal();return
  }
  if(cmd==='skill'&&Object.hasOwn(state.skills,id)&&state.points>0&&state.skills[id]<3){
    state.skills[id]++;state.points--;refreshStats();save();renderModal();return
  }
  if(cmd==='buy'){
    if(player.coins>=20&&player.potions<5){player.coins-=20;player.potions++;save();renderModal()}
    else toast('Недостаточно монет или сумка полна');return
  }
  if(cmd==='explore'){
    player.x=0;player.z= -32;camReady=false;closeModal();save();return
  }
});
function victory(){openModal('victory')}
document.querySelectorAll('[data-class]').forEach(b=>b.onclick=()=>{
  selected=b.dataset.class;document.querySelectorAll('[data-class]').forEach(x=>x.classList.toggle('selected',x===b))
});
$('#new').onclick=()=>start(false);$('#continue').onclick=()=>start(true);$('#help').onclick=()=>openModal('help');
$('#bag').onclick=()=>openModal('bag');$('#skills').onclick=()=>openModal('skills');$('#pause').onclick=()=>openModal('pause');
const actions={attack,magic:cast,parry,dash,ult:ultimate,heal,use,jump};
document.querySelectorAll('[data-act]').forEach(b=>{
  b.addEventListener('pointerdown',e=>{e.preventDefault();e.stopPropagation();actions[b.dataset.act]?.()})
});
document.querySelectorAll('[data-move]').forEach(b=>{
  b.addEventListener('pointerdown',e=>{e.preventDefault();keys[b.dataset.move]=true;b.setPointerCapture(e.pointerId)});
  b.addEventListener('pointerup',()=>keys[b.dataset.move]=false);
  b.addEventListener('pointercancel',()=>keys[b.dataset.move]=false)
});
// A rotating mill, colored grove trees and crystal outcrops.
const mill=node('mill'),mx=-20,mz=24,my=height(mx,mz);
mill.position.set(mx,my,mz);
box(mill,0,.2,0,6.6,.4,6.6,0x92816d);
for(let j=0;j<6;j++)box(mill,0,.85+j*.92,0,5.7-j*.42,.94,5.7-j*.42,j%2?0xe5c188:0xeacb95);
for(let j=0;j<4;j++)box(mill,0,6.05+j*.38,0,4.7-j*1.1,.42,4.7-j*1.1,0xb85e49);
box(mill,0,1.05,2.9,1.3,2,.15,0x78513a);solid(mx,mz,3.4,3.4);
const rotor=node('rotor',mill);rotor.position.set(0,4.25,3.05);
box(rotor,0,0,.15,.65,.65,.55,0x83573d);
for(let j=0;j<4;j++){
  let a=node('blade',rotor);a.rotation.z=j*Math.PI/2;
  box(a,0,1.85,0,.18,3.5,.18,0x81573d);box(a,.44,2.25,0,.75,2.35,.13,0xe9d9a8);
  for(let k=0;k<4;k++)box(a,.44,1.25+k*.64,.09,.83,.09,.09,0x8e6949);
}
for(let p of camps){
  for(let j=0;j<7;j++){
    let a=j*Math.PI*2/7,x=p.x+Math.cos(a)*7,z=p.z+Math.sin(a)*7;
    let g=gem(null,x,height(x,z)+.45,z,.25+rnd()*.23,p.color);
    g.rotation.z=(rnd()-.5)*.4
  }
}
for(let i=0;i<24;i++){
  let a=rnd()*Math.PI*2,r=62+rnd()*27,x=Math.cos(a)*r,z=Math.sin(a)*r,y=7+rnd()*18;
  for(let j=0;j<3;j++){
    let o=box(null,x+j*2,y+(j===1?1.1:0),z,4+rnd()*3,1.5+rnd()*1.5,3+rnd()*3,0xffe6c6);
    o.receiveShadows=false
  }
}
// Rune symbols on the far wall repeat the order of the clue.
for(let i=0;i<3;i++){
  let o=gem(null,(i-1)*2.1,4.5,-90.8,.42,[0x80e5c1,0xffce84,0xaaa1ff][runeOrder[i]]);
  o.rotation.y=Math.PI/4
}
const rainMat=mat(0x9bd5e4,.2);
const rain=B.MeshBuilder.CreateBox('rain',{size:1},scene);
rain.material=rainMat;rain.isPickable=false;
let rainData=new Float32Array(150*16),rainSeeds=Array.from({length:150},()=>[rnd()*44-22,rnd()*16,rnd()*44-22]);
rain.thinInstanceSetBuffer('matrix',rainData,16,false);rain.setEnabled(false);
const rainMatrix=B.Matrix.Identity(),rainScale=V(.025,.55,.025),rainRot=B.Quaternion.RotationAxis(V(0,0,1),-.12);
const rainPos=V(0,0,0);
let weather=false,uiClock=0,lastSky=0;
function atmosphere(dt){
  rotor.rotation.z=elapsed*.18;
  let night=(1-Math.cos(worldTime/150*Math.PI*2))*.5;
  let dark=clamp((night-.32)/.68,0,1);
  let wet=state.started&&player.z> -53&&(worldTime%100)>70;
  if(wet!==weather){weather=wet;rain.setEnabled(wet);if(wet)toast('Над долиной пошёл дождь')}
  if(wet){
    for(let i=0;i<rainSeeds.length;i++){
      let [x,y,z]=rainSeeds[i];
      rainPos.set(player.x+x+((worldTime*1.4)%44),((y-worldTime*12)%16+16)%16+height(player.x,player.z),player.z+z);
      B.Matrix.ComposeToRef(rainScale,rainRot,rainPos,rainMatrix);rainMatrix.copyToArray(rainData,i*16);
    }
    rain.thinInstanceBufferUpdated('matrix')
  }
  if(elapsed-lastSky>.25){
    lastSky=elapsed;hemi.intensity=.69-dark*.34-(wet?.1:0);sun.intensity=.86-dark*.49-(wet?.22:0);
    let h=B.Color3.Lerp(new B.Color3(.9,.73,.55),new B.Color3(.12,.18,.34),dark);
    let z=B.Color3.Lerp(new B.Color3(.27,.57,.72),new B.Color3(.035,.07,.17),dark);
    if(wet){h=new B.Color3(.47,.59,.63);z=new B.Color3(.23,.36,.46)}
    skyMat.setColor3('horizon',h);skyMat.setColor3('zenith',z);
    scene.fogColor=B.Color3.Lerp(new B.Color3(.72,.79,.76),new B.Color3(.22,.29,.40),dark);
    scene.fogDensity=wet?.015:.008;
  }
  if(state.started){
    sun.position.set(player.x-23,48,player.z+20);
    sun.orthoLeft=-42;sun.orthoRight=42;sun.orthoTop=42;sun.orthoBottom=-42
  }
}
const aim=V(0,0,0),desired=V(0,0,0),look=V(0,0,0);
function cameraUpdate(dt){
  let y=height(player.x,player.z)+player.jump;
  if(!state.started){
    desired.set(8+Math.sin(elapsed*.15)*1.2,8.2,39);look.set(0,1.35,20)
  }else{
    desired.set(player.x+Math.sin(yaw)*Math.cos(pitch)*zoom,y+1.7+Math.sin(pitch)*zoom,player.z+Math.cos(yaw)*Math.cos(pitch)*zoom);
    look.set(player.x-Math.sin(yaw)*1.1,y+1.35,player.z-Math.cos(yaw)*1.1);
    // Pull the camera forward if a house or a tree obstructs the view.
    let f=1;
    if(player.z> -53)for(let k=2;k<10;k++){
      let t=k/10,x=look.x+(desired.x-look.x)*t,z=look.z+(desired.z-look.z)*t,yy=look.y+(desired.y-look.y)*t;
      if(colliders.some(p=>Math.abs(x-p.x)<p.a&&Math.abs(z-p.z)<p.c&&yy<height(p.x,p.z)+4.5)){f=Math.max(.22,t-.12);break}
    }
    if(f<1){desired.x=look.x+(desired.x-look.x)*f;desired.y=look.y+(desired.y-look.y)*f;desired.z=look.z+(desired.z-look.z)*f}
  }
  let a=camReady?1-Math.exp(-dt*10):1;
  B.Vector3.LerpToRef(camera.position,desired,a,camera.position);
  if(!camReady){aim.copyFrom(look);camReady=true}else B.Vector3.LerpToRef(aim,look,a,aim);
  camera.setTarget(aim)
}
function aimAt(x,y){
  let rect=canvas.getBoundingClientRect(),ray=scene.createPickingRay(x-rect.left,y-rect.top,B.Matrix.Identity(),camera);
  if(Math.abs(ray.direction.y)<.001)return;
  let t=(height(player.x,player.z)-ray.origin.y)/ray.direction.y;
  if(t>0){let p=ray.origin.add(ray.direction.scale(t));player.dir=Math.atan2(p.x-player.x,p.z-player.z)}
}
canvas.addEventListener('contextmenu',e=>e.preventDefault());
canvas.addEventListener('pointerdown',e=>{
  if(!state.started||paused)return;
  if(e.button===2||e.pointerType==='touch'){drag=true;px=e.clientX;py=e.clientY;canvas.setPointerCapture(e.pointerId)}
  else if(e.button===0){aimAt(e.clientX,e.clientY);mouseDown=true;attack()}
});
canvas.addEventListener('pointermove',e=>{
  if(!drag)return;
  yaw-=(e.clientX-px)*.006;pitch=clamp(pitch+(e.clientY-py)*.004,.18,1.05);px=e.clientX;py=e.clientY
});
addEventListener('pointerup',()=>{mouseDown=false;drag=false});
addEventListener('pointercancel',()=>{mouseDown=false;drag=false});
canvas.addEventListener('wheel',e=>{e.preventDefault();zoom=clamp(zoom+e.deltaY*.012,7,18)},{passive:false});
addEventListener('keydown',e=>{
  let k=e.key.toLowerCase();
  if([' ','arrowup','arrowdown','arrowleft','arrowright','control'].includes(k)&&state.started)e.preventDefault();
  if(e.repeat){if(!paused)keys[k]=true;return}
  if(k==='escape'){
    if(modalKind)closeModal();else if(state.started)openModal('pause');return
  }
  if(!state.started||paused)return;
  if(k==='i'){openModal('bag');return}if(k==='k'){openModal('skills');return}
  keys[k]=true;
  if(k==='e')use();if(k==='q')cast();if(k==='f')parry();if(k==='r')ultimate();
  if(k==='1')heal();if(k==='shift')dash();if(k===' ')jump();if(k==='j')attack();
});
addEventListener('keyup',e=>keys[e.key.toLowerCase()]=false);
addEventListener('blur',()=>{keys={};mouseDown=false;drag=false;if(state.started&&!paused)openModal('pause')});
let mapTimer=0,markerPool=[],lastQuest='';
function mark(txt,x,y,z,cls=''){
  let p=B.Vector3.Project(V(x,y,z),B.Matrix.Identity(),scene.getTransformMatrix(),camera.viewport.toGlobal(engine.getRenderWidth(),engine.getRenderHeight()));
  if(p.z<0||p.z>1||p.x<0||p.y<0||p.x>engine.getRenderWidth()||p.y>engine.getRenderHeight())return;
  let el=markerPool.pop();if(!el){el=document.createElement('div');$('#markers').appendChild(el)}
  el.className='marker '+cls;el.textContent=txt;el.style.left=p.x/engine.getRenderWidth()*innerWidth+'px';
  el.style.top=p.y/engine.getRenderHeight()*innerHeight+'px';el.style.display='block';usedMarkers.push(el)
}
let usedMarkers=[];
function markers(){
  markerPool.push(...usedMarkers);usedMarkers=[];
  if(state.started&&!paused){
    if(state.stage===0)mark('◇ Лира · '+Math.round(dist(player,elderPos))+' м',elderPos.x,height(elderPos.x,elderPos.z)+3,elderPos.z);
    if(state.stage===1){
      camps.forEach((p,i)=>{
        if(!state.found[i]&&dist(player,p)>12)mark('◇ '+p.name+' · '+Math.round(dist(player,p))+' м',p.x,height(p.x,p.z)+5,p.z)
      });
      for(let d of drops)mark('◇ Печать',d.x,height(d.x,d.z)+2,d.z)
    }
    if(state.stage===2)mark('◇ Северные врата',0,height(0,-39)+8,-39);
    if(state.stage===3){
      runePos.forEach((p,i)=>mark('Руна '+['левая','центр','правая'][i],p.x,2.1,p.z));
    }
    if(player.z< -53)mark('◇ Выход',0,2.7,-59);
    if(seedEvent.active&&player.z> -53)mark('✦ Звёздный осколок',seedEvent.x,height(seedEvent.x,seedEvent.z)+2.5,seedEvent.z);
    for(let e of enemies)if(active(e)&&dist(player,e)<15){
      mark((e.stun>0?'Оглушён · ':'')+(e.type==='boss'?'Страж':e.type==='warden'?'Хранитель':'Тень')+' · '+Math.ceil(e.hp),e.x,height(e.x,e.z)+(e.type==='boss'?5:3.1),e.z,'enemy')
    }
  }
  for(let el of markerPool)el.style.display='none'
}
const mapCanvas=$('#map'),ctx=mapCanvas.getContext('2d');
let mapBase=document.createElement('canvas');mapBase.width=160;mapBase.height=160;
let dungeonBase=document.createElement('canvas');dungeonBase.width=160;dungeonBase.height=160;
function mapCoord(x,z,dungeon=false){
  return dungeon?[80+x*5.2,150-( -z-58)*4.3]:[80+x*1.52,80+z*1.52]
}
{
  let c=mapBase.getContext('2d');c.fillStyle='#387581';c.fillRect(0,0,160,160);
  for(let x=-50;x<=50;x+=2)for(let z=-50;z<=50;z+=2)if(island(x,z)){
    let [a,b]=mapCoord(x-1,z-1);c.fillStyle=road(x,z)?'#c5a77c':z< -17?'#82938c':'#80aa70';c.fillRect(a,b,3.2,3.2)
  }
  c.fillStyle='#83634c';for(let [x,z] of [[-10,23],[10,23],[-10,11],[10,10]]){
    let [a,b]=mapCoord(x-3,z-2);c.fillRect(a,b,9,7)
  }
  c=dungeonBase.getContext('2d');c.fillStyle='#25384c';c.fillRect(0,0,160,160);
  c.fillStyle='#63728a';c.fillRect(17,10,126,140);c.strokeStyle='#a5afbe';c.lineWidth=3;c.strokeRect(17,10,126,140)
}
function drawMap(){
  let dungeon=player.z< -53;ctx.clearRect(0,0,160,160);ctx.save();ctx.beginPath();ctx.arc(80,80,80,0,Math.PI*2);ctx.clip();
  ctx.drawImage(dungeon?dungeonBase:mapBase,0,0);
  function dot(x,z,col,r){let [a,b]=mapCoord(x,z,dungeon);ctx.beginPath();ctx.arc(a,b,r,0,Math.PI*2);ctx.fillStyle=col;ctx.fill()}
  if(dungeon){runePos.forEach(p=>dot(p.x,p.z,'#ffe093',3));dot(0,-87,'#f99e8d',4)}
  else{
    if(state.stage===0)dot(elderPos.x,elderPos.z,'#ffe093',4);
    if(state.stage===1)camps.forEach((p,i)=>{if(!state.claimed[i])dot(p.x,p.z,'#ffe093',3.5)});
    if(state.stage>=2)dot(0,-36,'#ffe093',4);
    if(seedEvent.active)dot(seedEvent.x,seedEvent.z,'#f3a5ff',4)
  }
  let [x,y]=mapCoord(player.x,player.z,dungeon);
  ctx.translate(x,y);ctx.rotate(Math.PI-player.dir);ctx.beginPath();ctx.moveTo(0,-6);ctx.lineTo(5,5);ctx.lineTo(0,2);ctx.lineTo(-5,5);ctx.closePath();
  ctx.fillStyle='#fff4c9';ctx.strokeStyle='#20343b';ctx.lineWidth=1.5;ctx.fill();ctx.stroke();ctx.restore()
}
function hud(){
  let q=state.stage+':'+state.runeStep+':'+state.claimed.join(',');
  if(q!==lastQuest){quest();lastQuest=q}
  $('#bossbar').classList.toggle('on',state.stage===4&&player.z< -53);
  $('#hp').style.width=player.hp/player.max*100+'%';$('#hpText').textContent=Math.ceil(player.hp)+' / '+player.max;
  $('#st').style.width=player.st+'%';$('#en').style.width=player.energy+'%';
  $('#xp').style.width=player.xp/(player.level*65)*100+'%';$('#level').textContent='Ур. '+player.level;
  $('#coins').textContent='◈ '+player.coins+' монет · ✚ '+player.potions+' зелий';
  $('#bossHp').style.width=boss.hp/boss.max*100+'%';$('#bossName').textContent='Страж Бездны · фаза '+boss.phase;
  $('[data-act="ult"]').classList.toggle('ready',player.energy>=100);
  $('[data-act="magic"]').classList.toggle('off',classCD>0);
  $('[data-act="parry"]').classList.toggle('ready',player.parry>0);
  let dir=['N','NE','E','SE','S','SW','W','NW'][((Math.round(yaw/(Math.PI/4))%8)+8)%8];
  $('#compass').textContent=dir+' · ◇ · '+(weather?'Дождь':Math.cos(worldTime/150*Math.PI*2)<0?'Ночь':'День');
  let hint=dist(player,elderPos)<3.3&&player.z> -53?'E · Лира':
    state.stage>=2&&dist(player,gatePos)<5?'E · Открыть врата':
    drops.some(d=>dist(player,d)<2.2)?'E · Забрать печать':
    seedEvent.active&&dist(player,seedEvent)<2.7?'E · Забрать осколок':
    player.z< -53&&dist(player,{x:0,z:-59})<2.8?'E · Выход':
    state.stage===3&&runePos.some(p=>dist(player,p)<2.3)?'E · Активировать руну':'';
  $('#hint').textContent=hint;$('#hint').classList.toggle('on',!!hint&&!paused);
  if(elapsed>toastUntil)$('#toast').classList.remove('on');
  if(elapsed>dialogueUntil)$('#dialogue').classList.remove('on');
  mapTimer+=.016;if(mapTimer>.16){drawMap();mapTimer=0}
}
let last=performance.now();
engine.runRenderLoop(()=>{
  let now=performance.now(),dt=Math.min(.05,Math.max(0,(now-last)/1000));last=now;elapsed+=dt;
  if(state.started&&!paused){
    worldTime+=dt;tick(dt);saveTimer+=dt;
    if(saveTimer>6){saveTimer=0;save()}
  }
  atmosphere(dt);cameraUpdate(dt);animate(paused?0:dt);
  scene.render();
  if(state.started){hud();markers()}
});
addEventListener('resize',()=>engine.resize());
quest();
