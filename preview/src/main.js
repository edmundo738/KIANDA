import * as THREE from 'three/webgpu';
import { WebGLRenderer } from 'three';
import './style.css';

const root = document.querySelector('#render-root');
const textureLoader = new THREE.TextureLoader();
const tex = (path) => new Promise((resolve) => textureLoader.load(path, image => {
  image.colorSpace = THREE.SRGBColorSpace;
  image.magFilter = THREE.NearestFilter;
  image.minFilter = THREE.NearestFilter;
  resolve(image);
}, undefined, () => resolve(null)));
const [farmerTex, cropSeedling, cropGrowing, cropRipe, baobabTex, grassTex, tilledTex, wateredTex] = await Promise.all([
  '/farm-assets/farmer.png', '/farm-assets/millet_seedling.png', '/farm-assets/millet_growing.png',
  '/farm-assets/millet_ripe.png', '/farm-assets/baobab.png', '/farm-assets/grass.png',
  '/farm-assets/tilled.png', '/farm-assets/watered.png'
].map(tex));

const scene = new THREE.Scene();
scene.background = new THREE.Color('#91b68b');
scene.fog = new THREE.Fog('#91b68b', 20, 48);
const camera = new THREE.PerspectiveCamera(35, 1, .1, 100);
camera.position.set(9, 12, 13);
camera.lookAt(0, 0, 0);
const ambient = new THREE.HemisphereLight('#fff2d1', '#3c563a', 2.25); scene.add(ambient);
const sun = new THREE.DirectionalLight('#ffe0a3', 2.7); sun.position.set(-8, 14, 9); scene.add(sun);

let renderer, rendererMode = 'A INICIAR GPU';
try {
  renderer = new THREE.WebGPURenderer({ antialias: true, alpha: false, powerPreference: 'high-performance' });
  await renderer.init();
  rendererMode = 'WEBGPU';
} catch (err) {
  console.warn('WebGPU unavailable; using WebGL fallback for this browser.', err);
  renderer?.dispose?.();
  renderer = new WebGLRenderer({ antialias: true, alpha: false, powerPreference: 'high-performance' });
  rendererMode = 'WEBGL · FALLBACK';
}
renderer.setPixelRatio(Math.min(devicePixelRatio, 1.5));
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.1;
root.appendChild(renderer.domElement);

const cellMeshes = new Map(), cropMeshes = new Map(), remoteMeshes = new Map();
const plotStates = new Map();
const player = { id: null, name: 'Kiala', x: 0, z: 4, facing: 0, speed: 3.35, energy: 100, seeds: 12, coins: 120, tool: 'hoe' };
let lastNetwork = 0, socket = null, chatOpen = false;
const cellKey = (x,z) => `${x},${z}`;
const worldGroup = new THREE.Group(); scene.add(worldGroup);

