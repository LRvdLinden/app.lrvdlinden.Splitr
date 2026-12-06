
const EZ={lin:t=>t, out:t=>1-Math.pow(1-t,3), io:t=>t<.5?4*t*t*t:1-Math.pow(-2*t+2,3)/2,
  back:t=>{const c1=1.45,c3=c1+1;return 1+c3*Math.pow(t-1,3)+c1*Math.pow(t-1,2)},
  in:t=>t*t*t};
const DEF={x:540,y:960,s:1,r:0,o:1};
function sample(tr,t){
  if(t<=tr[0][0]) return Object.assign({},DEF,tr[0][1]);
  let prev=Object.assign({},DEF,tr[0][1]);
  for(let i=1;i<tr.length;i++){
    const nxt=Object.assign({},prev,tr[i][1]);
    if(t<tr[i][0]){const a=(t-tr[i-1][0])/(tr[i][0]-tr[i-1][0]);const e=EZ[tr[i][2]||'io'](a);
      const o={};for(const k in nxt){o[k]=prev[k]+(nxt[k]-prev[k])*e;}return o;}
    prev=nxt;}
  return prev;
}
function place(el,p){el.style.transform=`translate(${p.x}px,${p.y}px) translate(-50%,-50%) rotate(${p.r}deg) scale(${p.s})`;
  el.style.opacity=Math.max(0,Math.min(1,p.o));}
function capT(id,t){const c=CAP[id];const el=document.getElementById(id);const ws=el.querySelectorAll('.w');
  const [tin,tout,st]=c; const fo=Math.max(0,Math.min(1,(t-tout)/0.35));
  ws.forEach(w=>{const k=+w.dataset.k;const a=Math.max(0,Math.min(1,(t-tin-k*st)/0.5));const e=EZ.out(a);
    const y=(1-e)*70 - EZ.in(fo)*40;w.style.transform=`translateY(${y}px)`;w.style.opacity=Math.min(e,1-fo);});}
window.setT=function(t){
  for(const id in TR){const el=document.getElementById(id); if(el) place(el,sample(TR[id],t));}
  for(const id in CAP) capT(id,t);
  if(window.HOOK) HOOK(t);
};
