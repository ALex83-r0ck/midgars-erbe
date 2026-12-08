'use strict';
/* ============ Midgards Erbe: 3D-Welt, Bewohner, Tiere ============ */
const T=window.THREE;
let R,S,CAM,SUN,terrG,bldG,lifeG,fogM,fogB,ovM,roadM,bg=[],bkey=[],anim=[],labs=[],fogAnim=[],agents=[],beasts=[],roadSig='',popSeen=-1,lastSync=0;
const cam={x:0,z:0,yaw:.75,dist:9};
let lastIn=Date.now();
const tx=i=>i%N-C0,tz=i=>(i/N|0)-C0;
const topY=i=>map[i]==='mount'?.32:map[i]==='water'?-.25:.2;
const tileAt=(x,z)=>{const X=Math.round(x)+C0,Z=Math.round(z)+C0;return X<0||Z<0||X>=N||Z>=N?-1:Z*N+X};
const mats={};
const M=c=>mats[c]||(mats[c]=new T.MeshLambertMaterial({color:c,flatShading:true}));
const BX=(w,h,d)=>new T.BoxGeometry(w,h,d);
function mesh(g,geo,c,x=0,y=0,z=0,sh=true){const m=new T.Mesh(geo,typeof c==='string'?M(c):c);m.position.set(x,y,z);m.castShadow=sh;m.receiveShadow=true;g.add(m);return m}
function prism(len,w,h){const s=new T.Shape();s.moveTo(-w/2,0);s.lineTo(w/2,0);s.lineTo(0,h);s.lineTo(-w/2,0);const g=new T.ExtrudeGeometry(s,{depth:len,bevelEnabled:false});g.translate(0,0,-len/2);return g}
const pick=(r,a)=>a[Math.floor(r()*a.length)];

