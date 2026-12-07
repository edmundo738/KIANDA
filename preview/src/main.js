import * as THREE from 'three';
import './style.css';
import frontUrl from '../../art/prototype/hero/front.png?url';
import backUrl from '../../art/prototype/hero/back.png?url';
import leftUrl from '../../art/prototype/hero/profile_left.png?url';
import rightUrl from '../../art/prototype/hero/profile_right.png?url';
import walk0Url from '../../art/generated/kiala/walk_front_00.png?url';
import walk1Url from '../../art/generated/kiala/walk_front_01.png?url';
import walk2Url from '../../art/generated/kiala/walk_front_02.png?url';
import walk3Url from '../../art/generated/kiala/walk_front_03.png?url';
import walk4Url from '../../art/generated/kiala/walk_front_04.png?url';
import walk5Url from '../../art/generated/kiala/walk_front_05.png?url';
import attack0Url from '../../art/generated/kiala/attack_front_00.png?url';
import attack1Url from '../../art/generated/kiala/attack_front_01.png?url';
import attack2Url from '../../art/generated/kiala/attack_front_02.png?url';
import attack3Url from '../../art/generated/kiala/attack_front_03.png?url';

const mount = document.querySelector('#viewport');
const scene = new THREE.Scene();
scene.background = new THREE.Color('#71877a');
scene.fog = new THREE.FogExp2('#71877a', 0.021);
const camera = new THREE.PerspectiveCamera(43, 1, 0.1, 120);
let yaw = 0.22, pitch = 0.38, distance = 10.6;
const renderer = new THREE.WebGLRenderer({antialias:true, alpha:false});
renderer.setPixelRatio(Math.min(devicePixelRatio, 1.7));
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.17;
renderer.outputColorSpace = THREE.SRGBColorSpace;
mount.appendChild(renderer.domElement);
const hemi = new THREE.HemisphereLight(0xdde5cb, 0x394438, 2.15); scene.add(hemi);
const sun = new THREE.DirectionalLight(0xffd29a, 3.1); sun.position.set(-7,12,8); sun.castShadow=true; sun.shadow.mapSize.set(1024,1024); sun.shadow.camera.left=-16;sun.shadow.camera.right=16;sun.shadow.camera.top=16;sun.shadow.camera.bottom=-16;scene.add(sun);
const fill = new THREE.DirectionalLight(0xa1c2ad, .75);fill.position.set(6,6,-8);scene.add(fill);

