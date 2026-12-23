const assert = require("node:assert/strict");
const event=()=>({addListener(fn){this.fn=fn}});
let focused=true;
let active=1;
let tabs=[0,1,2].map(n=>({id:n+10,index:n,get active(){return active===n}}));
let port;
const stored={};
global.chrome={
  storage:{local:{get:async defaults=>({...defaults,...stored}),set:async values=>Object.assign(stored,values)}},
  action:{setBadgeText(){},setBadgeBackgroundColor(){}},
  runtime:{id:"test",onInstalled:event(),onStartup:event(),onMessage:event(),
    connectNative(name){
      assert.equal(name,"local.glide.tabs");
      return port={sent:[],postMessage(m){this.sent.push(m)},onMessage:event(),onDisconnect:event(),disconnect(){this.closed=true}};
    }},
  windows:{onFocusChanged:event(),getLastFocused:async()=>({focused,id:20})},
  tabs:{query:async({windowId})=>{assert.equal(windowId,20);return [...tabs].reverse()},
    update:async(id,options)=>{assert.deepEqual(options,{active:true});active=id-10}}
};
require('../Glide Tabs/worker.js');
const msg=(type,value)=>new Promise(resolve=>chrome.runtime.onMessage.fn({type,value},{id:'test'},resolve));
const settle=()=>new Promise(resolve=>setImmediate(resolve));
(async()=>{
  await settle();
  port.onMessage.fn({state:"ready"});
  assert.equal((await msg('status')).state,'ready');
  assert.deepEqual(port.sent,[{sensitivity:1.6}]);
  await msg('sensitivity',2.4);
  assert.deepEqual(port.sent.at(-1),{sensitivity:2.4});
  assert.equal(stored.sensitivity,2.4);
  for(const bad of [0,3.2,NaN,null,'1.2']) await msg('sensitivity',bad);
  assert.equal(port.sent.length,2);
  assert.equal((await msg('status')).sensitivity,2.4);
  port.onMessage.fn({step:1});port.onMessage.fn({step:1});
  await settle();assert.equal(active,2);
  const click=step=>new Promise(resolve=>chrome.runtime.onMessage.fn({type:'move',step},{id:'test'},resolve));
  assert.equal((await click(1)).result,'edge');
  port.onMessage.fn({step:-1});port.onMessage.fn({step:-1});port.onMessage.fn({step:-1});
  await settle();assert.equal(active,0);
  assert.equal((await click(-1)).result,'edge');
  console.log("OK: sin salto entre extremos, con gesto y botones");
  assert.equal((await msg('status')).inertia,true);
  tabs=Array.from({length:8},(_,n)=>({id:n+10,index:n,get active(){return active===n}}));
  const flick=coast=>{
    port.onMessage.fn({step:Math.sign(coast)});
    port.onMessage.fn({coast});
  };
  const wait=ms=>new Promise(resolve=>setTimeout(resolve,ms));
  flick(4);await wait(640);assert.equal(active,5);
  flick(4);await wait(330);assert.equal(active,7);
  active=2;flick(-4);await wait(330);assert.equal(active,0);
  flick(3);await settle();port.onMessage.fn({brake:true});
  await wait(240);assert.equal(active,1);
  flick(3);await settle();chrome.windows.onFocusChanged.fn(-1);
  await wait(240);assert.equal(active,2);
  flick(2);await settle();active=1;
  await wait(240);assert.equal(active,1);
  await msg('inertia',false);flick(3);await wait(240);assert.equal(active,2);
  await msg('inertia',true);await msg('reverse',true);
  active=5;flick(2);await wait(420);assert.equal(active,2);
  await msg('reverse',false);await msg('inertia',false);
  console.log("OK: frenado, límites con inercia, cambio de foco, selección manual, inversión y desactivación");
  focused=false;port.onMessage.fn({step:-1});await settle();assert.equal(active,2);
  focused=true;await msg("reverse",true);port.onMessage.fn({step:1});await settle();assert.equal(active,1);
  await msg("enable",false);assert(port.closed);
  port.onMessage.fn({step:1});await settle();assert.equal(active,1);
  await msg("enable",true);port.onMessage.fn({state:"ready"});
  assert.deepEqual(port.sent,[{sensitivity:2.4}]);
  await msg('enable',false);
  await msg('sensitivity',0.5);
  await msg('enable',true);
  port.onMessage.fn({state:"ready"});
  assert.deepEqual(port.sent,[{sensitivity:0.5}]);
  delete require.cache[require.resolve('../Glide Tabs/worker.js')];
  require('../Glide Tabs/worker.js');
  await settle();
  port.onMessage.fn({state:"ready"});
  assert.deepEqual(port.sent,[{sensitivity:0.5}]);
  assert.equal((await msg("status")).inertia,false);
  console.log("OK: sensibilidad, inercia guardada, pausa y reinicio");
  tabs=[tabs[1]];port.onMessage.fn({step:-1});await settle();assert.equal(active,1);
  console.log("OK: orden, ventana activa, inversión, pausa, reconexión y pestaña única");
})().catch(err=>{console.error(err);process.exitCode=1});