/* ---------- Gebäude ---------- */
function hut(g,x,z,s,roof='#9c7a3c'){
 mesh(g,BX(.32*s,.2*s,.34*s),'#6e4a2e',x,.1*s,z);
 mesh(g,prism(.4*s,.42*s,.22*s),roof,x,.2*s,z);
 mesh(g,BX(.08*s,.12*s,.01),'#24170e',x,.06*s,z+.17*s+.006);
}
function longhouse(g,s,rich){
 mesh(g,BX(.46*s,.24*s,.78*s),rich?'#6a4226':'#5b3b24',0,.12*s,0);
 mesh(g,prism(.88*s,.66*s,.34*s),rich?'#3b2a1e':'#566f36',0,.24*s,0);
 for(const zz of[-.44*s,.44*s])for(const sx of[-1,1]){const h=mesh(g,BX(.035*s,.2*s,.035*s),'#2c1d12',sx*.05*s,.6*s,zz);h.rotation.z=-sx*.55}
 mesh(g,BX(.12*s,.17*s,.02),'#24170e',0,.085*s,.39*s+.01);
 const cols=['#9b2a22','#d9a93c','#e8dcc4'],n=rich?4:3;
 for(let k=0;k<n;k++)for(const sx of[-1,1]){const sh=mesh(g,new T.CylinderGeometry(.055*s,.055*s,.02,10),cols[(k+(sx>0?1:0))%3],sx*(.23*s+.012),.13*s,(k-(n-1)/2)*.18*s);sh.rotation.z=Math.PI/2}
}
function banner(g,x,z,h){mesh(g,new T.CylinderGeometry(.012,.012,h,5),'#3a2618',x,h/2,z);const f=mesh(g,BX(.01,.13,.19),'#9b2a22',x,h-.08,z+.1);anim.push({o:f,k:'flag',p:x*9})}
function deco(g,lv,r){
 if(lv>=2){
  for(const[x,z]of[[.36,.3],[.3,.38]])mesh(g,new T.CylinderGeometry(.04,.04,.09,8),'#7a5232',x,.045,z);
  for(let k=0;k<5;k++)mesh(g,BX(.02,.08,.02),'#4a3020',-.42+k*.1,.04,.44);
  mesh(g,BX(.42,.015,.015),'#4a3020',-.22,.06,.44);
 }
 if(lv>=3){banner(g,.4,-.4,.55);mesh(g,new T.CylinderGeometry(.05,.05,.015,10),'#d9a93c',-.4,.05,-.4).rotation.x=Math.PI/2}
}
function mk(t,i,lv=1,thumb=false){
 const g=new T.Group(),r=rng(i*977+13);
 switch(t){
  case 'long':longhouse(g,1+.12*(lv-1),lv>=3);g.rotation.y=r()<.5?0:Math.PI/2;if(lv>=2)hut(g,.36,.3,.5);break;
  case 'hall':longhouse(g,1.15+.08*(lv-1),true);g.rotation.y=r()<.5?0:Math.PI/2;banner(g,.3,-.3,.7);break;
  case 'hut':hut(g,0,0,1.1+.12*(lv-1),lv>=3?'#566f36':'#9c7a3c');if(lv>=2)hut(g,-.28,-.26,.6);g.rotation.y=Math.floor(r()*4)*Math.PI/2;break;
  case 'farm':
   for(let k=0;k<4;k++)mesh(g,BX(.56,.05,.17),k%2?'#c9a13e':'#a3822f',.15,.025,-.31+k*.205,false);
   hut(g,-.3,-.2,.62+.08*(lv-1),'#8a6a2e');
   for(let k=0;k<2+lv;k++)mesh(g,new T.ConeGeometry(.04,.12,5),'#e0be5a',-.38+k*.08,.06,.3);
   break;
  case 'fish':{
   hut(g,-.15,-.12,.85+.1*(lv-1));
   for(const zz of[.12,.36])mesh(g,BX(.025,.22,.025),'#3a2618',.25,.11,zz);
   mesh(g,BX(.02,.02,.28),'#3a2618',.25,.21,.24);
   for(let k=0;k<3;k++)mesh(g,BX(.015,.08,.03),'#b8c4c8',.25,.15,.14+k*.08);
   let d=[1,0];
   if(!thumb){const w=N4[i].find(j=>map[j]==='water')??NB[i].find(j=>map[j]==='water');if(w!==undefined)d=[w%N-i%N,(w/N|0)-(i/N|0)]}
   for(let b=0;b<(lv>=2?2:1);b++){
    const bt=new T.Group();
    mesh(bt,BX(.12,.07,.44),'#6b4428');
    for(const zz of[-.24,.24]){const p=mesh(bt,BX(.03,.16,.04),'#4a2e1a',0,.07,zz);p.rotation.x=zz>0?-.5:.5}
    mesh(bt,new T.CylinderGeometry(.01,.01,.34,5),'#3a2618',0,.2,0);
    mesh(bt,BX(.28,.2,.012),'#9b2a22',0,.25,0);mesh(bt,BX(.28,.04,.014),'#e8dcc4',0,.25,0);
    if(thumb){bt.position.set(.3,.04,.15);bt.scale.setScalar(.8)}
    else{const L=Math.hypot(d[0],d[1]),o=b?.3:0;bt.position.set(d[0]/L*.66-d[1]/L*o,-.37,d[1]/L*.66+d[0]/L*o);bt.rotation.y=Math.atan2(d[0],d[1])+Math.PI/2;anim.push({o:bt,k:'bob',y:-.37,p:r()*6})}
    g.add(bt);if(thumb)break;
   }
   break;}
  case 'wood':
   for(const[y,z]of[[.055,-.06],[.055,.06],[.15,0]].concat(lv>=2?[[.055,.18],[.15,.12]]:[])){const l=mesh(g,new T.CylinderGeometry(.055,.055,.42,7),'#a87445',.12,y,z);l.rotation.z=Math.PI/2}
   mesh(g,new T.CylinderGeometry(.08,.09,.1,8),'#8a5a32',-.25,.05,-.27);
   {const a=mesh(g,BX(.02,.2,.02),'#3a2618',-.25,.16,-.27);a.rotation.z=.5;mesh(g,BX(.06,.05,.012),'#c9d1d6',-.29,.25,-.27)}
   hut(g,-.24,.24,.55+.08*(lv-1));break;
  case 'quarry':
   mesh(g,BX(.5,.04,.5),'#5d625f',.08,.02,.05,false);
   for(const[x,y,z,w,h]of[[-.05,.1,-.05,.2,.16],[.17,.1,-.05,.2,.16],[.06,.24,-.05,.2,.13],[.2,.08,.2,.16,.12],[-.26,.07,.26,.14,.1]].slice(0,3+lv))mesh(g,BX(w,h,w*.9),r()<.5?'#a3a8a5':'#8a8f8c',x,y,z);
   mesh(g,BX(.03,.5,.03),'#3a2618',-.32,.25,-.3);{const j=mesh(g,BX(.03,.03,.4),'#3a2618',-.32,.48,-.12);j.rotation.x=-.2}
   break;
  case 'temple':
   for(let k=0;k<5+2*lv;k++){const a=k/(5+2*lv)*Math.PI*2,s=mesh(g,BX(.07,.2+r()*.08,.05),'#7f8480',Math.sin(a)*.35,.11,Math.cos(a)*.35);s.rotation.y=a}
   mesh(g,BX(.13,.38+.06*(lv-1),.05),'#8d918d',0,.19,-.12);
   mesh(g,BX(.135,.035,.055),'#9b2a22',0,.26,-.12);mesh(g,BX(.135,.035,.055),'#9b2a22',0,.16,-.12);
   for(let k=0;k<3;k++){const l=mesh(g,BX(.18,.025,.025),'#3a2618',0,.02,.12);l.rotation.y=k*1.05}
   {const f=new T.Mesh(new T.ConeGeometry(.06+.01*lv,.2,6),new T.MeshBasicMaterial({color:'#ff9a2e'}));f.position.set(0,.13,.12);g.add(f);anim.push({o:f,k:'fire',p:r()*6});
    const f2=new T.Mesh(new T.ConeGeometry(.035,.13,5),new T.MeshBasicMaterial({color:'#ffe08a'}));f2.position.set(0,.1,.12);g.add(f2)}
   break;
 }
 if(t!=='long'&&t!=='hall'&&t!=='temple')deco(g,lv,r);
 return g;
}

