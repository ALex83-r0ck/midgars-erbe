'use strict';
/* ============ Midgards Erbe: Spiellogik (ohne Grafik) ============ */
const N=15,C0=7,CENTER=C0*N+C0,KEY='midgards-erbe-v2',KEY1='midgards-erbe-v1',RAG=400,MAXLV=3,ROAD=50,MAXSCOUT=2;
const RES=['nahrung','holz','stein','glaube'];
const RN={nahrung:'Nahrung',holz:'Holz',stein:'Stein',glaube:'Glaube'};
const TN={meadow:'Wiese',forest:'Wald',mount:'Berg',water:'Fjord'};
const HOUSE={long:[5,9,14],hut:[3,5,8]};
const LVM=[1,1.8,2.8];
const B={
 hut:{n:'Hütte',cost:{holz:10},w:0,d:'Wohnraum für 3 / 5 / 8 Leute je nach Stufe. Stärkt benachbarte Opferstätten.'},
 farm:{n:'Hof',cost:{holz:15},w:2,d:'0,6 Nahrung/s, +20 % je benachbartem Hof. Hält Schafe.'},
 fish:{n:'Fischerhütte',cost:{holz:12},w:1,d:'0,4 Nahrung/s je angrenzendem Fjordfeld. Muss am Wasser stehen.'},
 wood:{n:'Holzfäller',cost:{holz:8,nahrung:5},w:1,d:'0,25 Holz/s je angrenzendem Wald.'},
 quarry:{n:'Steinbruch',cost:{holz:20},w:2,d:'0,2 Stein/s je angrenzendem Berg.'},
 temple:{n:'Opferstätte',cost:{holz:20,stein:15},w:1,d:'0,1 Glaube/s, +0,05 je benachbartem Wohnhaus, +0,1 je Hügelgrab, doppelt neben einem heiligen Hain.'},
 hall:{n:'Methalle',cost:{holz:40,stein:30},w:2,d:'+15 % Ertrag je Stufe für alle benachbarten Gebäude.'}
};
const G={
 odin:{n:'Odin',d:'+15 % Glaube je Stufe',base:10,m:'Odin blickt mit seinem einen Auge auf euch. Die Opfer wiegen schwerer.'},
 thor:{n:'Thor',d:'+15 % Holz und Stein je Stufe',base:8,m:'Thors Hammer klingt in Wald und Steinbruch.'},
 freyr:{n:'Freyr',d:'+15 % Nahrung, +10 % Wachstum je Stufe',base:8,m:'Freyr segnet Felder und Fischgründe.'},
 freyja:{n:'Freyja',d:'+10 % Wohnraum je Stufe',base:12,m:'Freyja wacht über eure Herdfeuer.'},
 njord:{n:'Njörd',d:'+25 % Fischfang je Stufe',base:6,m:'Njörd glättet den Fjord. Die Netze sind voll.'}
};
const GM={nahrung:'freyr',holz:'thor',stein:'thor',glaube:'odin'};

let st,map,poi,sel=null,insp=null,routes=[],slots=[],routesDirty=true,revealQ=[];

const nf=(n,d)=>n.toLocaleString('de-DE',{maximumFractionDigits:d});
const fmt=n=>{const a=Math.abs(n);if(a>=1e6)return nf(n/1e6,1)+' Mio';if(a>=1e4)return nf(n/1e3,1)+' k';return nf(n,a<10?2:a<100?1:0)};
const sg=n=>(n<0?'−':'+')+fmt(Math.abs(n));
const sr=n=>(n<0?'−':'+')+nf(Math.abs(n),Math.abs(n)<.1&&n?2:1);
const NB=Array.from({length:N*N},(_,i)=>{const x=i%N,y=i/N|0,o=[];for(let dy=-1;dy<=1;dy++)for(let dx=-1;dx<=1;dx++){if(!dx&&!dy)continue;const X=x+dx,Y=y+dy;if(X>=0&&Y>=0&&X<N&&Y<N)o.push(Y*N+X)}return o});
const N4=Array.from({length:N*N},(_,i)=>{const x=i%N,y=i/N|0;return[[0,-1],[1,0],[0,1],[-1,0]].map(([dx,dy])=>[x+dx,y+dy]).filter(([X,Y])=>X>=0&&Y>=0&&X<N&&Y<N).map(([X,Y])=>Y*N+X)});
const cheb=(a,b)=>Math.max(Math.abs(a%N-b%N),Math.abs((a/N|0)-(b/N|0)));