function mat(color,rough=1){return new THREE.MeshStandardMaterial({color,roughness:rough});}
const ground = new THREE.Mesh(new THREE.PlaneGeometry(80,80),mat('#59674a'));ground.rotation.x=-Math.PI/2;ground.receiveShadow=true;scene.add(ground);
const grid = new THREE.GridHelper(42,42,'#9d9e70','#7c8964');grid.position.y=.012;grid.material.transparent=true;grid.material.opacity=.16;scene.add(grid);
function box(name,x,y,z,sx,sy,sz,color){const m=new THREE.Mesh(new THREE.BoxGeometry(sx,sy,sz),mat(color));m.name=name;m.position.set(x,y+sy/2,z);m.castShadow=true;m.receiveShadow=true;scene.add(m);return m;}
// A small, readable forest clearing greybox with softly colored stones and tree forms.
box('stone west',-5.4,0,-2.7,1.8,1.55,1.4,'#79654d');box('stone east',5.2,0,-3.3,2.0,1.1,1.4,'#857153');
function tree(x,z,s=1){const trunk=new THREE.Mesh(new THREE.CylinderGeometry(.15*s,.25*s,2.2*s,7),mat('#59412c'));trunk.position.set(x,1.1*s,z);trunk.castShadow=true;scene.add(trunk);const crown=new THREE.Mesh(new THREE.IcosahedronGeometry(1.25*s,1),mat('#43583f'));crown.position.set(x,2.6*s,z);crown.scale.set(1,.95,.9);crown.castShadow=true;scene.add(crown);const crown2=new THREE.Mesh(new THREE.IcosahedronGeometry(.8*s,1),mat('#60704a'));crown2.position.set(x+.48*s,2.9*s,z+.08*s);crown2.castShadow=true;scene.add(crown2);}
tree(-8,-2,1.18);tree(8,-1,1.35);tree(-7,5,.9);tree(7,5,1.1);tree(-3,-8,.95);tree(4,-9,1.18);
// Path ribbon and ritual stones give the blockout a landmark and an implied route.
const pathMat=mat('#94845d');const path=new THREE.Mesh(new THREE.PlaneGeometry(3.5,18),pathMat);path.rotation.x=-Math.PI/2;path.position.set(0,.02,-8);scene.add(path);
for(let i=0;i<5;i++){const a=i*Math.PI*2/5;const p=box('standing stone',Math.cos(a)*3.5,0,Math.sin(a)*3.5,0.38,1.45+(i%2)*.5,.36,'#877153');p.rotation.y=-a;}
// Training straw dummy: target has a visible HP bar in the HUD.
const dummy=new THREE.Group();dummy.position.set(1.05,0,-2.35);scene.add(dummy);
const post=new THREE.Mesh(new THREE.CylinderGeometry(.13,.18,2.3,8),mat('#67462f'));post.position.y=1.13;post.castShadow=true;dummy.add(post);
const bale=new THREE.Mesh(new THREE.BoxGeometry(.88,.72,.52),mat('#aa8c53'));bale.position.y=1.52;bale.castShadow=true;bale.receiveShadow=true;dummy.add(bale);
const seal=new THREE.Mesh(new THREE.CylinderGeometry(.27,.27,.05,12),mat('#985f3d'));seal.rotation.x=Math.PI/2;seal.position.set(0,1.54,.29);dummy.add(seal);
for(const [x,ang] of [[-.46,-.2],[.46,.2]]){const arm=new THREE.Mesh(new THREE.CylinderGeometry(.07,.09,.86,7),mat('#735034'));arm.position.set(x,1.34,0);arm.rotation.z=ang;dummy.add(arm);}
const head=new THREE.Mesh(new THREE.SphereGeometry(.23,8,6),mat('#b29a60'));head.position.y=2.06;dummy.add(head);

const loader=new THREE.TextureLoader();
const loadTex=(url)=>new Promise((resolve)=>loader.load(url,t=>{t.colorSpace=THREE.SRGBColorSpace;t.magFilter=THREE.NearestFilter;t.minFilter=THREE.NearestFilter;resolve(t)},undefined,()=>resolve(null)));
const [front,back,left,right,...frames]=await Promise.all([frontUrl,backUrl,leftUrl,rightUrl,walk0Url,walk1Url,walk2Url,walk3Url,walk4Url,walk5Url,attack0Url,attack1Url,attack2Url,attack3Url].map(loadTex));
const walkFrames=frames.slice(0,6).filter(Boolean),attackFrames=frames.slice(6,10).filter(Boolean);
const spriteMat=new THREE.MeshBasicMaterial({map:front,transparent:true,alphaTest:.015,side:THREE.DoubleSide,depthWrite:false});
const hero=new THREE.Mesh(new THREE.PlaneGeometry(.64,1.72),spriteMat);hero.position.set(0,.87,2.8);hero.castShadow=false;scene.add(hero);
// Soft grounded contact shadow.
const shadow=new THREE.Mesh(new THREE.CircleGeometry(.34,24),new THREE.MeshBasicMaterial({color:'#172018',transparent:true,opacity:.42,depthWrite:false}));shadow.rotation.x=-Math.PI/2;shadow.position.set(0,.025,2.8);scene.add(shadow);
// Warm seed-glow echoes the spirit/VFX color in a restrained way.
const orb=new THREE.Mesh(new THREE.SphereGeometry(.09,12,8),new THREE.MeshBasicMaterial({color:'#e7bc69'}));orb.position.y=1.15;hero.add(orb);orb.visible=false;