const tileGeo = new THREE.PlaneGeometry(1,1);
tileGeo.rotateX(-Math.PI/2);
function tileMaterial(image) { return new THREE.MeshStandardMaterial({ map:image, color:'#ffffff', roughness:1, transparent:false }); }
const grassMat = tileMaterial(grassTex), tilledMat = tileMaterial(tilledTex), wetMat = tileMaterial(wateredTex);
const plainMat = new THREE.MeshStandardMaterial({color:'#617f4e',roughness:1});
for (let x=-9;x<=9;x++) for(let z=-9;z<=9;z++) {
  const mesh = new THREE.Mesh(tileGeo, grassTex ? grassMat : plainMat);
  mesh.position.set(x,0,z); mesh.receiveShadow=true; mesh.userData.cell={x,z};
  worldGroup.add(mesh); cellMeshes.set(cellKey(x,z),mesh);
}
const meadow = new THREE.Mesh(new THREE.PlaneGeometry(80,80), new THREE.MeshStandardMaterial({color:'#526f45',roughness:1}));
meadow.rotation.x=-Math.PI/2; meadow.position.y=-.055; scene.add(meadow);
// Distant fence and paddock entrance form a visible playable boundary, not a void edge.
const woodMat = new THREE.MeshStandardMaterial({color:'#75523a',roughness:1});
function fence(x,z,length,alongX=true){
  for(let i=0;i<=length;i++){const post=new THREE.Mesh(new THREE.BoxGeometry(.12,.75,.12),woodMat);post.position.set(x+(alongX?i:0),.37,z+(alongX?0:i));scene.add(post);}
  for(const y of [.3,.58]){const rail=new THREE.Mesh(new THREE.BoxGeometry(alongX?length+.1:.08,.09,alongX?.08:length+.1),woodMat);rail.position.set(x+(alongX?length/2:0),y,z+(alongX?0:length/2));scene.add(rail);}
}
fence(-8,-7,16,true);fence(-8,7,16,true);fence(-8,-7,14,false);fence(8,-7,14,false);
// Billboards are fixed upright and turn to the camera; authored assets use transparent alpha.
const spriteMat = (image) => new THREE.MeshBasicMaterial({map:image, transparent:true, alphaTest:.04, side:THREE.DoubleSide, depthWrite:false});
function billboard(image,w,h){const mesh=new THREE.Mesh(new THREE.PlaneGeometry(w,h),spriteMat(image));mesh.castShadow=false;return mesh;}
function addTree(x,z,scale=1){if(!baobabTex)return;const tree=billboard(baobabTex,1.6*scale,2.15*scale);tree.position.set(x,1.08*scale,z);tree.userData.isTree=true;scene.add(tree);}
[[-7,-5,1],[-5,-6,.85],[7,-5,1.15],[6,6,1.05],[-7,5,.9],[-3,-8,.82],[3,-8,1.1]].forEach(([x,z,s])=>addTree(x,z,s));
// Shared farm rows: five by three plots, each clickable from nearby.
const plotCells=[];
for(let z=-1;z<=1;z++)for(let x=-2;x<=2;x++)plotCells.push({x,z});
for(const c of plotCells){const mesh=cellMeshes.get(cellKey(c.x,c.z));if(mesh){mesh.material=grassMat;mesh.userData.farmPlot=true;}}
// Local avatar and a softly grounded contact shadow.
const avatar=billboard(farmerTex,.82,1.23);scene.add(avatar);
const shadow=new THREE.Mesh(new THREE.CircleGeometry(.3,20),new THREE.MeshBasicMaterial({color:'#1a2519',transparent:true,opacity:.35,depthWrite:false}));shadow.rotation.x=-Math.PI/2;shadow.position.y=.012;scene.add(shadow);
function makeNameTexture(name,color='#fff1c0'){
  const canvas=document.createElement('canvas');canvas.width=256;canvas.height=64;const ctx=canvas.getContext('2d');
  ctx.fillStyle='rgba(24,34,27,.82)';ctx.beginPath();ctx.roundRect(20,9,216,44,12);ctx.fill();ctx.font='bold 25px system-ui';ctx.textAlign='center';ctx.fillStyle=color;ctx.fillText(name.slice(0,16),128,39);
  const t=new THREE.CanvasTexture(canvas);t.colorSpace=THREE.SRGBColorSpace;t.minFilter=THREE.NearestFilter;return t;
}
const localName=new THREE.Mesh(new THREE.PlaneGeometry(.9,.22),new THREE.MeshBasicMaterial({map:makeNameTexture(player.name),transparent:true,depthWrite:false}));scene.add(localName);

function setPlot(plot){plotStates.set(plot.key,plot.state);const [x,z]=plot.key.split(',').map(Number);const tile=cellMeshes.get(cellKey(x,z));if(!tile)return;
  tile.material=plot.state==='watered'?wetMat:(plot.state==='grass'?grassMat:tilledMat);
  const old=cropMeshes.get(plot.key);if(old){scene.remove(old);old.geometry.dispose();old.material.dispose();cropMeshes.delete(plot.key);}
  const cropImage=(plot.state==='seeded'||plot.state==='watered')?cropSeedling:(plot.state==='growing'?cropGrowing:(plot.state==='ripe'?cropRipe:null));
  if(cropImage){const crop=billboard(cropImage,.66,plot.state==='ripe'?.74:.58);crop.position.set(x,.35,z);scene.add(crop);cropMeshes.set(plot.key,crop);}
}
function plotAction(x,z){const key=cellKey(x,z);if(!plotCells.some(p=>p.x===x&&p.z===z)){toast('Esse talhão fica fora da área de cultivo.');return;}
  const state=plotStates.get(key)||'grass';let next=state;
  if(player.tool==='hoe'&&state==='grass'){if(player.energy<5){toast('Estás sem energia. Descansa um pouco.');return;}player.energy-=5;next='tilled';toast('Terra preparada. Agora escolhe sementes.');}
  else if(player.tool==='seed'&&(state==='tilled'||state==='grass')){if(state==='grass'){next='tilled';}if(player.seeds<1){toast('Acabaram as sementes de milho-miúdo.');return;}player.seeds--;next='seeded';toast('Semente plantada — rega-a para crescer.');}
  else if(player.tool==='water'&&(state==='seeded'||state==='growing')){if(player.energy<3){toast('Energia baixa para regar.');return;}player.energy-=3;next='watered';toast('Regado! A quinta toda verá crescer.');}
  else if(player.tool==='harvest'&&state==='ripe'){next='tilled';player.seeds+=2;player.coins+=8;toast('Colheita recolhida · +8 moedas e 2 sementes.');}
  else {toast(state==='ripe'?'Seleciona COLHER para recolher.':state==='watered'?'Este canteiro já foi regado.':'Escolhe a ferramenta certa para este talhão.');return;}
  const plot={key,state:next,crop:'millet',wateredAt:next==='watered'?Date.now():null,updatedAt:Date.now()};setPlot(plot);send({type:'plot',...plot});updateHud();
}
const raycaster=new THREE.Raycaster();const pointer=new THREE.Vector2();
renderer.domElement.addEventListener('contextmenu',event=>event.preventDefault());
renderer.domElement.addEventListener('pointerdown',event=>{
  if(event.button!==0)return;
  const rect=renderer.domElement.getBoundingClientRect();pointer.x=(event.clientX-rect.left)/rect.width*2-1;pointer.y=-(event.clientY-rect.top)/rect.height*2+1;raycaster.setFromCamera(pointer,camera);
  const hits=raycaster.intersectObjects([...cellMeshes.values()],false);if(!hits.length)return;const {x,z}=hits[0].object.userData.cell;
  if(Math.hypot(x-player.x,z-player.z)>2.1){toast('Aproxima-te mais do talhão.');return;}plotAction(x,z);
});

