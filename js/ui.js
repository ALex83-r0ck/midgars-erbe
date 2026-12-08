'use strict';
/* ============ Midgards Erbe: Oberfläche und Start ============ */
const $=id=>document.getElementById(id);
let THUMB={},arm=0;
const costTxt=c=>Object.keys(c).map(r=>`<span data-r="${r}" data-v="${c[r]}">${fmt(c[r])} ${RN[r]}</span>`).join(' · ');

function renderMap(){
 if(!R)return;
 syncBuildings();
 const ov=[],L=[];
 if(sel==='scout'){
  for(let i=0;i<N*N;i++)if(validScout(i))ov.push([i,'#d9a93c',.66]);
  for(const s of st.scouts)ov.push([s.i,'#ffffff',.66]);
 }else if(sel){
  const vals=[];let best=0;
  for(let i=0;i<N*N;i++)if(valid(i,sel)){const v=sel==='hut'?0:delta(i,sel);vals[i]=v;if(v>best)best=v}
  const top=vals.map((v,i)=>[v,i]).filter(x=>x&&x[0]>1e-9).sort((a,b)=>b[0]-a[0]).slice(0,8);
  for(let i=0;i<N*N;i++){
   if(vals[i]!==undefined){const b=best>0&&vals[i]>=best-1e-9;ov.push([i,b?'#d9a93c':'#ffffff'])}
   else if(st.seen[i]&&map[i]==='meadow'&&!st.b[i])ov.push([i,'#000000'])
  }
  for(const[v,i]of top)L.push({i,txt:sg(v),b:v>=best-1e-9});
 }else if(insp!==null)ov.push([insp,'#ffffff',st.seen[insp]?undefined:.66]);
 setOverlay(ov);
 $('lab').innerHTML=L.map(l=>`<div class="lb${l.b?' best':''}">${l.txt}</div>`).join('');
 labs=L.map((l,k)=>({i:l.i,y:topY(l.i)+.16,el:$('lab').children[k]}));
}
function renderBuild(){
 const sc=`<button class="bt${sel==='scout'?' on':''}" data-k="scout" aria-pressed="${sel==='scout'}">${THUMB.scout?`<img src="${THUMB.scout}" alt="">`:'<span class="ph"></span>'}<span><strong>Späher</strong><small>${costTxt(scoutCost())}</small></span></button>`;
 $('blist').innerHTML=sc+Object.keys(B).map(k=>`<button class="bt${sel===k?' on':''}" data-k="${k}" aria-pressed="${sel===k}">${THUMB[k]?`<img src="${THUMB[k]}" alt="">`:'<span class="ph"></span>'}<span><strong>${B[k].n}</strong><small>${costTxt(cost(k))}</small></span></button>`).join('');
}
function bname(t){return t==='long'?'Langhaus des Jarls':B[t].n}
function renderInfo(){
 const el=$('info');
 if(sel==='scout'){
  el.innerHTML=`<h2>Späher aussenden</h2><p>Ein Späher läuft in den Nebel und deckt ein Gebiet von 3×3 Feldern auf. Im Nebel liegen Hügelgräber mit Schätzen und heilige Haine.</p><p class="mut">Kosten: ${costTxt(scoutCost())} · unterwegs: <b id="scn"></b></p><p class="mut">Tippe auf ein gold markiertes Nebelfeld.</p><div class="row"><button class="btn ghost" id="cancel">Fertig</button></div>`;
 }else if(sel){
  const k=sel;el.innerHTML=`<h2>${B[k].n}</h2><p>${B[k].d}</p><p class="mut">Kosten: ${costTxt(cost(k))} · Arbeiter: ${B[k].w}</p><p class="mut">Tippe auf ein hell markiertes Feld. <b style="color:var(--gold)">Gold</b> ist der ertragreichste Platz.</p><div class="row"><button class="btn ghost" id="cancel">Fertig</button></div>`;
 }else if(insp!==null){
  const i=insp,t=st.b[i],tr=TN[map[i]];
  if(!st.seen[i]){el.innerHTML=`<h2>Unerforscht</h2><p class="mut">Dichter Nebel liegt über diesem Land.</p>${validScout(i)?`<div class="row"><button class="btn" id="scoutHere">Späher hierhin (${costTxt(scoutCost())})</button></div>`:'<p class="mut">Zu weit entfernt. Erkunde zuerst die angrenzenden Felder.</p>'}`;return}
  if(!t){
   let txt=map[i]==='meadow'?'Freie Wiese. Wähle unten ein Gebäude, um hier zu bauen.':`Hier kann nicht gebaut werden, aber angrenzende Gebäude profitieren von ${map[i]==='water'?'dem Fjord':map[i]==='forest'?'dem Wald':'dem Berg'}.`;
   if(poi[i]==='barrow')txt='Ein Hügelgrab der Ahnen. Opferstätten daneben erhalten +0,1 Glaube/s.';
   if(poi[i]==='grove')txt='Ein heiliger Hain mit einer uralten Esche. Opferstätten daneben erzeugen doppelten Glauben.';
   if(isRoad(i))txt+=' Ein Trampelpfad führt hier entlang: Gebäude direkt daneben arbeiten 10 % besser.';
   el.innerHTML=`<h2>${poi[i]==='barrow'?'Hügelgrab':poi[i]==='grove'?'Heiliger Hain':tr}</h2><p class="mut">${txt}</p>`;return;
  }
  const l=lvl(i);
  let h=`<h2>${bname(t)} <span class="lvl">Stufe ${l} / ${MAXLV}</span></h2><p>${t==='long'?'Herz der Siedlung: Wohnraum für 5 / 9 / 14 Leute je nach Stufe.':B[t].d}</p>`;
  if(t!=='long'&&t!=='hut')h+=`<p>Ertrag: <b id="iout"></b> · Arbeiter: ${workers(i)}${N4[i].some(isRoad)?' · am Weg +10 %':''}</p>`;
  if(l<MAXLV){const d=upDelta(i),eff=[];if(d.v>1e-9)eff.push(`${sg(d.v)}/s Ertrag`);if(d.cap)eff.push(`+${d.cap} Wohnraum`);if(B[t]?.w)eff.push('+1 Arbeiter');
   h+=`<div class="up"><p><b>Ausbau auf Stufe ${l+1}:</b> ${eff.join(', ')||'größer und prächtiger'}</p><p class="mut">Kosten: ${costTxt(upCost(i))}</p><div class="row"><button class="btn" id="upb">Ausbauen</button>${t!=='long'?'<button class="btn ghost" id="demo">Abreißen</button>':''}</div></div>`}
  else h+=`<p class="mut">Voll ausgebaut.</p>${t!=='long'?'<div class="row"><button class="btn ghost" id="demo">Abreißen</button></div>':''}`;
  el.innerHTML=h;
 }else el.innerHTML=`<h2>Der Jarl wartet</h2><p class="mut">Wähle ein Gebäude und tippe auf ein Feld. Tippe Gebäude an, um sie auszubauen. Wo deine Leute oft laufen, entstehen Wege. Späher erkunden den Nebel.</p>`;
}
function renderGods(){$('gods').innerHTML=Object.keys(G).map(k=>`<div class="god"><h3>${G[k].n}<span>Stufe ${st.gods[k]}</span></h3><p>${G[k].d}</p><button class="btn" data-g="${k}">${fmt(godCost(k))} Glaube</button></div>`).join('')}
function renderSaga(){$('saga').innerHTML=(st.log.length?st.log:['Siedler landen am Fjord und errichten das Langhaus des Jarls.']).map(m=>`<li>${m}</li>`).join('')}
function renderRes(){$('res').innerHTML=RES.map(r=>`<div class="r"><b id="v-${r}"></b><span id="d-${r}"></span></div>`).join('')+`<div class="r"><b id="v-pop"></b><span id="d-pop"></span></div>`}
function renderAll(){renderMap();renderBuild();renderInfo();renderGods();renderSaga();update()}
function update(){
 const c=calc();
 $('age').textContent=`Weltalter ${st.cycle} · ${st.einh} Einherjar (+${st.einh*10} %)`;
 for(const r of RES){$('v-'+r).textContent=fmt(st.res[r]);const d=$('d-'+r);d.textContent=`${RN[r]} ${sr(c.rate[r])}/s`;d.className=c.rate[r]<-1e-9?'neg':''}
 $('v-pop').textContent=`${Math.floor(st.pop)} / ${c.cap}`;
 const dp=$('d-pop');dp.textContent=c.need?`Leute ${Math.round(c.eff*100)} %`:'Leute';dp.className=c.eff<1?'neg':'';
 document.querySelectorAll('[data-r]').forEach(s=>s.classList.toggle('lack',st.res[s.dataset.r]<+s.dataset.v));
 document.querySelectorAll('[data-g]').forEach(b=>b.disabled=st.res.glaube<godCost(b.dataset.g));
 const io=$('iout');
 if(io&&insp!==null&&st.b[insp]){const y=out(insp,st.b[insp]),k=Object.keys(y);io.textContent=k.length?k.map(r=>`${sg(y[r]*c.eff)} ${RN[r]}/s`).join(', '):'verstärkt die Nachbarn'}
 const ub=$('upb');if(ub&&insp!==null&&st.b[insp])ub.disabled=!afford(upCost(insp));
 const sn=$('scn');if(sn)sn.textContent=`${st.scouts.length} / ${MAXSCOUT}`+(st.scouts.length?' (zurück in '+st.scouts.map(s=>Math.max(0,Math.ceil(s.at-st.clock))+' s').join(', ')+')':'');
 const e=Math.floor(Math.sqrt(st.cf/40));
 $('rbar').style.width=Math.min(100,st.cf/RAG*100)+'%';
 $('rtxt').textContent=st.cf<RAG?`Sammle in diesem Weltalter ${fmt(RAG)} Glauben (bisher ${fmt(st.cf)}). Dann kannst du die Welt vergehen lassen: Midgard steigt neu aus dem Meer, mit einer neuen Insel, und gefallene Krieger kehren als Einherjar zurück.`:`Die Götterdämmerung ist bereit. Ragnarök bringt dir ${e} Einherjar (je +10 % auf alle Erträge, für immer). Mehr Glauben vorher bedeutet mehr Einherjar.`;
 const rb=$('rbtn');rb.disabled=st.cf<RAG;rb.textContent=arm?`Wirklich? Erneut tippen (+${e} Einherjar)`:'Ragnarök auslösen';
}
function note(m){$('notet').textContent=m;$('note').hidden=false}
function refresh(){renderMap();renderBuild();renderInfo();update()}
function tileClick(i){
 if(sel==='scout'){if(validScout(i))scout(i);else if(st.seen[i]){sel=null;insp=i;refresh()}return}
 if(sel){if(valid(i,sel))place(i);else if(st.b[i]||!st.seen[i]){sel=null;insp=i;refresh()}return}
 insp=insp===i?null:i;renderMap();renderInfo();update();
}
function scout(i){
 if(st.scouts.length>=MAXSCOUT){note('Alle Späher sind unterwegs. Warte, bis einer zurückkehrt.');return}
 if(!afford(scoutCost())){note('Nicht genug Nahrung für einen Späher.');return}
 if(sendScout(i)){log('Ein Späher bricht in den Nebel auf.');syncLife(true);refresh();save()}
}
function place(i){
 const c=cost(sel);
 if(!afford(c)){note(`Nicht genug Rohstoffe für ${B[sel].n}.`);return}
 for(const r in c)st.res[r]-=c[r];
 st.b[i]=sel;st.lv[i]=1;st.wear[i]=0;routesDirty=true;log(`${B[sel].n} errichtet.`);
 refresh();save();
}
function tab(k){
 document.querySelectorAll('.tabs button').forEach(b=>b.setAttribute('aria-selected',b.dataset.tab===k));
 document.querySelectorAll('.pane').forEach(p=>p.hidden=p.id!=='p-'+k);
}
document.querySelector('.tabs').addEventListener('click',e=>{const b=e.target.closest('[data-tab]');if(b)tab(b.dataset.tab)});
$('blist').addEventListener('click',e=>{const b=e.target.closest('[data-k]');if(!b)return;sel=sel===b.dataset.k?null:b.dataset.k;insp=null;refresh()});
$('info').addEventListener('click',e=>{
 const id=e.target.id;
 if(id==='cancel'){sel=null;refresh()}
 if(id==='scoutHere'&&insp!==null)scout(insp);
 if(id==='upb'&&insp!==null&&st.b[insp]&&lvl(insp)<MAXLV){
  const c=upCost(insp);if(!afford(c))return;for(const r in c)st.res[r]-=c[r];
  st.lv[insp]++;routesDirty=true;log(`${bname(st.b[insp])} auf Stufe ${st.lv[insp]} ausgebaut.`);refresh();save();
 }
 if(id==='demo'&&insp!==null&&st.b[insp]&&st.b[insp]!=='long'){
  const t=st.b[insp];st.b[insp]=null;st.lv[insp]=0;routesDirty=true;const c=cost(t);for(const r in c)st.res[r]+=c[r]*.5;
  log(`${B[t].n} abgerissen.`);insp=null;renderAll();save();
 }
});
$('gods').addEventListener('click',e=>{
 const b=e.target.closest('[data-g]');if(!b)return;const k=b.dataset.g,c=godCost(k);
 if(st.res.glaube<c)return;st.res.glaube-=c;st.gods[k]++;log(G[k].m);renderGods();renderMap();update();save();
});
$('rbtn').addEventListener('click',()=>{
 if(st.cf<RAG)return;
 if(!arm){arm=setTimeout(()=>{arm=0;update()},4000);update();return}
 clearTimeout(arm);arm=0;
 const e=Math.floor(Math.sqrt(st.cf/40)),lite=st.lite;
 newWorld(Math.floor(Math.random()*2e9),st.cycle+1,st.einh+e);st.lite=lite;sel=null;insp=null;
 if(R){clearWorld();cam.x=0;cam.z=0}
 log(`Ragnarök! Die Welt verbrennt und steigt neu aus dem Meer. ${e} Einherjar kehren zurück.`);
 renderAll();save();tab('bau');
});
$('lite').addEventListener('change',e=>{st.lite=e.target.checked;save()});
$('notex').addEventListener('click',()=>{$('note').hidden=true});
document.addEventListener('keydown',e=>{if(e.key==='Escape'&&(sel||insp!==null)){sel=null;insp=null;refresh()}});
const enc=()=>btoa(unescape(encodeURIComponent(JSON.stringify(st))));
document.querySelector('details').addEventListener('toggle',()=>{try{$('exp').value=enc()}catch(e){}});
$('cpy').addEventListener('click',async()=>{$('exp').value=enc();try{await navigator.clipboard.writeText($('exp').value);$('cpym').textContent='Kopiert.'}catch(e){$('exp').select();$('cpym').textContent='Bitte manuell kopieren.'}});
$('impb').addEventListener('click',()=>{
 try{const s=JSON.parse(decodeURIComponent(escape(atob($('imp').value.trim()))));if(!load(s))throw 0;sel=null;insp=null;if(R)clearWorld();renderAll();save();$('impm').textContent='Spielstand geladen.'}
 catch(e){$('impm').textContent='Dieser Code ist ungültig.'}
});
document.addEventListener('visibilitychange',()=>{if(document.hidden)save()});

