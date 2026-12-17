
const defs=[
["capacity","Battery energy","Wh",100,1500,25,700,0,"solar"],
["area","PV area","m²",0,1.5,.01,.65,2,"solar"],
["pv_eff","PV efficiency","%",.1,.5,.01,.35,0,"solar",100],
["mass","Aircraft mass","kg",5,12,.1,8,1,"air"],
["pv_mass","PV system mass removed for no-PV","kg",0,3,.05,0,2,"air"],
["prop_eff","Propulsion efficiency","%",.4,.95,.01,.8,0,"air",100],
["aux","Auxiliary load","W",0,60,.5,5,1,"air"],
["speed","Cruise speed","m/s",8,25,.5,14,1,"advanced"],
["ld","Lift / drag ratio","",8,35,1,22,0,"advanced"],
["mppt","MPPT efficiency","%",.5,1,.01,.95,0,"advanced",100],
["initial","Initial SOC","%",20,100,1,100,0,"advanced"],
["irradiance","Irradiance multiplier","×",0,1.5,.05,1,2,"advanced"],
["tilt","Panel tilt south","°",0,60,1,0,0,"advanced"],
["takeoff_s","Takeoff duration","s",1,3600,1,30,0,"phase"],
["takeoff_w","Takeoff propulsion","W",0,1500,1,900,0,"phase"],
["climb_s","Climb duration","s",1,3600,1,120,0,"phase"],
["climb_w","Climb propulsion","W",0,1500,1,500,0,"phase"],
["glide_s","Glide duration","s",1,3600,1,120,0,"phase"],
["glide_w","Glide propulsion","W",0,1500,1,0,0,"phase"],
["landing_s","Landing duration","s",1,3600,1,60,0,"phase"],
["landing_w","Landing propulsion","W",0,1500,1,100,0,"phase"]];
const $=id=>document.getElementById(id);
for(const [k,label,unit,min,max,step,value,decimals,group,scale=1] of defs){
 const el=document.createElement('div');el.className='field';
 el.innerHTML='<div class="field-row"><label for="'+k+'">'+label+' ('+unit+')</label><input class="number" type="number" aria-label="'+label+' precise value" id="'+k+'-num" min="'+min*scale+'" max="'+max*scale+'" step="'+step*scale+'"></div><input type="range" id="'+k+'" min="'+min+'" max="'+max+'" step="'+step+'" value="'+value+'">';
 $(group+'-controls').append(el);
 const update=()=>{$(k+'-num').value=(Number($(k).value)*scale).toFixed(decimals)};
 $(k).addEventListener('input',()=>{update();schedule()});
 $(k+'-num').addEventListener('change',()=>{const n=Number($(k+'-num').value)/scale;if(Number.isFinite(n))$(k).value=Math.min(max,Math.max(min,n));update();schedule()});
 update();
}
let result=null, timer, latest=0, controller;
function readInputs(){return Object.fromEntries([['weather',$('weather').value],['mode',$('mode').value],...defs.map(d=>[d[0],Number($(d[0]).value)])])}
function schedule(){clearTimeout(timer);$('season-status').textContent='Inputs changed — rerun seasonal comparison.';$('cruise-duration').textContent='Cruise duration: '+fmt((86400-['takeoff_s','climb_s','glide_s','landing_s'].reduce((a,k)=>a+Number($(k).value),0))/3600,3)+' h';$('download').disabled=true;timer=setTimeout(run,350)}
const fmt=(n,d=1)=>n==null?'—':Number(n).toFixed(d);
const timeLabel=m=>m.reserve_time==null?(m.completed_h>=24?'≥24 h':'Incomplete'):fmt(m.reserve_time,2)+' h';
const constraintLabel=m=>m.violation_time==null?(m.completed_h>=24?'≥24 h':'Incomplete'):fmt(m.violation_time,2)+' h';
function val(id,t,color){const e=$(id);e.className='val '+(color||'');e.innerHTML=t}
function chart(id, series, cfg){
 const svg=$(id);svg.innerHTML='';
 const NS='http://www.w3.org/2000/svg', width=Number(svg.viewBox.baseVal.width),height=Number(svg.viewBox.baseVal.height);
 const m={l:48,r:12,t:10,b:32}, w=width-m.l-m.r,h=height-m.t-m.b;
 const duration=cfg.duration||24;const x=t=>m.l+t/duration*w,y=v=>m.t+(cfg.max-v)/(cfg.max-cfg.min)*h;
 const add=(tag,attrs,parent=svg)=>{const n=document.createElementNS(NS,tag);for(const [k,v] of Object.entries(attrs)) n.setAttribute(k,String(v));parent.append(n);return n};
 const txt=(x,y,s,anchor='middle')=>{let n=add('text',{x,y,'text-anchor':anchor,class:'axis'});n.textContent=s;return n};
 const defsSvg=add('defs',{}); const cp=add('clipPath',{id:id+'-clip'},defsSvg);add('rect',{x:m.l,y:m.t,width:w,height:h},cp);
 for(let i=0;i<=4;i++){const v=cfg.min+(cfg.max-cfg.min)*i/4;add('line',{x1:m.l,y1:y(v),x2:width-m.r,y2:y(v),class:'grid'});txt(m.l-7,y(v)+4,fmt(v,cfg.decimals||0),'end')}
 for(let j=0;j<=4;j++){const t=j*duration/4;add('line',{x1:x(t),y1:m.t,x2:x(t),y2:m.t+h,class:'grid'});txt(x(t),height-10,fmt(t,0)+(cfg.timeUnit||'h'))}
 const g=add('g',{'clip-path':'url(#'+id+'-clip)'});
 for(const v of cfg.refs||[]){const yy=y(v);add('line',{x1:m.l,x2:width-m.r,y1:yy,y2:yy,stroke:'#f28d8d','stroke-width':1.5,'stroke-dasharray':'5 4'},g)}
 for(const s of series){let valid=s.data.filter(v=>Number.isFinite(v[s.key]));let p=valid.map((v,i)=>(i?'L':'M')+x(v.t).toFixed(2)+','+y(v[s.key]).toFixed(2)).join(' ');if(s.fill&&valid.length){add('path',{d:p+' L'+x(valid.at(-1).t)+' '+y(cfg.min)+' L'+x(valid[0].t)+' '+y(cfg.min)+' Z',fill:s.color,opacity:.08},g)}add('path',{d:p,fill:'none',stroke:s.color,'stroke-width':2,'stroke-linejoin':'round'},g)}
 const hover=add('g',{visibility:'hidden'}),line=add('line',{y1:m.t,y2:m.t+h,class:'cursor'},hover);
 const bg=add('rect',{class:'tooltip',rx:5,width:142,height:21+18*series.length},hover);
 const title=add('text',{class:'tiptext','font-weight':700},hover);
 const texts=series.map(s=>add('text',{class:'tiptext'},hover));
 const ov=add('rect',{x:m.l,y:m.t,width:w,height:h,fill:'transparent'});
 ov.addEventListener('pointermove',e=>{let pt=svg.createSVGPoint();pt.x=e.clientX;pt.y=e.clientY;let c=pt.matrixTransform(svg.getScreenCTM().inverse());let t=Math.max(0,Math.min(duration,(c.x-m.l)/w*duration)),xx=x(t),bx=Math.min(width-148,xx+8);line.setAttribute('x1',xx);line.setAttribute('x2',xx);bg.setAttribute('x',bx);bg.setAttribute('y',m.t+4);title.setAttribute('x',bx+7);title.setAttribute('y',m.t+19);title.textContent=fmt(t,2)+' '+(cfg.timeUnit||'h');series.forEach((s,i)=>{let v=s.data.reduce((a,b)=>Math.abs(b.t-t)<Math.abs(a.t-t)?b:a,s.data[0]);texts[i].setAttribute('x',bx+7);texts[i].setAttribute('y',m.t+36+i*18);texts[i].textContent=s.name+': '+(t>s.data.at(-1).t+.02?'—':fmt(v[s.key],1)+' '+cfg.unit)});hover.setAttribute('visibility','visible')});
 ov.addEventListener('pointerleave',()=>hover.setAttribute('visibility','hidden'));
}
function renderCharts(){
 const s=result.solar.trace,n=result.no_solar.trace,m=result.solar.metrics;
 chart('soc-chart',[{data:s,key:'soc',name:'PV',color:'#51cdd8',fill:true},{data:n,key:'soc',name:'No PV',color:'#f3c779'}],{min:0,max:100,refs:[20],unit:'%'});
 const full=$('fullpower').checked, pvMax=Math.max(...s.map(x=>x.pv)), loadMax=Math.max(...s.map(x=>x.load)), cruise=m.cruise_w*(result.parameters.mode==='stress'?1.05:1)+result.parameters.aux;
 const ymax=Math.max(20,Math.ceil(Math.max(pvMax,full?loadMax:cruise)/20)*20);
 chart('power-chart',[{data:s,key:'pv',name:'PV',color:'#51cdd8',fill:true},{data:s,key:'load',name:'Demand',color:'#f3c779'}],{min:0,max:ymax,unit:'W'});
 $('power-note').textContent=full?'Full instantaneous scale.':'Cruise scale; transition peaks above the axis are clipped. Check Full peaks.';
 chart('voltage-chart',[{data:s,key:'voltage',name:'With PV',color:'#51cdd8'},{data:n,key:'voltage',name:'No PV',color:'#f3c779'}],{min:Math.min(16,Math.floor(m.min_voltage||18),Math.floor(result.no_solar.metrics.min_voltage||18)),max:26,refs:[18,25.2],unit:'V',decimals:1});
}
function render(r){
 result=r;const a=r.solar.metrics,b=r.no_solar.metrics;
 $('source').textContent=r.solar.date+' · '+r.parameters.mode+' case · 1 Hz model · '+r.solar.source;
 val('pass',a.passed?'PASS':'FAIL',a.passed?'green':'red');val('minSOC',fmt(a.min_soc,1)+'<small> %</small>',a.min_soc>=20?'green':'red');
 const av=a.violation_time,bv=b.violation_time;
 let extra='—',extraColor='';
 if(bv!==null&&(av!==null||a.completed_h>=24)){const diff=(av??24)-bv;extra=(av===null?'≥':diff>0?'+':'')+fmt(diff,2)+'<small> h</small>';extraColor=diff>=0?'green':'red'}
 else if(av!==null&&bv===null&&b.completed_h>=24){extra='≤'+fmt(av-24,2)+'<small> h</small>';extraColor='red'}
 val('noRun',extra,extraColor);$('gain-foot').textContent='With PV '+constraintLabel(a)+' / without '+constraintLabel(b);val('pvEnergy',fmt(a.pv_wh,0)+'<small> Wh</small>','cyan');
 renderCharts();
 const fields=[['Aircraft mass',fmt(r.parameters.mass,2)+' kg',fmt(r.no_solar_mass_kg,2)+' kg'],['Mission screen',a.passed?'PASS':'FAIL',b.passed?'PASS':'FAIL'],['Time to 20% SOC',timeLabel(a),timeLabel(b)],['Time to first constraint',constraintLabel(a),constraintLabel(b)],['Cruise propulsion',fmt(a.cruise_w,2)+' W',fmt(b.cruise_w,2)+' W'],['Available PV energy',fmt(a.pv_wh,1)+' Wh',fmt(b.pv_wh,1)+' Wh'],['Curtailed PV energy',fmt(a.curtailed_wh,1)+' Wh',fmt(b.curtailed_wh,1)+' Wh'],['Demand energy',fmt(a.load_wh,1)+' Wh',fmt(b.load_wh,1)+' Wh'],['Minimum SOC',fmt(a.min_soc,2)+'%',fmt(b.min_soc,2)+'%'],['Final SOC',fmt(a.final_soc,2)+'%',fmt(b.final_soc,2)+'%'],['Unserved energy',fmt(a.unserved_wh,2)+' Wh',fmt(b.unserved_wh,2)+' Wh']];
 $('compare-rows').innerHTML=fields.map(([k,x,y])=>'<div class="resultline"><span class="name">'+k+'</span><strong>'+x+'</strong><strong>'+y+'</strong></div>').join('');
 $('mass-note').textContent=r.parameters.pv_mass===0?'Same mass: isolates electrical benefit. Set PV system mass to compare a lighter no-PV aircraft.':'Mass-adjusted: '+fmt(r.parameters.pv_mass,2)+' kg removed without PV; cruise power changes, phase powers stay fixed.';
 let gain=a.reserve_time===null&&b.reserve_time===null&&a.completed_h>=24&&b.completed_h>=24?'Both cases stay above the SOC reserve for the full 24 h. Exact endurance beyond 24 h is unknown.':'SOC-reserve crossing comparison is not flight qualification.';
 if(b.reserve_time!=null && (a.reserve_time!=null || a.completed_h>=24)){
   let at=a.reserve_time==null?24:a.reserve_time;
   gain=(a.reserve_time==null?'At least ':'')+fmt(at-b.reserve_time,2)+' h change to SOC-reserve crossing with PV (24 h horizon).';
 }
 if(a.violation_time===null&&b.violation_time!==null&&a.completed_h>=24)gain+=' First constraint delayed by at least '+fmt(24-b.violation_time,2)+' h.';
 $('gain').textContent=gain;
 renderWeather(r);
 const details=[['Cruise prop. power',fmt(a.cruise_w,2)+' W'],['Minimum voltage',fmt(a.min_voltage,2)+' V'],['Peak discharge',fmt(a.peak_current,2)+' A'],['Curtailed PV',fmt(a.curtailed_wh,2)+' Wh'],['Demand integral',fmt(a.load_wh,1)+' Wh'],['Residual',a.residual_wh.toExponential(2)+' Wh']];
 $('diagnostics').innerHTML=details.map(([k,v])=>'<div><dt>'+k+'</dt><dd>'+v+'</dd></div>').join('');
 $('validation-note').textContent=a.no_solution?'No terminal-power solution. Simulation stopped at '+fmt(a.completed_h,3)+' h; displayed energy totals are partial.':a.passed?'Pass is provisional. Hardware current limits and flight validation are not implemented.':'Provisional 24 h screen failed. First constraint violation: '+(a.violation_time==null?'not recorded':fmt(a.violation_time,2)+' h')+'. Demand after depletion is counterfactual.';
 $('download').disabled=false;
}
async function run(){
 clearTimeout(timer);let seq=++latest;if(controller)controller.abort();controller=new AbortController();
 $('download').disabled=true;$('runstatus').className='tip';$('runstatus').textContent='Calculating both cases…';$('run').disabled=true;$('results').classList.add('loading');
 try{let res=await fetch('/api/simulate',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(readInputs()),signal:controller.signal});let r=await res.json();if(seq!==latest)return;if(!res.ok)throw Error(r.error||'Error');render(r);$('runstatus').textContent='Updated · 86,400 one-second steps per complete run';}
 catch(e){if(seq===latest&&e.name!=='AbortError'){$('download').disabled=true;$('source').textContent='Last successful results shown — current inputs not evaluated';$('runstatus').textContent=e.message;$('runstatus').className='tip error'}}
 finally{if(seq===latest){$('run').disabled=false;$('results').classList.remove('loading')}}
}
function preset(initial){for(const d of defs){$(d[0]).value=d[6];$(d[0]).dispatchEvent(new Event('input'))}if(initial){$('capacity').value=400;$('area').value=.6;$('pv_eff').value=.25;$('aux').value=40;for(const k of ['capacity','area','pv_eff','aux'])$(k).dispatchEvent(new Event('input'))}schedule()}
$('baseline').textContent='400 Wh sensitivity';
$('candidate').addEventListener('click',()=>preset(false));$('baseline').addEventListener('click',()=>preset(true));$('weather').addEventListener('change',schedule);$('mode').addEventListener('change',schedule);$('run').addEventListener('click',run);$('fullpower').addEventListener('change',()=>{if(result)renderCharts()});
$('download').addEventListener('click',()=>{if(!result)return;let lines=['case,time_h,SOC_pct,voltage_V,current_A,PV_W,demand_W'];for(let k of ['solar','no_solar'])for(let r of result[k].trace)lines.push([k,r.t,r.soc,r.voltage,r.current,r.pv,r.load].join(','));let url=URL.createObjectURL(new Blob([lines.join('\n')],{type:'text/csv'}));let a=document.createElement('a');a.href=url;a.download='SCN01_GUI_trace_sampled.csv';a.click();URL.revokeObjectURL(url)});