function updateHud(){document.querySelector('#seed-count').textContent=player.seeds;document.querySelector('#coins').textContent=player.coins;document.querySelector('#energy-count').textContent=Math.round(player.energy);document.querySelector('#energy-bar').style.width=`${player.energy}%`;const count=[...plotStates.values()].filter(s=>['seeded','watered','growing','ripe'].includes(s)).length;document.querySelector('#quest-progress').textContent=`${Math.min(3,count)} / 3 talhões semeados`;document.querySelector('#player-name').textContent=player.name.toUpperCase();}
let toastTimer;function toast(text){const el=document.querySelector('#toast');el.textContent=text;el.classList.add('show');clearTimeout(toastTimer);toastTimer=setTimeout(()=>el.classList.remove('show'),1900);}
function send(obj){if(socket?.readyState===WebSocket.OPEN)socket.send(JSON.stringify(obj));}
function connect(name){player.name=name.slice(0,18)||'Kiala';document.querySelector('#player-name').textContent=player.name.toUpperCase();const wsProto=location.protocol==='https:'?'wss:':'ws:';socket=new WebSocket(`${wsProto}//${location.host}/multiplayer`);
  socket.addEventListener('open',()=>{document.querySelector('#connection-label').textContent='QUINTA PARTILHADA · ONLINE';socket.send(JSON.stringify({type:'join',name:player.name}));});
  socket.addEventListener('close',()=>{document.querySelector('#connection-label').textContent='REDE DESLIGADA · A TENTAR…';setTimeout(()=>{if(!socket||socket.readyState===WebSocket.CLOSED)connect(player.name);},2200);});
  socket.addEventListener('error',()=>document.querySelector('#connection-label').textContent='SEM LIGAÇÃO À SALA');
  socket.addEventListener('message',event=>{let msg;try{msg=JSON.parse(event.data);}catch{return;}
    if(msg.type==='welcome'){player.id=msg.id;for(const p of msg.state.players){if(p.id!==player.id)upsertRemote(p);}for(const plot of msg.state.plots)setPlot(plot);document.querySelector('#connection-label').textContent='QUINTA PARTILHADA · ONLINE';updatePlayerCount();}
    if(msg.type==='player_joined'||msg.type==='player_updated')upsertRemote(msg.player);
    if(msg.type==='player_left'){const remote=remoteMeshes.get(msg.id);if(remote){scene.remove(remote.group);remoteMeshes.delete(msg.id);}updatePlayerCount();}
    if(msg.type==='move'){if(msg.player.id!==player.id)upsertRemote(msg.player);}
    if(msg.type==='plot')setPlot(msg.plot);
    if(msg.type==='chat')addChat(`${msg.name}: ${msg.text}`);
  });
}
function upsertRemote(p){if(!p?.id||p.id===player.id)return;let entry=remoteMeshes.get(p.id);if(!entry){const sprite=billboard(farmerTex,.82,1.23);const label=new THREE.Mesh(new THREE.PlaneGeometry(.95,.23),new THREE.MeshBasicMaterial({map:makeNameTexture(p.name,'#d5ecb0'),transparent:true,depthWrite:false}));entry={group:new THREE.Group(),sprite,label};entry.group.add(sprite,label);scene.add(entry.group);remoteMeshes.set(p.id,entry);}entry.group.position.set(p.x,.0,p.z);entry.sprite.position.y=.62;entry.sprite.quaternion.copy(camera.quaternion);entry.label.position.set(0,1.38,0);entry.label.quaternion.copy(camera.quaternion);updatePlayerCount();}
function updatePlayerCount(){const n=1+remoteMeshes.size;document.querySelector('#player-count').textContent=`${n} ${n===1?'JOGADOR':'JOGADORES'}`;}
function addChat(text){const log=document.querySelector('#chat-log');const line=document.createElement('div');line.textContent=text;log.append(line);while(log.children.length>3)log.firstChild.remove();}

