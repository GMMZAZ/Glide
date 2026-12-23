const HOST = 'local.glide.tabs';
let port = null, state = 'connecting', enabled = true, reverse = false;
let sensitivity=1.6, inertia=true;
const validGain=value=>Number.isFinite(value) && value>=0.5 && value<=3;
let queue = Promise.resolve();
let retry, retries = 0;

function show(status) {
  state = status;
  chrome.action.setBadgeBackgroundColor({color:'#E6B84E'});
  chrome.action.setBadgeText({text: status === 'paused' ? 'Ⅱ' :
    ['offline','unavailable'].includes(status) ? '!' : ''});
}

let coastTimer, lastGesture, generation=0;

function brake() {
  clearTimeout(coastTimer);
  lastGesture=null;
  generation++;
}

async function changeTab(step, token, anchor) {
  const win = await chrome.windows.getLastFocused({windowTypes:['normal']});
  if (!win?.focused || (anchor && anchor.windowId!==win.id)) return {result:'focus'};
  const tabs = (await chrome.tabs.query({windowId:win.id})).sort((a,b)=>a.index-b.index);
  const i = tabs.findIndex(t=>t.active);
  if (tabs.length < 2 || i < 0) return {result:'single'};
  if (anchor && (token!==generation || tabs[i].id!==anchor.tabId)) return {result:'cancel'};
  const next = tabs[i+step];
  if (!next) return {result:'edge'};
  await chrome.tabs.update(next.id,{active:true});
  return {result:'ok',tabId:next.id,windowId:win.id,edge:!tabs[i+2*step]};
}

function move(step, token, anchor) {
  queue = queue.then(()=>changeTab(step,token,anchor)).catch(()=>({result:'error'}));
  return queue;
}

// Continue only from the last tab the gesture actually selected. Longer
// intervals produce a gradual stop. Never carry momentum into another window.
function coast(amount) {
  if (!inertia || !lastGesture || Math.sign(amount)!==lastGesture.direction) return;
  const token=generation;
  const direction=lastGesture.direction;
  const advance=(anchor,remaining)=>{
    if (token!==generation || !remaining || anchor.result!=='ok' || anchor.edge) return;
    const delay=[0,178,132,100,78][remaining];
    coastTimer=setTimeout(async()=>{
      if (token!==generation) return;
      const next=await move(direction,token,anchor);
      advance(next,remaining-1);
    },delay);
  };
  lastGesture.selection.then(anchor=>advance(anchor,Math.abs(amount)));
  lastGesture=null;
}

chrome.windows.onFocusChanged.addListener(brake);

function disconnect() {
  brake();
  clearTimeout(retry);
  const previous = port;
  port = null;
  previous?.disconnect();
}
function connect() {
  disconnect();
  if (!enabled) {show('paused');return;}
  show('connecting');
  const current = chrome.runtime.connectNative(HOST);
  port = current;
  current.onMessage.addListener(data=>{
    if (port!==current || !enabled) return;
    if (data.state==='ready') {
      retries=0;show('ready');
      current.postMessage({sensitivity});
    }
    if (data.state==='unavailable') show('unavailable');
    if (state==='ready' && (data.step===1 || data.step===-1)) {
      brake();
      const direction=reverse ? -data.step : data.step;
      lastGesture={direction,selection:move(direction)};
    } else if (data.brake) {
      brake();
    } else if (state==='ready' && Number.isInteger(data.coast) && Math.abs(data.coast)<=4) {
      coast(reverse ? -data.coast : data.coast);
    }
  });
  current.onDisconnect.addListener(()=>{
    void chrome.runtime.lastError;
    if (current!==port) return;
    brake();
    port=null;
    show('offline');
    if (enabled && retries<3) retry=setTimeout(connect,1000*2**retries++);
  });
}

const init=chrome.storage.local.get({enabled:true,reverse:false,inertia:true,sensitivity:1.6}).then(prefs=>{
  enabled=prefs.enabled;reverse=prefs.reverse;inertia=prefs.inertia;
  if (validGain(prefs.sensitivity)) sensitivity=prefs.sensitivity;
  connect();
});
chrome.runtime.onInstalled.addListener(()=>{void init});
chrome.runtime.onStartup.addListener(()=>{void init});
chrome.runtime.onMessage.addListener((message,sender,respond)=>{
  if (sender.id !== chrome.runtime.id) return;
  init.then(async()=>{
    if (message.type==='enable' && typeof message.value==='boolean') {
      brake();
      enabled=message.value;
      await chrome.storage.local.set({enabled});
      retries=0;connect();
    }
    if (message.type==='reverse' && typeof message.value==='boolean') {
      brake();
      reverse=message.value;
      await chrome.storage.local.set({reverse});
    }
    if (message.type==='inertia' && typeof message.value==='boolean') {
      brake();
      inertia=message.value;
      await chrome.storage.local.set({inertia});
    }
    if (message.type==='sensitivity' && validGain(message.value)) {
      sensitivity=Math.round(message.value*10)/10;
      if (state==='ready') port?.postMessage({sensitivity});
      await chrome.storage.local.set({sensitivity});
    }
    if (message.type==='retry') {retries=0;connect();}
    if (message.type==='move' && Math.abs(message.step)===1) {
      brake();
      const {result}=await move(Number(message.step));
      return {result};
    }
    return {state,enabled,reverse,sensitivity,inertia};
  }).then(respond,()=>respond({state:'offline'}));
  return true;
});