function rng(seed){let s=Math.abs(Math.floor(seed))%2147483646+1;return()=>(s=s*16807%2147483647)/2147483647}
function noise(seed,sc){
 const r=rng(seed),W=Math.ceil(N/sc)+3,g=Array.from({length:W*W},r),sm=t=>t*t*(3-2*t);
 return(x,y)=>{const fx=x/sc,fy=y/sc,ix=Math.floor(fx),iy=Math.floor(fy),u=sm(fx-ix),v=sm(fy-iy),a=g[iy*W+ix],b=g[iy*W+ix+1],c=g[(iy+1)*W+ix],d=g[(iy+1)*W+ix+1];return a+(b-a)*u+(c-a)*v+(a-b-c+d)*u*v};
}
function genMap(seed){
 let t=null;
 for(let k=0;k<40;k++){
  const s=seed+k*1013,h=noise(s,4),mn=noise(s+1,3.2),fo=noise(s+2,2.8),c=(N-1)/2;t=[];
  for(let y=0;y<N;y++)for(let x=0;x<N;x++){
   const d=Math.hypot(x-c,y-c)/c,e=h(x,y)*.55+(1-d)*.9;
   t.push(e<.45?'water':(mn(x,y)>.6&&d>.3)?'mount':fo(x,y)>.52?'forest':'meadow');
  }
  for(let dy=-1;dy<=1;dy++)for(let dx=-1;dx<=1;dx++)t[CENTER+dy*N+dx]='meadow';
  const cnt=v=>t.filter(q=>q===v).length,near=v=>t.filter((q,i)=>q===v&&cheb(i,CENTER)<=3).length;
  if(N*N-cnt('water')>=85&&cnt('meadow')>=40&&cnt('forest')>=16&&cnt('mount')>=8&&near('forest')>=3)break;
 }
 const r=rng(seed+77),p={};
 const pick=(v,n,kind)=>{const c=t.map((_,i)=>i).filter(i=>t[i]===v&&cheb(i,CENTER)>=4);for(let k=0;k<n&&c.length;k++)p[c.splice(Math.floor(r()*c.length),1)[0]]=kind};
 pick('meadow',4,'barrow');pick('forest',2,'grove');
 return{t,p};
}
function fresh(seed,cycle,einh){
 const s={v:2,seed,cycle,einh,res:{nahrung:30,holz:50,stein:0,glaube:0},pop:4,b:Array(N*N).fill(null),lv:Array(N*N).fill(0),seen:Array(N*N).fill(0),wear:Array(N*N).fill(0),looted:{},scouts:[],nScout:0,gods:{odin:0,thor:0,freyr:0,freyja:0,njord:0},cf:0,clock:0,t:Date.now(),log:[],lite:false};
 s.b[CENTER]='long';s.lv[CENTER]=1;
 for(let i=0;i<N*N;i++)if(cheb(i,CENTER)<=3)s.seen[i]=1;
 return s;
}
const lvl=i=>st.lv[i]||1;
const count=t=>st.b.filter(b=>b===t).length;
const cost=(t,x=0)=>{const o={};for(const r in B[t].cost)o[r]=Math.ceil(B[t].cost[r]*1.15**(count(t)+x));return o};
const afford=c=>Object.keys(c).every(r=>st.res[r]>=c[r]);
const isRoad=i=>st.wear[i]>=ROAD&&!st.b[i];
const passable=i=>st.seen[i]&&(map[i]==='meadow'||map[i]==='forest')&&poi[i]!=='barrow';
const valid=(i,t)=>st.seen[i]&&map[i]==='meadow'&&!poi[i]&&!st.b[i]&&(t!=='fish'||NB[i].some(j=>map[j]==='water'));
const workers=i=>{const t=st.b[i];return t&&B[t]&&B[t].w?B[t].w+lvl(i)-1:0};
const godCost=k=>Math.ceil(G[k].base*1.7**st.gods[k]);
const scoutCost=()=>({nahrung:Math.ceil(15*1.3**st.nScout)});
const validScout=i=>!st.seen[i]&&NB[i].some(j=>st.seen[j])&&!st.scouts.some(s=>s.i===i);
function upCost(i){
 const t=st.b[i],l=lvl(i),bs=t==='long'?{holz:30,stein:10}:B[t].cost,o={};
 for(const r in bs)o[r]=Math.ceil(bs[r]*3*l**1.5);
 if(!o.stein)o.stein=Math.ceil(8*l**1.5);
 return o;
}
function base(i,t){
 const n=NB[i],c=f=>n.filter(f).length;
 switch(t){
  case 'farm':return{nahrung:.6*(1+.2*c(j=>st.b[j]==='farm'))};
  case 'fish':return{nahrung:.4*c(j=>map[j]==='water')*(1+.25*st.gods.njord)};
  case 'wood':return{holz:.25*c(j=>map[j]==='forest')};
  case 'quarry':return{stein:.2*c(j=>map[j]==='mount')};
  case 'temple':return{glaube:(.1+.05*c(j=>HOUSE[st.b[j]])+.1*c(j=>poi[j]==='barrow'))*(c(j=>poi[j]==='grove')?2:1)};
 }
 return{};
}
function out(i,t){
 const y=base(i,t),h=NB[i].reduce((a,j)=>a+(st.b[j]==='hall'?.15*lvl(j):0),0);
 const road=N4[i].some(isRoad)?1.1:1,m=(1+h)*(1+.1*st.einh)*LVM[lvl(i)-1]*road;
 for(const r in y)y[r]*=m*(1+.15*st.gods[GM[r]]);
 return y;
}
function calc(){
 let cap=0,need=0;const g={nahrung:0,holz:0,stein:0,glaube:0};
 st.b.forEach((t,i)=>{if(!t)return;cap+=HOUSE[t]?HOUSE[t][lvl(i)-1]:0;need+=workers(i);const y=out(i,t);for(const r in y)g[r]+=y[r]});
 cap=Math.floor(cap*(1+.1*st.gods.freyja));
 const eff=need?Math.min(1,st.pop/need):1,rate={};
 for(const r of RES)rate[r]=g[r]*eff;
 rate.nahrung-=.1*st.pop;
 return{g,rate,cap,need,eff};
}
const gsum=g=>RES.reduce((a,r)=>a+g[r],0);
function delta(i,t){const a=gsum(calc().g);st.b[i]=t;st.lv[i]=1;const b=gsum(calc().g);st.b[i]=null;st.lv[i]=0;return b-a}
function upDelta(i){const c0=calc(),a=gsum(c0.g),ca=c0.cap;st.lv[i]++;const c1=calc();st.lv[i]--;return{v:gsum(c1.g)-a,cap:c1.cap-ca}}
function pathFind(from,goal){
 const prev=new Array(N*N).fill(-1);prev[from]=from;const q=[from];let h=0;
 while(h<q.length){const a=q[h++];if(a!==from&&goal(a)){const p=[a];let c=a;while(c!==from){c=prev[c];p.push(c)}return p.reverse()}
  for(const b of N4[a])if(prev[b]<0&&passable(b)){prev[b]=a;q.push(b)}}
 return null;
}
function computeRoutes(){
 routes=[];slots=[];
 st.b.forEach((t,i)=>{if(!workers(i))return;const p=pathFind(i,j=>!!HOUSE[st.b[j]]);routes.push({i,p});for(let k=0;k<workers(i);k++)slots.push(i)});
 routesDirty=false;
}
function reveal(c,rad){
 for(let i=0;i<N*N;i++)if(cheb(i,c)<=rad&&!st.seen[i]){
  st.seen[i]=1;revealQ.push(i);
  if(poi[i]==='barrow'&&!st.looted[i]){
   st.looted[i]=1;const r=rng(st.seed+i),m=1+.5*(st.cycle-1),l={holz:Math.round((40+r()*40)*m),stein:Math.round((20+r()*30)*m),glaube:Math.round((10+r()*15)*m)};
   for(const k in l)st.res[k]+=l[k];
   const msg=`Ein Hügelgrab! Die Späher bergen ${Object.keys(l).map(k=>l[k]+' '+RN[k]).join(', ')}.`;log(msg);if(typeof note==='function')note(msg);
  }
  if(poi[i]==='grove')log('Ein heiliger Hain! Opferstätten daneben erzeugen doppelten Glauben.');
 }
 routesDirty=true;
}
function tick(dt){
 st.clock+=dt;
 const c=calc();
 for(const r of RES)st.res[r]=Math.max(0,st.res[r]+c.rate[r]*dt);
 st.cf+=c.rate.glaube*dt;
 if(st.res.nahrung<=0&&c.rate.nahrung<0)st.pop=Math.max(1,st.pop-.1*dt);
 else if(st.pop<c.cap)st.pop=Math.min(c.cap,st.pop+.15*(1+.1*st.gods.freyr)*dt);
 if(st.pop>c.cap)st.pop=Math.max(1,c.cap);
 if(routesDirty)computeRoutes();
 for(const r of routes){if(!r.p)continue;const w=workers(r.i)*c.eff*.5*dt;for(let k=1;k<r.p.length-1;k++){const j=r.p[k];if(!st.b[j])st.wear[j]=Math.min(100,st.wear[j]+w)}}
 for(let k=st.scouts.length-1;k>=0;k--){const s=st.scouts[k];if(st.clock>=s.at){st.scouts.splice(k,1);reveal(s.i,1);log('Ein Späher kehrt mit Kunde aus dem Nebel zurück.')}}
}
function simulate(dt){if(dt<=2){tick(dt);return}const n=Math.min(3000,Math.ceil(dt)),s=dt/n;for(let k=0;k<n;k++)tick(s)}
function log(m){st.log.unshift(m);st.log.length=Math.min(st.log.length,12);if(typeof renderSaga==='function')renderSaga()}
function autoPlace(t){let best=-1,bv=0;for(let i=0;i<N*N;i++)if(valid(i,t)){const v=delta(i,t);if(v>bv){bv=v;best=i}}if(best>=0){st.b[best]=t;st.lv[best]=1}}
function setWorld(seed){const g=genMap(seed);map=g.t;poi=g.p;routesDirty=true;revealQ=[]}
function newWorld(seed,cycle,einh){st=fresh(seed,cycle,einh);setWorld(seed);autoPlace('wood');autoPlace('fish');autoPlace('farm')}
function sendScout(i){
 const c=scoutCost();if(!afford(c)||!validScout(i)||st.scouts.length>=MAXSCOUT)return false;
 for(const r in c)st.res[r]-=c[r];st.nScout++;
 st.scouts.push({i,at:st.clock+4+1.6*cheb(i,CENTER)});
 return true;
}
function save(){st.t=Date.now();try{localStorage.setItem(KEY,JSON.stringify(st))}catch(e){}}
function load(s){
 const A=a=>Array.isArray(a)&&a.length===N*N;
 if(!s||s.v!==2||!A(s.b)||!A(s.lv)||!A(s.seen)||!A(s.wear)||!s.res)return false;
 s.gods=Object.assign({odin:0,thor:0,freyr:0,freyja:0,njord:0},s.gods);
 s.log=s.log||[];s.scouts=s.scouts||[];s.looted=s.looted||{};s.clock=s.clock||0;
 st=s;setWorld(s.seed);return true;
}