const player={x:0,z:2.8,vx:0,vz:0,faceX:0,faceZ:1,stamina:100,spirit:100,charge:0,dodge:0,attack:0,combo:0,comboTimer:0};
const keys=new Set();let dragging=false,lastX=0,lastY=0,toastTimer=0,targetHealth=100,targetRecover=0;
function updateCamera(){const focus=new THREE.Vector3(player.x,1,player.z);const horizontal=Math.cos(pitch)*distance;camera.position.set(focus.x+Math.sin(yaw)*horizontal,focus.y+Math.sin(pitch)*distance,focus.z+Math.cos(yaw)*horizontal);camera.lookAt(focus);hero.quaternion.copy(camera.quaternion);}
function showToast(text){const el=document.querySelector('#toast');el.textContent=text;el.classList.add('show');clearTimeout(toastTimer);toastTimer=setTimeout(()=>el.classList.remove('show'),1200)}
function setFacing(moving){const toX=Math.sin(yaw),toZ=Math.cos(yaw),rightX=Math.cos(yaw),rightZ=-Math.sin(yaw);const sx=player.faceX*rightX+player.faceZ*rightZ,sy=player.faceX*toX+player.faceZ*toZ;const a=Math.atan2(sx,sy);let d=(Math.round(a/(Math.PI/4))+8)%8;let tex=front;if(d===2)tex=right;else if(d===6)tex=left;else if(d===4)tex=back;else if(d===1||d===0||d===7)tex=front;else tex=back;
 if(player.attack>0&&attackFrames.length&&d===0){const i=Math.min(attackFrames.length-1,Math.floor((.42-player.attack)*attackFrames.length/.42));spriteMat.map=attackFrames[Math.max(0,i)];}else if(moving&&walkFrames.length&&d===0){const i=Math.floor(performance.now()/1000*8)%walkFrames.length;spriteMat.map=walkFrames[i];}else spriteMat.map=tex;spriteMat.needsUpdate=true;}