function start(data){
 let ok=load(data&&data.v===2?data:null);
 if(!ok){try{ok=load(JSON.parse(localStorage.getItem(KEY)))}catch(e){}}
 if(!ok){
  let old=data&&data.v===1?data:null;
  if(!old){try{old=JSON.parse(localStorage.getItem(KEY1))}catch(e){}}
  newWorld(Math.floor(Math.random()*2e9),old?.cycle||1,old?.einh||0);
  if(old&&old.v===1)log('Midgard ist gewachsen: Eine größere Insel ist aus dem Meer gestiegen. Deine Einherjar sind geblieben.');
 }
 $('lite').checked=!!st.lite;
 if(T){try{init3d();clearWorld();THUMB=thumbs()}catch(e){console.error(e);R=null;$('view').insertAdjacentHTML('beforeend','<p class="err">Die 3D-Ansicht konnte nicht starten. Das Spiel läuft trotzdem weiter.</p>')}}
 else $('view').insertAdjacentHTML('beforeend','<p class="err">Die 3D-Bibliothek konnte nicht geladen werden. Prüfe deine Verbindung und lade neu.</p>');
 renderRes();
 const away=(Date.now()-st.t)/1000;
 if(away>60){
  const before={...st.res},dt=Math.min(away,12*3600);simulate(dt);
  const h=Math.floor(dt/3600),m=Math.floor(dt%3600/60);
  const g=RES.map(r=>[r,st.res[r]-before[r]]).filter(([,v])=>v>.5).map(([r,v])=>`+${fmt(v)} ${RN[r]}`).join(', ');
  const msg=`Während du fort warst (${h?h+' h ':''}${m} min): ${g||'kaum Fortschritt'}.`;
  st.log.unshift(msg);note(msg);
 }
 st.t=Date.now();renderAll();
 setTimeout(()=>{const h=document.querySelector('.hint');if(h)h.hidden=true},9000);
 setInterval(()=>{const now=Date.now(),dt=(now-st.t)/1000;st.t=now;const n=st.scouts.length;simulate(Math.min(dt,12*3600));if(st.scouts.length!==n){renderBuild();renderInfo()}update()},250);
 setInterval(save,5000);
 window.claude?.hot?.snapshot?.(()=>st);
}
window.claude?.hot?.ready?window.claude.hot.ready(start):start(window.claude?.hot?.data??{});