/* ---------- Menschen und Tiere ---------- */
const PG={};
function initPG(){Object.assign(PG,{leg:BX(.035,.12,.04),torso:new T.CylinderGeometry(.042,.058,.14,6),dress:new T.CylinderGeometry(.036,.078,.2,6),bodice:new T.CylinderGeometry(.034,.04,.08,6),head:new T.SphereGeometry(.042,7,5),beard:BX(.05,.05,.03),hair:BX(.08,.04,.08),braid:BX(.024,.11,.024),helm:new T.ConeGeometry(.048,.07,6),belt:BX(.11,.02,.11),spear:new T.CylinderGeometry(.006,.006,.42,4),tip:new T.ConeGeometry(.014,.05,4),apron:BX(.06,.12,.01)})}
function person(kind,r){
 const g=new T.Group(),body=new T.Group(),child=kind==='c',sex=child?(r()<.5?'m':'w'):kind,legs=[];
 g.add(body);
 const cloth=pick(r,['#7a2e24','#2f4f6f','#6b5a2e','#4a5d3a','#5e3b5a','#8a6a3a','#3d5560']);
 const hair=pick(r,['#d9b45a','#a0522d','#5a3a22','#e0c070','#8a3a1c','#cdbfa4']),skin=pick(r,['#efcfae','#e8c4a0','#d9b08c']);
 if(sex==='m'){
  for(const sx of[-1,1]){const p=new T.Group();p.position.set(sx*.024,.12,0);mesh(p,PG.leg,'#3b2f26',0,-.06,0);body.add(p);legs.push(p)}
  mesh(body,PG.torso,cloth,0,.19,0);mesh(body,PG.belt,'#2a1d12',0,.15,0);
  mesh(body,PG.head,skin,0,.3,0);mesh(body,PG.hair,hair,0,.33,-.006);
  if(!child&&r()<.7)mesh(body,PG.beard,hair,0,.27,.03);
  if(!child&&r()<.3)mesh(body,PG.helm,'#8d949a',0,.355,0);
 }else{
  mesh(body,PG.dress,cloth,0,.1,0);mesh(body,PG.bodice,cloth,0,.24,0);
  if(!child)mesh(body,PG.apron,'#e3d6bd',0,.12,.06);
  mesh(body,PG.head,skin,0,.31,0);mesh(body,PG.hair,hair,0,.34,-.006);mesh(body,PG.braid,hair,0,.26,-.045);
 }
 g.scale.setScalar(child?.58:.82);
 g.traverse(o=>{if(o.isMesh)o.receiveShadow=false});
 return{g,body,legs};
}
function sheep(r){
 const g=new T.Group(),b=new T.Group();g.add(b);
 const w=mesh(b,new T.DodecahedronGeometry(.065,0),'#ece6da',0,.1,0);w.scale.set(1,.85,1.35);
 const head=mesh(b,BX(.045,.05,.06),'#2a2420',0,.12,.09);
 for(const[x,z]of[[-.03,-.05],[.03,-.05],[-.03,.05],[.03,.05]])mesh(b,BX(.018,.06,.018),'#2a2420',x,.03,z);
 g.scale.setScalar(.9+r()*.25);return{g,body:b,head};
}
function deer(r){
 const g=new T.Group(),b=new T.Group(),c='#8a5a32';g.add(b);
 mesh(b,BX(.07,.075,.18),c,0,.15,0);
 const n=mesh(b,BX(.035,.1,.035),c,0,.22,.08);n.rotation.x=-.4;
 const head=mesh(b,BX(.04,.045,.075),'#7a4e2a',0,.27,.12);
 mesh(b,BX(.02,.02,.02),'#efe3cc',0,.16,-.095);
 for(const[x,z]of[[-.025,-.07],[.025,-.07],[-.025,.07],[.025,.07]])mesh(b,BX(.018,.12,.018),'#5a3a20',x,.06,z);
 if(r()<.5)for(const sx of[-1,1]){const a=mesh(b,BX(.008,.09,.008),'#d8c8a8',sx*.025,.33,.11);a.rotation.z=sx*.5;const a2=mesh(b,BX(.008,.05,.008),'#d8c8a8',sx*.045,.35,.13);a2.rotation.x=.6}
 return{g,body:b,head};
}
function gull(){
 const g=new T.Group(),wl=new T.Group(),wr=new T.Group();
 mesh(g,BX(.03,.03,.1),'#f4f4f0',0,0,0,false);
 mesh(wl,BX(.16,.008,.05),'#f4f4f0',-.08,0,0,false);mesh(wr,BX(.16,.008,.05),'#f4f4f0',.08,0,0,false);
 mesh(wl,BX(.04,.009,.05),'#3a3a3a',-.15,0,0,false);mesh(wr,BX(.04,.009,.05),'#3a3a3a',.15,0,0,false);
 g.add(wl,wr);return{g,wl,wr};
}