function attack(heavy=false){if(player.attack>0)return;if(heavy&&player.charge<.12){showToast('Segura L para carregar o golpe.');return;}if(heavy){if(player.stamina<30){showToast('Fôlego insuficiente.');return;}player.stamina-=30;player.attack=.42;player.charge=0;document.querySelector('#charge').style.width='0%';document.querySelector('#charge-num').textContent='0';showToast('CORTE PESADO');}else{player.attack=.3;player.combo=(player.combo%3)+1;player.comboTimer=1;showToast(`LANÇA · COMBO ${player.combo}`);}const dx=dummy.position.x-player.x,dz=dummy.position.z-player.z;const dist=Math.hypot(dx,dz);const facingDot=dist>.001?(player.faceX*dx+player.faceZ*dz)/dist:1;if(dist<(heavy?2.85:2.35)&&facingDot>-.12){targetHealth-=heavy?34:14;document.querySelector('#target-health').style.width=`${Math.max(0,targetHealth)}%`;document.querySelector('#target-state').textContent=`Atingido · ${Math.round(targetHealth)}%`;document.querySelector('#target-state').classList.add('target-state-hit');if(targetHealth<=0){targetRecover=1.3;showToast('ALVO DERRUBADO');}else showToast('IMPACTO · ACERTO');}else showToast('A lança cortou o ar');}
function pulse(){if(player.spirit<34){showToast('Energia espiritual insuficiente');return;}player.spirit-=34;orb.visible=true;setTimeout(()=>orb.visible=false,550);document.querySelector('#spirit').style.width=`${player.spirit}%`;document.querySelector('#spirit-num').textContent=Math.round(player.spirit);showToast('PULSO ESPIRITUAL');if(Math.hypot(dummy.position.x-player.x,dummy.position.z-player.z)<4.3){targetHealth=Math.max(0,targetHealth-18);document.querySelector('#target-health').style.width=`${targetHealth}%`;document.querySelector('#target-state').textContent=`Atingido · ${Math.round(targetHealth)}%`;}}
function dodge(){if(player.stamina<24||player.dodge>0)return;player.stamina-=24;player.dodge=.17;const m=Math.hypot(player.vx,player.vz);if(m<.2){player.vx=Math.sin(yaw)*5;player.vz=Math.cos(yaw)*5;}else{player.vx*=2.5;player.vz*=2.5;}showToast('ESQUIVA');}
function resize(){const w=mount.clientWidth,h=mount.clientHeight;renderer.setSize(w,h,false);camera.aspect=w/h;camera.updateProjectionMatrix();}new ResizeObserver(resize).observe(mount);resize();
window.addEventListener('keydown',e=>{const k=e.key.toLowerCase();keys.add(k);if([' ','arrowup','arrowdown','arrowleft','arrowright'].includes(k))e.preventDefault();if(k==='j')attack(false);if(k==='k')pulse();if(k==='shift')dodge();});window.addEventListener('keyup',e=>{const k=e.key.toLowerCase();keys.delete(k);if(k==='l'&&player.charge>.12)attack(true);});
renderer.domElement.addEventListener('contextmenu',e=>e.preventDefault());renderer.domElement.addEventListener('pointerdown',e=>{if(e.button===2){dragging=true;lastX=e.clientX;lastY=e.clientY;renderer.domElement.setPointerCapture(e.pointerId);}else if(e.button===0)attack(false);});renderer.domElement.addEventListener('pointerup',e=>{if(e.button===2)dragging=false;});renderer.domElement.addEventListener('pointermove',e=>{if(!dragging)return;yaw-=(e.clientX-lastX)*.006;pitch=Math.max(.12,Math.min(1.05,pitch+(e.clientY-lastY)*.004));lastX=e.clientX;lastY=e.clientY;});renderer.domElement.addEventListener('wheel',e=>{distance=Math.max(6,Math.min(17,distance+e.deltaY*.008));},{passive:true});
let prev=performance.now();function tick(now){requestAnimationFrame(tick);const dt=Math.min((now-prev)/1000,.05);prev=now;const forward=(keys.has('w')||keys.has('arrowup')?1:0)-(keys.has('s')||keys.has('arrowdown')?1:0);const side=(keys.has('d')||keys.has('arrowright')?1:0)-(keys.has('a')||keys.has('arrowleft')?1:0);const cf=new THREE.Vector3(-Math.sin(yaw),0,-Math.cos(yaw)),cr=new THREE.Vector3(Math.cos(yaw),0,-Math.sin(yaw));const desired=cf.multiplyScalar(forward).add(cr.multiplyScalar(side));if(desired.lengthSq()>1)desired.normalize();if(desired.lengthSq()>.01){player.faceX=desired.x;player.faceZ=desired.z;}let speed=4.1;if(player.dodge>0){player.dodge=Math.max(0,player.dodge-dt);speed=10;}const act=player.attack>0;const targetX=desired.x*speed*(act?.35:1),targetZ=desired.z*speed*(act?.35:1);const response=desired.lengthSq()>.01?25:30;player.vx=THREE.MathUtils.damp(player.vx,targetX,response,dt);player.vz=THREE.MathUtils.damp(player.vz,targetZ,response,dt);player.x+=player.vx*dt;player.z+=player.vz*dt;
 // Soft arena bounds and simple obstacle avoidance preserve walkable space.
 player.x=THREE.MathUtils.clamp(player.x,-10,10);player.z=THREE.MathUtils.clamp(player.z,-12,10);for(const [x,z,r] of [[-5.4,-2.7,1.15],[5.2,-3.3,1.2],[-8,-2,1.05],[8,-1,1.1],[1.05,-2.35,.55]]){const dx=player.x-x,dz=player.z-z,dd=Math.hypot(dx,dz);if(dd<r+.35){const n=dd||.001;player.x=x+dx/n*(r+.35);player.z=z+dz/n*(r+.35);}}
 if(keys.has('l'))player.charge=Math.min(1,player.charge+dt/0.9);else if(player.charge>.0&&player.charge<=.12)player.charge=0;player.attack=Math.max(0,player.attack-dt);player.comboTimer=Math.max(0,player.comboTimer-dt);if(player.comboTimer===0)player.combo=0;player.stamina=Math.min(100,player.stamina+18*dt);player.spirit=Math.min(100,player.spirit+5*dt);if(targetRecover>0){targetRecover-=dt;if(targetRecover<=0){targetHealth=100;document.querySelector('#target-health').style.width='100%';document.querySelector('#target-state').textContent='À espera do teu golpe';document.querySelector('#target-state').classList.remove('target-state-hit');}}
 document.querySelector('#stamina').style.width=`${player.stamina}%`;document.querySelector('#stamina-num').textContent=Math.round(player.stamina);document.querySelector('#spirit').style.width=`${player.spirit}%`;document.querySelector('#spirit-num').textContent=Math.round(player.spirit);document.querySelector('#charge').style.width=`${player.charge*100}%`;document.querySelector('#charge-num').textContent=Math.round(player.charge*100);hero.position.set(player.x,.87,player.z);shadow.position.set(player.x,.025,player.z);setFacing(desired.lengthSq()>.01);updateCamera();renderer.render(scene,camera);}updateCamera();requestAnimationFrame(tick);