const keys=new Set();let moveBroadcastAt=0;
window.addEventListener('keydown',event=>{const key=event.key.toLowerCase();if([' ','arrowup','arrowdown','arrowleft','arrowright'].includes(key))event.preventDefault();
  if(document.activeElement===document.querySelector('#chat-input'))return;
  keys.add(key);if('1234'.includes(key)){const tool=['hoe','seed','water','harvest'][Number(key)-1];selectTool(tool);}if(key===' '){const near=[...plotStates.entries()].find(([k,s])=>s==='ripe'&&Math.hypot(Number(k.split(',')[0])-player.x,Number(k.split(',')[1])-player.z)<1.7);if(near){const [x,z]=near[0].split(',').map(Number);selectTool('harvest');plotAction(x,z);}}
  if(key==='enter'){chatOpen=!chatOpen;document.querySelector('#chat-panel').classList.toggle('chat-open',chatOpen);if(chatOpen)document.querySelector('#chat-input').focus();}
});window.addEventListener('keyup',event=>keys.delete(event.key.toLowerCase()));
function selectTool(tool){player.tool=tool;document.querySelectorAll('.tool').forEach(btn=>btn.classList.toggle('active',btn.dataset.tool===tool));}
document.querySelectorAll('.tool').forEach(btn=>btn.addEventListener('click',()=>selectTool(btn.dataset.tool)));
document.querySelector('#chat-form').addEventListener('submit',e=>{e.preventDefault();const input=document.querySelector('#chat-input');const text=input.value.trim();if(text){send({type:'chat',text});addChat(`Tu: ${text}`);input.value='';}chatOpen=false;document.querySelector('#chat-panel').classList.remove('chat-open');renderer.domElement.focus();});
document.querySelector('#name-input').value=localStorage.getItem('terra-viva-name')||'Kiala';
function enterFarm(name){const clean=name.trim().slice(0,18)||'Kiala';localStorage.setItem('terra-viva-name',clean);connect(clean);document.querySelector('#join-overlay').classList.add('hidden');}
document.querySelector('#join-button').addEventListener('click',()=>enterFarm(document.querySelector('#name-input').value));
document.querySelector('#name-button').addEventListener('click',()=>{document.querySelector('#join-overlay').classList.remove('hidden');document.querySelector('#name-input').focus();});
// Show a playable farm immediately instead of leaving the scene hidden behind a title screen.
enterFarm(document.querySelector('#name-input').value);

const clock=new THREE.Clock();function resize(){const w=root.clientWidth,h=root.clientHeight;if(!w||!h)return;renderer.setSize(w,h,false);camera.aspect=w/h;camera.updateProjectionMatrix();}new ResizeObserver(resize).observe(root);resize();
function animate(){const dt=Math.min(clock.getDelta(),.05);camera.position.lerp(new THREE.Vector3(player.x+9,12,player.z+13),1-Math.exp(-5*dt));camera.lookAt(player.x,0,player.z);const forward=(keys.has('w')||keys.has('arrowup')?1:0)-(keys.has('s')||keys.has('arrowdown')?1:0);const side=(keys.has('d')||keys.has('arrowright')?1:0)-(keys.has('a')||keys.has('arrowleft')?1:0);const input=new THREE.Vector2(side,forward);if(input.lengthSq()>1)input.normalize();player.x=THREE.MathUtils.clamp(player.x+input.x*player.speed*dt,-7,7);player.z=THREE.MathUtils.clamp(player.z-input.y*player.speed*dt,-6,6);avatar.position.set(player.x,.62,player.z);avatar.quaternion.copy(camera.quaternion);shadow.position.set(player.x,.012,player.z);localName.position.set(player.x,1.38,player.z);localName.quaternion.copy(camera.quaternion);
  if(Date.now()-moveBroadcastAt>120){send({type:'move',x:player.x,z:player.z,facing:player.facing});moveBroadcastAt=Date.now();}
  for(const entry of remoteMeshes.values()){entry.sprite.quaternion.copy(camera.quaternion);entry.label.quaternion.copy(camera.quaternion);}
  if(rendererMode==='WEBGPU')document.querySelector('#gpu-label').textContent='WEBGPU';
  renderer.render(scene,camera);
}
renderer.setAnimationLoop(animate);
document.querySelector('#gpu-label').textContent=rendererMode;