/* ---------- Szene ---------- */
function init3d(){
 initPG();
 const cv=document.getElementById('cv');
 R=new T.WebGLRenderer({canvas:cv,antialias:true,alpha:true});
 R.setPixelRatio(Math.min(devicePixelRatio||1,2));R.setClearColor(0x000000,0);
 R.shadowMap.enabled=true;R.shadowMap.type=T.PCFSoftShadowMap;
 S=new T.Scene();S.fog=new T.Fog('#5d5551',14,32);
 CAM=new T.PerspectiveCamera(40,1,.1,120);
 S.add(new T.HemisphereLight('#a9b9cc','#3a2a1c',.62));
 SUN=new T.DirectionalLight('#ffc98f',.85);SUN.castShadow=true;
 const big=Math.min(screen.width,screen.height)>700;SUN.shadow.mapSize.set(big?2048:1024,big?2048:1024);
 const sc=SUN.shadow.camera;sc.left=sc.bottom=-8;sc.right=sc.top=8;sc.near=1;sc.far=40;SUN.shadow.bias=-.0015;
 S.add(SUN,SUN.target);
 const sea=new T.Mesh(new T.PlaneGeometry(120,120),new T.MeshLambertMaterial({color:'#25566a'}));sea.rotation.x=-Math.PI/2;sea.position.y=-.27;sea.receiveShadow=true;S.add(sea);
 bldG=new T.Group();lifeG=new T.Group();S.add(bldG,lifeG);
 const ro=new ResizeObserver(()=>{const v=document.getElementById('view'),w=v.clientWidth,h=v.clientHeight;if(!w||!h)return;R.setSize(w,h,false);CAM.aspect=w/h;CAM.updateProjectionMatrix();if(w/h<1&&cam.dist<10)cam.dist=10.5});
 ro.observe(document.getElementById('view'));
 controls(cv);
 requestAnimationFrame(loop);
}
function inst(geo,mat,n){const m=new T.InstancedMesh(geo,mat,Math.max(1,n));m.count=n;m.castShadow=true;m.receiveShadow=true;return m}
const _o=T?new T.Object3D():null,_c=T?new T.Color():null;
function setI(m,k,x,y,z,sx,sy,sz,ry=0){_o.position.set(x,y,z);_o.scale.set(sx,sy,sz);_o.rotation.set(0,ry,0);_o.updateMatrix();m.setMatrixAt(k,_o.matrix)}
function buildTerrain(){
 if(terrG){S.remove(terrG);terrG.traverse(o=>{if(o.geometry)o.geometry.dispose()})}
 terrG=new T.Group();S.add(terrG);anim=anim.filter(a=>!a.keep);
 const land=[],trees=[],peaks=[],shore=[],extra=new T.Group();terrG.add(extra);
 for(let i=0;i<N*N;i++){
  if(!st.seen[i])continue;const t=map[i],r=rng(st.seed+i*31),x=tx(i),z=tz(i);
  if(t==='water'){if(NB[i].some(j=>map[j]!=='water'))shore.push(i);continue}
  land.push(i);
  if(t==='forest'&&poi[i]!=='grove')for(let k=0;k<4;k++)trees.push([x+(k%2-.5)*.45+(r()-.5)*.15,z+((k>>1)-.5)*.45+(r()-.5)*.15,.8+r()*.5,r()]);
  if(t==='mount'){const n=2+Math.floor(r()*2);for(let k=0;k<n;k++){const big=!k,rad=big?.34+r()*.08:.2+r()*.1,ht=big?.8+r()*.45:.45+r()*.3;peaks.push([x+(r()-.5)*(big?.2:.55),z+(r()-.5)*(big?.2:.55),rad,ht,r()*3,big])}}
  if(poi[i]==='grove'){
   mesh(extra,new T.CylinderGeometry(.07,.12,.6,7),'#5a4030',x,.5,z);
   for(const[dx,dy,dz,s]of[[0,.95,0,.38],[.2,.82,.1,.26],[-.18,.84,-.08,.28],[.05,.8,-.22,.24]])mesh(extra,new T.IcosahedronGeometry(s,0),'#77a843',x+dx,dy,z+dz);
   for(let k=0;k<6;k++){const m=new T.Mesh(new T.SphereGeometry(.02,5,4),new T.MeshBasicMaterial({color:'#ffe9a0'}));m.position.set(x+(r()-.5)*.7,.4+r()*.5,z+(r()-.5)*.7);extra.add(m);anim.push({o:m,k:'mote',y:m.position.y,p:r()*6,keep:1})}
  }
  if(poi[i]==='barrow'){
   const m=mesh(extra,new T.SphereGeometry(.36,8,5,0,Math.PI*2,0,Math.PI/2),'#5f7a34',x,.2,z);m.scale.y=.6;
   mesh(extra,BX(.09,.32,.05),'#8d918d',x+.25,.36,z-.25);
   mesh(extra,BX(.1,.1,.02),'#24170e',x,.24,z+.33);
  }
 }
 const soil=inst(BX(1,1,1),M('#5a4330'),land.length),tops=inst(new T.PlaneGeometry(.985,.985).rotateX(-Math.PI/2),new T.MeshLambertMaterial({color:'#ffffff'}),land.length);
 const greens=['#5f7f33','#678838','#587730'];
 land.forEach((i,k)=>{const y=topY(i),r=rng(st.seed+i*31);setI(soil,k,tx(i),(y-.4)/2,tz(i),1,y+.4,1);setI(tops,k,tx(i),y+.003,tz(i),1,1,1);tops.setColorAt(k,_c.set(map[i]==='meadow'?greens[Math.floor(r()*3)]:map[i]==='forest'?'#3f5a2c':'#646a63'))});
 tops.castShadow=false;terrG.add(soil,tops);
 const sh=inst(new T.PlaneGeometry(1,1).rotateX(-Math.PI/2),new T.MeshLambertMaterial({color:'#3b8290'}),shore.length);sh.castShadow=false;
 shore.forEach((i,k)=>setI(sh,k,tx(i),-.262,tz(i),1,1,1));terrG.add(sh);
 const tr=inst(new T.CylinderGeometry(.025,.035,.14,5).translate(0,.07,0),M('#4a3222'),trees.length),c1=inst(new T.ConeGeometry(.19,.34,6).translate(0,.27,0),M('#2c4a29'),trees.length),c2=inst(new T.ConeGeometry(.13,.28,6).translate(0,.45,0),M('#36592f'),trees.length);
 trees.forEach(([x,z,s,ry],k)=>{for(const m of[tr,c1,c2])setI(m,k,x,.2,z,s,s,s,ry*6)});
 terrG.add(tr,c1,c2);
 const pk=inst(new T.ConeGeometry(1,1,5).translate(0,.5,0),new T.MeshLambertMaterial({color:'#ffffff',flatShading:true}),peaks.length),sn=inst(new T.ConeGeometry(1,1,5).translate(0,.5,0),M('#eef2f3'),peaks.filter(p=>p[5]).length);
 let s=0;peaks.forEach(([x,z,rad,ht,ry,big],k)=>{setI(pk,k,x,.32,z,rad,ht,rad,ry);pk.setColorAt(k,_c.set(big?'#878b86':'#6f7470'));if(big){setI(sn,s++,x,.32+ht*.58,z,rad*.42,ht*.42,rad*.42,ry)}});
 terrG.add(pk,sn);
 const ov=inst(new T.PlaneGeometry(.94,.94).rotateX(-Math.PI/2),new T.MeshBasicMaterial({color:'#ffffff',transparent:true,opacity:.42,depthWrite:false}),N*N);ov.castShadow=ov.receiveShadow=false;ov.renderOrder=2;
 for(let i=0;i<N*N;i++){setI(ov,i,0,-9,0,0,0,0);ov.setColorAt(i,_c.set('#ffffff'))}
 ovM=ov;terrG.add(ov);
 roadSig='';buildRoads();
}
function buildFog(){
 if(fogM){S.remove(fogM,fogB)}
 fogM=inst(new T.IcosahedronGeometry(1,1),new T.MeshLambertMaterial({color:'#aeb6bf',emissive:'#4a525c',transparent:true,opacity:.93}),N*N*3);fogM.castShadow=fogM.receiveShadow=false;
 fogB=inst(BX(1,1,1),new T.MeshLambertMaterial({color:'#7d868f',emissive:'#2f353b'}),N*N);fogB.castShadow=fogB.receiveShadow=false;
 for(let i=0;i<N*N;i++)setFog(i,st.seen[i]?0:1);
 S.add(fogM,fogB);fogAnim=[];
}
function setFog(i,f){
 const r=rng(st.seed*3+i),x=tx(i),z=tz(i);
 for(let k=0;k<3;k++){const s=(.52+r()*.16)*f;setI(fogM,i*3+k,x+(r()-.5)*.45,.12+r()*.12+(1-f)*.5,z+(r()-.5)*.45,s,s*.32,s)}
 setI(fogB,i,x,-.05,z,f,.5*f+.001,f);
 fogM.instanceMatrix.needsUpdate=fogB.instanceMatrix.needsUpdate=true;
}
function buildRoads(){
 const rs=[];for(let i=0;i<N*N;i++)if(isRoad(i)&&st.seen[i])rs.push(i);
 const sig=rs.join(',');if(sig===roadSig&&roadM)return;roadSig=sig;
 if(roadM)terrG.remove(roadM);
 const parts=[];
 for(const i of rs){const x=tx(i),z=tz(i),y=topY(i)+.012;parts.push([x,y,z,.36,.36]);
  for(const j of N4[i])if(isRoad(j)||st.b[j]){const dx=tx(j)-x,dz=tz(j)-z;parts.push([x+dx*.34,y,z+dz*.34,dx?.34:.28,dz?.34:.28])}}
 roadM=inst(BX(1,.02,1),M('#8b6b47'),parts.length);roadM.castShadow=false;
 parts.forEach(([x,y,z,w,d],k)=>setI(roadM,k,x,y,z,w,1,d));
 terrG.add(roadM);
}
function syncBuildings(){
 let ch=false;
 st.b.forEach((t,i)=>{
  const key=t?t+lvl(i):null;if(bkey[i]===key)return;ch=true;
  if(bg[i]){bldG.remove(bg[i]);bg[i]=null}
  bkey[i]=key;
  if(t){const a0=anim.length,g=mk(t,i,lvl(i));g.userData.anim=anim.splice(a0);g.position.set(tx(i),topY(i),tz(i));bldG.add(g);bg[i]=g;if(Date.now()-lastSync>500)g.userData.pop=performance.now()}
 });
 if(ch){anim=anim.filter(a=>a.keep).concat(bg.flatMap(g=>g?g.userData.anim:[]));syncLife(true)}
}
function clearWorld(){
 while(bldG.children.length)bldG.remove(bldG.children[0]);
 while(lifeG.children.length)lifeG.remove(lifeG.children[0]);
 bg=[];bkey=[];agents=[];beasts=[];anim=[];popSeen=-1;
 buildTerrain();buildFog();lastSync=0;syncBuildings();lastSync=Date.now();
}