async function post(path,body={}){
 const res=await fetch(path,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)});
 const data=await res.json();if(!res.ok)throw Error(data.error||'Request failed');return data;
}
let activePage='mission';
document.querySelectorAll('.tab').forEach(btn=>btn.addEventListener('click',()=>{
 activePage=btn.dataset.tab;document.querySelectorAll('.tab').forEach(b=>b.classList.toggle('active',b===btn));
 $('mission-layout').hidden=activePage!=='mission';$('weather-page').hidden=activePage!=='weather';$('hil-page').hidden=activePage!=='hil';
 if(activePage==='hil')pollHil();
}));
function renderWeather(r){
 const rows=r.weather_trace; if(!rows||!rows.length)return;
 $('weather-selected').textContent=r.solar.date+' · '+r.solar.source;
 const data=[...rows,{...rows.at(-1),t:24}];
 const max=(k)=>Math.max(...data.map(d=>d[k])),min=(k)=>Math.min(...data.map(d=>d[k]));
 chart('ghi-chart',[{data,key:'ghi',name:'GHI',color:'#51cdd8',fill:true}],{min:0,max:Math.max(100,Math.ceil(max('ghi')/100)*100),unit:'W/m²'});
 chart('temp-chart',[{data,key:'temp',name:'Air',color:'#f3c779'}],{min:Math.floor(min('temp')/5)*5-5,max:Math.ceil(max('temp')/5)*5+5,unit:'°C'});
 chart('wind-chart',[{data,key:'wind',name:'Wind',color:'#51cdd8'}],{min:0,max:Math.max(2,Math.ceil(max('wind')/2)*2),unit:'m/s',decimals:1});
 chart('cloud-chart',[{data,key:'cloud',name:'Cloud',color:'#b7c9ee'}],{min:0,max:100,unit:'%'});
}
async function juneStatus(){
 const r=await (await fetch('/api/weather')).json();
 const opt=$('weather').querySelector('[value=june]');opt.disabled=!r.june;opt.textContent=r.june?'June · 21 Jun 2026':'June · import first';
 $('june-status').textContent=r.june?'Available • 24 hourly archive samples. Included in repository; refresh optional.':'Not imported yet. Internet access is needed once on this computer.';
}
$('import-june').onclick=async()=>{
 $('import-june').disabled=true;$('june-status').textContent='Downloading verified archive profile…';
 try{await post('/api/import-june');await juneStatus();$('weather').value='june';await run();$('season-status').textContent='June imported. Compare all available days.'}
 catch(e){$('june-status').textContent=e.message+' — no substitute profile was generated.'}
 finally{$('import-june').disabled=false}
};
$('compare-seasons').onclick=async()=>{
 $('compare-seasons').disabled=true;$('season-status').textContent='Calculating weather cases…';
 const input=readInputs();
 try{const rows=await post('/api/scenarios',input);$('season-rows').innerHTML=rows.map(r=>{
 const a=r.solar,b=r.no_solar;return '<tr><td>'+r.weather+' · '+r.date+'</td><td>'+fmt(a.min_soc,2)+'%</td><td>'+fmt(b.min_soc,2)+'%</td><td>'+timeLabel(a)+'</td><td>'+timeLabel(b)+'</td><td>'+fmt(a.pv_wh,1)+' Wh</td><td class="'+(a.passed?'green':'red')+'">'+(a.passed?'PASS':'FAIL')+'</td></tr>'
 }).join('');$('season-status').textContent='Compared '+rows.length+' archived days · mass with/without PV: '+fmt(input.mass,2)+' / '+fmt(input.mass-input.pv_mass,2)+' kg'+(rows.some(r=>r.weather==='june')?'':' · June not imported');}
 catch(e){$('season-status').textContent=e.message;$('season-rows').innerHTML=''}finally{$('compare-seasons').disabled=false}
};
let hilState=null,hilBusy=false;
function hilConfig(){return {angle:Number($('hil-angle').value),light:Number($('hil-light').value),load:Number($('hil-load').value),rated_w:Number($('rated-w').value)}}
async function hilAction(path,body={}){
 if(hilBusy)return;hilBusy=true;$('hil-error').textContent='';
 try{renderHil(await post(path,body))}catch(e){$('hil-error').textContent=e.message}
 finally{hilBusy=false}
}
$('demo-start').onclick=()=>hilAction('/api/hil/demo',hilConfig());
$('hil-stop').onclick=()=>hilAction('/api/hil/disconnect');
$('hil-connect').onclick=async()=>{await hilAction('/api/hil/config',hilConfig());await hilAction('/api/hil/connect',{port:$('serial-port').value})};
let hTimer;
for(const [id,key,unit] of [['hil-angle','angle','°'],['hil-light','light',' W/m²'],['hil-load','load',' W']]){
 $(id).oninput=()=>{$(id+'-out').textContent=$(id).value+unit;clearTimeout(hTimer);hTimer=setTimeout(()=>hilAction('/api/hil/config',hilConfig()),170)};
}
$('rated-w').onchange=()=>hilAction('/api/hil/config',hilConfig());
function renderHil(s){
 hilState=s;const active=s.mode!=='idle'&&!s.stale, d=active?s.latest:null;
 $('hil-status').textContent=s.mode==='demo'?'DEMO · synthetic':s.mode==='serial'?(s.stale?'USB connected · waiting / stale':'USB · live telemetry'):'Disconnected';
 $('h-label').textContent=d?(s.mode==='demo'?'Simulated sensor value':'USB sensor input'):'No fresh data';
 for(const [id,k] of [['h-pv','pv_w'],['h-predict','predicted_pv_w'],['h-error','pv_error_w'],['h-batt','battery_w']])val(id,d&&d[k]!=null?fmt(d[k],2)+'<small> W</small>':'—',id==='h-pv'?'cyan':'');
 const channels=[['PV voltage','pv_voltage_v','V'],['PV current','pv_current_a','A'],['Battery voltage','battery_voltage_v','V'],['Battery current','battery_current_a','A'],['Load voltage','load_voltage_v','V'],['Load current','load_current_a','A'],['Panel temperature','panel_temp_c','°C'],['Battery temperature','battery_temp_c','°C'],['Wing tilt','tilt_deg','°'],['Irradiance (panel plane)','irradiance_w_m2','W/m²']];
 $('hil-channels').innerHTML=channels.map(([k,v,u])=>'<div><dt>'+k+'</dt><dd>'+(d&&d[v]!=null?fmt(d[v],2)+' '+u:'—')+'</dd></div>').join('');
 $('hil-quality').textContent=(s.mode==='demo'?'Synthetic data only. ':s.mode==='serial'?'Host-received serial data, not yet calibrated. ':'Disconnected. ')+(s.stale?'No fresh samples. ':'')+'Rejected packets: '+s.bad_packets+'. Bench SOC pending calibrated current, capacity and initial SOC.';
 if(s.error)$('hil-error').textContent=s.error;
 const hist=s.history;
 if(hist.length){const base=hist[0].elapsed_s,data=hist.map(v=>({...v,t:v.elapsed_s-base}));chart('hil-chart',[{data,key:'pv_w',name:'Telemetry',color:'#51cdd8'},{data,key:'predicted_pv_w',name:'Predicted',color:'#f3c779'}],{min:0,max:Math.max(5,Math.ceil(Math.max(...data.flatMap(v=>[v.pv_w||0,v.predicted_pv_w||0]))/5)*5),duration:Math.max(20,data.at(-1).t),timeUnit:'s',unit:'W'});}
 $('hil-export').disabled=!hist.length;
}
async function pollHil(){if(hilBusy)return;try{renderHil(await (await fetch('/api/hil/status')).json())}catch(e){$('hil-error').textContent=e.message}}
setInterval(()=>{if(activePage==='hil')pollHil()},1000);
$('hil-export').onclick=()=>{if(!hilState?.history.length)return;const keys=Object.keys(hilState.history[0]),rows=[keys.join(','),...hilState.history.map(x=>keys.map(k=>x[k]??'').join(','))];downloadCsv(rows,'EE1_HIL_recent_telemetry.csv')};
function downloadCsv(rows,name){let url=URL.createObjectURL(new Blob([rows.join('\n')],{type:'text/csv'}));let a=document.createElement('a');a.href=url;a.download=name;a.click();URL.revokeObjectURL(url)}
juneStatus().catch(e=>{$('june-status').textContent=e.message});
schedule();
