const el=id=>document.getElementById(id);
const send=(type,props={})=>chrome.runtime.sendMessage({type,...props});
const statuses={
  ready:['Trackpad conectado','Desliza un dedo por la parte central del borde superior, sin hacer clic.'],
  connecting:['Conectando…','Comprobando el trackpad de tu Mac.'],
  paused:['Gesto en pausa','Activa el interruptor para volver a usar el borde superior.'],
  offline:['Sin conexión','Comprueba que el lector local de Glide Tabs está instalado en este Mac.'],
  unavailable:['Trackpad no disponible','Abre la tapa de tu MacBook y vuelve a conectar.']
};
const gain=el('gain');
function renderGain(value){
  el('amount').textContent=value.toFixed(1).replace('.',',')+'×';
  gain.setAttribute('aria-valuetext',el('amount').textContent);
}
gain.oninput=()=>{
  const value=gain.valueAsNumber;
  renderGain(value);
  send('sensitivity',{value});
};
async function refresh(){
  const {state,enabled,reverse,sensitivity,inertia}=await send('status');
  // Status polling should never pull the thumb back during a drag.
  if (gain.disabled && Number.isFinite(sensitivity)) {
    gain.value=sensitivity;
    renderGain(sensitivity);
    gain.disabled=false;
  }
  el('enabled').checked=enabled;
  el('reverse').checked=reverse;
  el('inertia').checked=inertia;
  const [title,detail]=statuses[state] || statuses.offline;
  el('status').textContent=title;
  el('help').textContent=detail;
  el('retry').hidden= !['offline','unavailable'].includes(state);
}
el('enabled').onchange=async e=>{await send('enable',{value:e.target.checked});refresh()};
el('inertia').onchange=e=>send('inertia',{value:e.target.checked});
el('reverse').onchange=e=>send('reverse',{value:e.target.checked});
el('retry').onclick=async()=>{await send('retry');refresh()};
for(const [id,step] of [['prev',-1],['next',1]]){
  el(id).onclick=async()=>{
    const {result}=await send('move',{step});
    if(result==='ok')return window.close();
    el('info').hidden=false;
    if(result==='edge') {
      el('info').textContent=step>0?'Ya estás en la última pestaña.':'Ya estás en la primera pestaña.';
      return;
    }
    el('info').textContent=result==='single'?'Abre una segunda pestaña para probarlo.':'Selecciona una ventana normal de Chrome.';
  }
}
refresh();
setInterval(refresh,1300);