/* ---------- Leben: Bewohner, Späher, Tiere ---------- */
const homes=()=>st.b.map((t,i)=>HOUSE[t]?i:-1).filter(i=>i>=0);
function addAgent(kind,role,at){
 const r=rng(Math.random()*1e9),p=person(kind,r);
 if(role==='scout'){mesh(p.body,PG.spear,'#5a3a22',.07,.2,0);mesh(p.body,PG.tip,'#c9d1d6',.07,.43,0);if(!p.body.children.some(c=>c.geometry===PG.helm))mesh(p.body,PG.helm,'#8d949a',0,.355,0)}
 const lane={x:(r()-.5)*.3,z:(r()-.5)*.3};
 const a={...p,kind,role,x:tx(at)+lane.x,z:tz(at)+lane.z,lane,path:[],k:0,wait:r()*3,phase:r()*6,sp:kind==='c'?.75:.5,state:'home',tile:at};
 a.g.position.set(a.x,topY(at),a.z);lifeG.add(a.g);agents.push(a);return a;
}
function tilePts(p,a,endStop){
 const pts=p.map(i=>({x:tx(i)+a.lane.x,z:tz(i)+a.lane.z}));
 if(endStop&&p.length>1){const e=p[p.length-1],q=p[p.length-2];pts[pts.length-1]={x:tx(e)+(tx(q)-tx(e))*.38+a.lane.x*.5,z:tz(e)+(tz(q)-tz(e))*.38+a.lane.z*.5}}
 return pts;
}
function wanderTarget(a,center,rad){
 const opts=[];for(let i=0;i<N*N;i++)if(passable(i)&&!st.b[i]&&cheb(i,center)<=rad)opts.push(i);
 if(!opts.length)return null;const g=opts[Math.floor(Math.random()*opts.length)];
 const from=tileAt(a.x,a.z);if(from<0)return null;
 return from===g?[g]:pathFind(from,j=>j===g);
}
function plan(a){
 a.k=0;a.path=[];
 const here=tileAt(a.x,a.z);
 if(a.role==='scout'){a.path=a.scoutPath||[];a.scoutPath=[];return}
 if(a.role==='work'){
  const w=slots[a.slot],rt=routes.find(q=>q.i===w);
  if(rt&&rt.p){
   if(a.state!=='work'){
    const from=here>=0?here:rt.p[rt.p.length-1];const toWork=from===rt.p[rt.p.length-1]?rt.p.slice().reverse():pathFind(from,j=>j===w);
    if(toWork){a.path=tilePts(toWork,a,true);a.next='work';return}
   }else{a.path=tilePts(rt.p,a,true);a.next='home';return}
  }
 }
 const hs=homes(),c=a.kind==='c'?hs[Math.floor(Math.random()*hs.length)]??CENTER:CENTER;
 const p=wanderTarget(a,c,a.kind==='c'?2:3);
 if(p){a.path=tilePts(p,a,false);a.next='idle'}else a.wait=2;
}
function syncLife(force){
 const now=Date.now();if(!force&&now-lastSync<1000)return;lastSync=now;
 if(!R)return;
 const P=Math.floor(st.pop),adults=Math.min(30,Math.ceil(P*.75)),kids=Math.min(10,P-Math.ceil(P*.75)),hs=homes();
 const spawn=()=>hs.length?hs[Math.floor(Math.random()*hs.length)]:CENTER;
 const cur=k=>agents.filter(a=>(k==='c')===(a.kind==='c')&&a.role!=='scout');
 while(cur('a').length<adults)addAgent(Math.random()<.5?'m':'w','idle',spawn());
 while(cur('c').length<kids)addAgent('c','idle',spawn());
 for(const k of['a','c']){const l=cur(k),want=k==='c'?kids:adults;for(let n=l.length-want;n>0;n--){const a=l[l.length-n];lifeG.remove(a.g);agents.splice(agents.indexOf(a),1)}}
 const ad=cur('a'),need=Math.min(slots.length,Math.floor(st.pop));
 ad.forEach((a,k)=>{const role=k<need?'work':'idle';if(role!==a.role||(role==='work'&&a.slot!==k)){a.role=role;a.slot=k;a.state='home';if(!a.path.length)a.wait=Math.min(a.wait,.5)}});
 // Späher
 for(const s of st.scouts)if(!agents.some(a=>a.role==='scout'&&a.target===s.i)){
  const a=addAgent('m','scout',CENTER);a.target=s.i;a.sp=.7;
  const adj=pathFind(CENTER,j=>NB[j].includes(s.i))||[CENTER];
  const pts=tilePts(adj,a,false);pts.push({x:tx(s.i),z:tz(s.i)});a.path=pts;a.k=0;a.wait=0;a.next='gone';
 }
 for(const a of agents.slice())if(a.role==='scout'&&!st.scouts.some(s=>s.i===a.target)){lifeG.remove(a.g);agents.splice(agents.indexOf(a),1)}
 // Tiere
 const farms=st.b.map((t,i)=>t==='farm'?i:-1).filter(i=>i>=0);
 const wantS=[];farms.forEach(i=>{for(let k=0;k<1+lvl(i);k++)wantS.push(i)});
 const sh=beasts.filter(b=>b.kind==='sheep');
 sh.forEach(b=>{if(!wantS.includes(b.home)||sh.filter(q=>q.home===b.home).indexOf(b)>=wantS.filter(q=>q===b.home).length){lifeG.remove(b.g);beasts.splice(beasts.indexOf(b),1)}});
 for(const i of new Set(wantS)){const have=beasts.filter(b=>b.kind==='sheep'&&b.home===i).length,want=wantS.filter(q=>q===i).length;for(let k=have;k<want;k++)addBeast('sheep',i)}
 const forests=[];for(let i=0;i<N*N;i++)if(st.seen[i]&&map[i]==='forest')forests.push(i);
 const wantD=Math.min(6,Math.floor(forests.length/5));
 while(beasts.filter(b=>b.kind==='deer').length<wantD)addBeast('deer',forests[Math.floor(Math.random()*forests.length)]);
 const waters=[];for(let i=0;i<N*N;i++)if(st.seen[i]&&map[i]==='water'&&NB[i].some(j=>map[j]!=='water'))waters.push(i);
 while(beasts.filter(b=>b.kind==='gull').length<Math.min(5,Math.ceil(waters.length/6))&&waters.length)addBeast('gull',waters[Math.floor(Math.random()*waters.length)]);
}
function addBeast(kind,home){
 const r=rng(Math.random()*1e9),m=kind==='sheep'?sheep(r):kind==='deer'?deer(r):gull();
 const b={...m,kind,home,x:tx(home)+(r()-.5)*.5,z:tz(home)+(r()-.5)*.5,tx:0,tz:0,wait:r()*3,phase:r()*6,rad:.8+r()*1.2,h:1.1+r()*.6,sp:kind==='gull'?.5+r()*.3:kind==='deer'?.35:.12};
 b.tx=b.x;b.tz=b.z;lifeG.add(b.g);beasts.push(b);b.g.position.set(b.x,kind==='gull'?b.h:topY(home),b.z);
}
function stepAgent(a,dt,s){
 if(a.wait>0){
  a.wait-=dt;a.legs.forEach(l=>l.rotation.x*=.8);
  a.body.rotation.x=a.state==='work'&&a.kind!=='c'?Math.max(0,Math.sin(s*4+a.phase))*.35:0;
  a.body.position.y=0;
  if(a.wait<=0)plan(a);return;
 }
 const p=a.path[a.k];
 if(!p){
  if(a.next==='work'){a.state='work';a.wait=4+Math.random()*5}
  else if(a.next==='home'){a.state='home';a.wait=2+Math.random()*4}
  else if(a.next==='gone'){a.wait=99}
  else{a.state='idle';a.wait=1+Math.random()*(a.kind==='c'?2:5)}
  a.path=[];a.next=null;if(a.wait<=0)a.wait=.5;return;
 }
 const dx=p.x-a.x,dz=p.z-a.z,d=Math.hypot(dx,dz),ti=tileAt(a.x,a.z),sp=a.sp*(ti>=0&&isRoad(ti)?1.6:1);
 if(d<=sp*dt){a.x=p.x;a.z=p.z;a.k++}else{a.x+=dx/d*sp*dt;a.z+=dz/d*sp*dt;a.g.rotation.y=Math.atan2(dx,dz)}
 a.phase+=dt*sp*28;
 a.legs.forEach((l,k)=>l.rotation.x=Math.sin(a.phase+k*Math.PI)*.6);
 a.body.position.y=Math.abs(Math.sin(a.phase))*.012;a.body.rotation.x=0;
 a.body.rotation.z=a.legs.length?0:Math.sin(a.phase)*.06;
 const y=ti>=0&&st.seen[ti]&&map[ti]!=='water'?topY(ti):.2;
 a.g.position.set(a.x,y,a.z);
}
function stepBeast(b,dt,s){
 if(b.kind==='gull'){
  b.phase+=dt*b.sp/b.rad;const cx=tx(b.home),cz=tz(b.home);
  b.x=cx+Math.cos(b.phase)*b.rad;b.z=cz+Math.sin(b.phase)*b.rad;
  b.g.position.set(b.x,b.h+Math.sin(s*1.3+b.rad)*.08,b.z);b.g.rotation.y=-b.phase;
  const f=Math.sin(s*9+b.rad*5)*.45;b.wl.rotation.z=f;b.wr.rotation.z=-f;return;
 }
 if(b.wait>0){b.wait-=dt;b.head.rotation.x=Math.sin(s*2+b.phase)>.2?.5:0;if(b.wait<=0){
   if(b.kind==='sheep'){b.tx=tx(b.home)+(Math.random()-.5)*.75;b.tz=tz(b.home)+(Math.random()-.5)*.75}
   else{const n=NB[b.home].filter(j=>st.seen[j]&&map[j]==='forest');if(n.length&&Math.random()<.5)b.home=n[Math.floor(Math.random()*n.length)];b.tx=tx(b.home)+(Math.random()-.5)*.7;b.tz=tz(b.home)+(Math.random()-.5)*.7}
  }return}
 const dx=b.tx-b.x,dz=b.tz-b.z,d=Math.hypot(dx,dz);b.head.rotation.x=0;
 if(d<b.sp*dt){b.wait=2+Math.random()*6;return}
 b.x+=dx/d*b.sp*dt;b.z+=dz/d*b.sp*dt;b.g.rotation.y=Math.atan2(dx,dz);b.phase+=dt*12;
 b.body.position.y=Math.abs(Math.sin(b.phase))*.01;
 const ti=tileAt(b.x,b.z);b.g.position.set(b.x,ti>=0?topY(ti):.2,b.z);
}

/* ---------- Kamera und Eingabe ---------- */
function controls(cv){
 const P=new Map();let moved=0,mode='pan',pd=0,pa=0,sx=0,sy=0;
 cv.addEventListener('contextmenu',e=>e.preventDefault());
 cv.addEventListener('pointerdown',e=>{
  cv.setPointerCapture(e.pointerId);P.set(e.pointerId,{x:e.clientX,y:e.clientY});moved=0;sx=e.clientX;sy=e.clientY;
  mode=e.pointerType==='mouse'&&(e.button===2||e.shiftKey)?'rot':'pan';
  if(P.size===2){const[a,b]=[...P.values()];pd=Math.hypot(a.x-b.x,a.y-b.y);pa=Math.atan2(b.y-a.y,b.x-a.x)}lastIn=Date.now();
 });
 cv.addEventListener('pointermove',e=>{
  if(!P.has(e.pointerId))return;const p=P.get(e.pointerId),dx=e.clientX-p.x,dy=e.clientY-p.y;p.x=e.clientX;p.y=e.clientY;
  moved=Math.max(moved,Math.hypot(e.clientX-sx,e.clientY-sy));lastIn=Date.now();
  if(moved>20){const h=document.querySelector('.hint');if(h)h.hidden=true}
  if(P.size===1){
   if(mode==='rot')cam.yaw-=dx*.008;
   else{const s=cam.dist*.0016,cy=Math.cos(cam.yaw),sy2=Math.sin(cam.yaw);cam.x+=-cy*dx*s-sy2*dy*s;cam.z+=sy2*dx*s-cy*dy*s;clampCam()}
  }else if(P.size===2){
   const[a,b]=[...P.values()],nd=Math.hypot(a.x-b.x,a.y-b.y),na=Math.atan2(b.y-a.y,b.x-a.x);
   if(pd)cam.dist=Math.min(20,Math.max(3.2,cam.dist*pd/nd));
   if(pa!==undefined){let da=na-pa;if(da>Math.PI)da-=2*Math.PI;if(da<-Math.PI)da+=2*Math.PI;cam.yaw-=da}
   pd=nd;pa=na;moved=99;
  }
 });
 const up=e=>{if(!P.has(e.pointerId))return;P.delete(e.pointerId);if(P.size===0&&moved<8&&e.type==='pointerup')pickAt(e);if(P.size<2){pd=0;pa=undefined}};
 cv.addEventListener('pointerup',up);cv.addEventListener('pointercancel',up);
 cv.addEventListener('wheel',e=>{e.preventDefault();cam.dist=Math.min(20,Math.max(3.2,cam.dist*(1+e.deltaY*.001)));lastIn=Date.now()},{passive:false});
 document.addEventListener('keydown',e=>{
  if(/input|textarea/i.test(e.target.tagName))return;const s=.5,cy=Math.cos(cam.yaw),sy2=Math.sin(cam.yaw),k=e.key.toLowerCase();
  if(k==='w'||k==='arrowup'){cam.x-=sy2*s;cam.z-=cy*s}else if(k==='s'||k==='arrowdown'){cam.x+=sy2*s;cam.z+=cy*s}
  else if(k==='a'||k==='arrowleft'){cam.x-=cy*s;cam.z+=sy2*s}else if(k==='d'||k==='arrowright'){cam.x+=cy*s;cam.z-=sy2*s}
  else if(k==='q')cam.yaw+=.2;else if(k==='e')cam.yaw-=.2;else return;
  clampCam();lastIn=Date.now();
 });
}
function clampCam(){cam.x=Math.max(-C0,Math.min(C0,cam.x));cam.z=Math.max(-C0,Math.min(C0,cam.z))}
const _ray=T?new T.Raycaster():null,_pl=T?new T.Plane(new T.Vector3(0,1,0),-.2):null,_v=T?new T.Vector3():null;
function pickAt(e){
 const rc=R.domElement.getBoundingClientRect();
 _ray.setFromCamera(new T.Vector2((e.clientX-rc.left)/rc.width*2-1,-((e.clientY-rc.top)/rc.height)*2+1),CAM);
 if(!_ray.ray.intersectPlane(_pl,_v))return;
 const i=tileAt(_v.x,_v.z);if(i>=0&&typeof tileClick==='function')tileClick(i);
}
function setOverlay(list){
 if(!ovM)return;
 for(let i=0;i<N*N;i++)setI(ovM,i,0,-9,0,0,0,0);
 for(const[i,col,yy]of list){setI(ovM,i,tx(i),yy??topY(i)+.015,tz(i),1,1,1);ovM.setColorAt(i,_c.set(col))}
 ovM.instanceMatrix.needsUpdate=true;if(ovM.instanceColor)ovM.instanceColor.needsUpdate=true;
}
let lastF=0,lastT=0;
function loop(t){
 requestAnimationFrame(loop);
 if(document.hidden||!R)return;
 if(t-lastF<(st.lite?60:32))return;
 const dt=Math.min(.1,(t-lastT)/1000||0);lastT=t;lastF=t;const s=t/1000;
 const pitch=.6+(cam.dist-3.2)/(20-3.2)*.5;
 CAM.position.set(cam.x+cam.dist*Math.cos(pitch)*Math.sin(cam.yaw),cam.dist*Math.sin(pitch),cam.z+cam.dist*Math.cos(pitch)*Math.cos(cam.yaw));CAM.lookAt(cam.x,0,cam.z);
 SUN.position.set(cam.x-7,11,cam.z+5);SUN.target.position.set(cam.x,0,cam.z);SUN.target.updateMatrixWorld();
 S.fog.near=cam.dist+3;S.fog.far=cam.dist+20;
 if(revealQ.length){const q=revealQ.splice(0);buildTerrain();q.forEach(i=>fogAnim.push({i,t0:t}));syncLife(true);if(typeof renderMap==='function')renderMap()}
 for(let k=fogAnim.length-1;k>=0;k--){const f=fogAnim[k],u=Math.min(1,(t-f.t0)/1100);setFog(f.i,1-u);if(u>=1)fogAnim.splice(k,1)}
 for(const a of anim){
  if(a.k==='bob'){a.o.position.y=a.y+Math.sin(s*1.6+a.p)*.015;a.o.rotation.z=Math.sin(s*1.2+a.p)*.04}
  else if(a.k==='fire')a.o.scale.set(1,1+Math.sin(s*9+a.p)*.18+Math.sin(s*23)*.08,1);
  else if(a.k==='flag')a.o.rotation.y=Math.sin(s*2+a.p)*.25;
  else if(a.k==='mote')a.o.position.y=a.y+Math.sin(s*1.5+a.p)*.08;
 }
 for(const g of bg)if(g&&g.userData.pop){const u=Math.min(1,(performance.now()-g.userData.pop)/450);g.scale.setScalar(.3+.7*(1-(1-u)**3));if(u>=1)g.userData.pop=0}
 syncLife(false);
 if(Math.floor(s)%2===0)buildRoads();
 for(const a of agents)stepAgent(a,dt,s);
 for(const b of beasts)stepBeast(b,dt,s);
 R.render(S,CAM);
 const w=R.domElement.clientWidth,h=R.domElement.clientHeight;
 for(const l of labs){_v.set(tx(l.i),l.y,tz(l.i)).project(CAM);l.el.style.transform=`translate(${((_v.x+1)/2*w).toFixed(1)}px,${((1-_v.y)/2*h).toFixed(1)}px) translate(-50%,-50%)`;l.el.style.visibility=_v.z<1?'visible':'hidden'}
}
function thumbs(){
 try{
  const c=document.createElement('canvas'),r=new T.WebGLRenderer({canvas:c,antialias:true,alpha:true,preserveDrawingBuffer:true});
  r.setPixelRatio(1);r.setSize(112,112,false);r.setClearColor(0x000000,0);
  const sc=new T.Scene();sc.add(new T.HemisphereLight('#dfe8f0','#3a2a1c',.9));const d=new T.DirectionalLight('#ffe0b0',.9);d.position.set(-3,5,4);sc.add(d);
  const cm=new T.PerspectiveCamera(30,1,.1,20);cm.position.set(1.55,1.45,1.85);cm.lookAt(0,.12,0);
  const base=new T.Mesh(BX(1,.08,1),M('#5f7f33'));base.position.y=-.04;sc.add(base);
  const o={};
  const sp=new T.Group(),sr=rng(5);const pp=person('m',sr);pp.g.position.set(-.1,0,.1);pp.g.scale.setScalar(1.6);
  mesh(pp.body,PG.spear,'#5a3a22',.07,.2,0);mesh(pp.body,PG.tip,'#c9d1d6',.07,.43,0);mesh(pp.body,PG.helm,'#8d949a',0,.355,0);sp.add(pp.g);
  sc.add(sp);r.render(sc,cm);o.scout=c.toDataURL();sc.remove(sp);
  for(const k of Object.keys(B)){const a0=anim.length,g=mk(k,5,1,true);anim.splice(a0);sc.add(g);r.render(sc,cm);o[k]=c.toDataURL();sc.remove(g)}
  r.dispose();return o;
 }catch(e){return{}}
}
