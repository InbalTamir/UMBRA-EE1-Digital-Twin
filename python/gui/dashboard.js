
const defs=[
["capacity","Battery energy","Wh",100,1500,1,400,0,"solar"],
["area","PV area","m²",0,1.5,.001,.65,3,"solar"],
["pv_eff","PV efficiency","%",.1,.5,.001,.35,1,"eff",100],
["mass","Aircraft mass","kg",5,12,.1,7.5,1,"air"],
["pv_mass","Mass removed in optional no-PV overlay","kg",0,3,.05,0,2,"advanced"],
["prop_eff","Propulsion efficiency","%",.4,.95,.01,.8,0,"eff",100],
["aux","Auxiliary load","W",0,60,.5,5,1,"eff"],
["speed","Cruise speed","m/s",8,25,.5,15,1,"air"],
["ld","Aircraft lift / drag ratio","ratio",8,35,.1,22,1,"advanced"],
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
const HELP={
 capacity:"Energy stored at full charge. EE-2 candidate: 333 Wh; earlier baseline: 350–450 Wh.",
 area:"Usable solar collection area, not wing planform. Zero = no PV.",
 pv_eff:"Cell-footprint equivalent conversion; EE-2 candidate ≈24.2%. Not yet measured.",
 mass:"Total aircraft mass, including payload, battery and PV.",
 pv_mass:"Optional lighter no-PV reference, not automatically the panel mass.",
 prop_eff:"Fraction of electrical propulsion power converted to useful aerodynamic power.",
 aux:"Electrical load for avionics and other non-propulsion systems.",
 speed:"Cruise airspeed; 15 m/s is the current ME-1 analysis point.",
 ld:"Whole-aircraft aerodynamic efficiency. 22 is provisional, not the wing-only 31.021.",
 mppt:"Fraction of panel power delivered after conversion. 85% in new PDR cases is an effective conversion proxy, not measured MPPT efficiency.",
 initial:"Battery charge at the start of the mission.",
 irradiance:"Scale sunlight for sensitivity tests. 1 = archived weather.",
 tilt:"Fixed south-facing panel tilt approximation, not maneuver telemetry.",
 takeoff_s:"Time in the takeoff phase.",takeoff_w:"Electrical propulsion input during takeoff (assumed).",
 climb_s:"Time in the climb phase.",climb_w:"Electrical propulsion input during climb (assumed).",
 glide_s:"Time in the glide phase.",glide_w:"Electrical propulsion input during glide (assumed).",
 landing_s:"Time in the landing phase.",landing_w:"Electrical propulsion input during landing (assumed)."
};
let design=null,applyingPreset=false,ready=false;

for(const [k,label,unit,min,max,step,value,decimals,group,scale=1] of defs){
 const el=document.createElement('div');el.className='field';
 el.innerHTML='<div class="field-row"><label for="'+k+'">'+label+' ('+unit+')</label><input class="number" type="number" aria-label="'+label+' precise value" id="'+k+'-num" min="'+min*scale+'" max="'+max*scale+'" step="'+step*scale+'"></div><input type="range" id="'+k+'" min="'+min+'" max="'+max+'" step="'+step+'" value="'+value+'"><p class="field-help">'+HELP[k]+'</p>';
 $(group+'-controls').append(el);
 const update=()=>{$(k+'-num').value=(Number($(k).value)*scale).toFixed(decimals)};
 $(k).addEventListener('input',()=>{update();markCustom();schedule()});
 $(k+'-num').addEventListener('change',()=>{const n=Number($(k+'-num').value)/scale;if(Number.isFinite(n))$(k).value=Math.min(max,Math.max(min,n));update();markCustom();schedule()});
 update();
}
let result=null, timer, latest=0, controller;
function readInputs(){return Object.fromEntries([['weather',$('weather').value],['mode',$('mode').value],...defs.map(d=>[d[0],Number($(d[0]).value)])])}
function schedule(){if(!ready)return;clearTimeout(timer);++latest;if(controller)controller.abort();$('runstatus').textContent='Inputs changed · calculating soon…';$('season-status').textContent='Inputs changed — rerun seasonal comparison.';$('season-rows').innerHTML='';$('cruise-duration').textContent='Cruise duration: '+fmt((86400-['takeoff_s','climb_s','glide_s','landing_s'].reduce((a,k)=>a+Number($(k).value),0))/3600,3)+' h';$('download').disabled=true;timer=setTimeout(run,350)}
function markCustom(){if(!applyingPreset&&ready){$('preset').value='custom';$('preset-note').textContent='Custom values. Received data and unvalidated assumptions are listed under Aircraft data.'}}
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
 for(const v of cfg.refs||[]){const yy=y(v);add('line',{x1:m.l,x2:width-m.r,y1:yy,y2:yy,stroke:'#ff9295','stroke-width':1.5,'stroke-dasharray':'5 4'},g)}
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
 const reference=$('show-reference').checked; $('ref-legend').hidden=!reference;$('gain').hidden=!reference;
 const soc=[{data:s,key:'soc',name:'Current',color:'#60d4e1',fill:true}];
 if(reference)soc.push({data:n,key:'soc',name:'No PV',color:'#f3ca82'});
 chart('soc-chart',soc,{min:0,max:100,refs:[20],unit:'%'});
 const full=$('fullpower').checked,pvMax=Math.max(...s.map(x=>x.pv)),loadMax=Math.max(...s.map(x=>x.load)),cruise=m.cruise_w*(result.parameters.mode==='stress'?1.05:1)+result.parameters.aux;
 const ymax=Math.max(20,Math.ceil(Math.max(pvMax,full?loadMax:cruise)/20)*20);
 chart('power-chart',[{data:s,key:'pv',name:'Solar',color:'#60d4e1',fill:true},{data:s,key:'load',name:'Demand',color:'#f3ca82'}],{min:0,max:ymax,unit:'W'});
 $('power-note').textContent=full?'Full scale including takeoff and landing.':'Cruise scale; turn on Show peak loads for short high-power phases.';
 chart('voltage-chart',[{data:s,key:'voltage',name:'Terminal',color:'#60d4e1'}],{min:Math.min(16,Math.floor(m.min_voltage||18)),max:26,refs:[18,25.2],unit:'V',decimals:1});
 let low=Math.min(0,...s.map(x=>x.current)), high=Math.max(0,...s.map(x=>x.current));
 chart('current-chart',[{data:s,key:'current',name:'Battery',color:'#60d4e1'}],{min:Math.min(-5,Math.floor(low/5)*5),max:Math.max(5,Math.ceil(high/5)*5),refs:[0],unit:'A'});
}
function render(r){
 result=r;const a=r.solar.metrics,b=r.no_solar.metrics;
 const w=$('weather').querySelector('[value='+r.parameters.weather+']').textContent;
 $('source').textContent=w+' · '+r.parameters.mode+' · '+fmt(r.parameters.capacity,0)+' Wh · PV '+fmt(r.parameters.area,3)+' m² · '+fmt(r.parameters.mass,1)+' kg';
 $('engineering-selected').textContent=$('source').textContent;
 $('mission-limit-note').textContent=a.passed?'All modeled constraints held for 24 h. This is not flight validation.':'The trace after the first limit is a what-if energy calculation, not evidence that the aircraft can keep flying.';
 const warnings=[];if(r.parameters.capacity<350||r.parameters.capacity>450)warnings.push('Battery energy outside shared 350–450 Wh range.');if(r.parameters.area>0.9)warnings.push('PV area exceeds the reported 0.90 m² wing planform.');else if(r.parameters.area>=0.85)warnings.push('Near-full wing coverage is not yet demonstrated.');if(r.parameters.area>0)warnings.push('Installed active PV area and conversion are not verified.');if(r.parameters.ld!==22)warnings.push('Wing-only L/D proxy is not whole-aircraft performance.');else warnings.push('Whole-aircraft L/D=22 is assumed.');$('design-warning').textContent=warnings.join(' ');
 const pass=$('pass');pass.className='pill '+(a.passed?'green':'red');pass.textContent=a.passed?'24 h screen: PASS':'24 h screen: FAIL';
 val('mission-time',constraintLabel(a),a.passed?'green':'red');val('minSOC',fmt(a.min_soc,1)+'<small> %</small>',a.min_soc>=20?'green':'red');
 val('finalSOC',fmt(a.final_soc,1)+'<small> %</small>');
 $('final-foot').textContent=a.completed_h>=24?'24-hour endpoint':'Simulation ended after '+fmt(a.completed_h,2)+' h';
 $('pvEnergy').textContent=fmt(a.pv_wh,0)+' Wh';$('loadEnergy').textContent=fmt(a.load_wh,0)+' Wh';
 let gain='No-PV reference: '+constraintLabel(b)+' within limits.';
 if(a.violation_time===null&&b.violation_time===null&&a.completed_h>=24&&b.completed_h>=24)gain+=' Both cases hold for the 24 h horizon.';
 else if(a.violation_time===null&&b.violation_time!==null&&a.completed_h>=24)gain+=' PV gain: at least '+fmt(24-b.violation_time,2)+' h.';
 else if(a.violation_time!==null&&b.violation_time!==null)gain+=' Change with PV: '+fmt(a.violation_time-b.violation_time,2)+' h.';
 gain+=' (Reference mass '+fmt(r.no_solar_mass_kg,2)+' kg.)';$('gain').textContent=gain;
 renderCharts();renderWeather(r);
 const details=[['Cruise propulsion',fmt(a.cruise_w,2)+' W'],['Minimum voltage',fmt(a.min_voltage,2)+' V'],['Maximum voltage',fmt(a.max_voltage,2)+' V'],['Peak discharge',fmt(a.peak_current,2)+' A'],['Peak discharge rate',fmt(a.peak_c,2)+' C'],['Curtailed solar energy',fmt(a.curtailed_wh,2)+' Wh'],['Unserved energy',fmt(a.unserved_wh,2)+' Wh'],['Energy balance residual',a.residual_wh.toExponential(2)+' Wh'],['Time to SOC reserve',timeLabel(a)]];
 $('diagnostics').innerHTML=details.map(([k,v])=>'<div><dt>'+k+'</dt><dd>'+v+'</dd></div>').join('');
 $('validation-note').textContent=a.no_solution?'No terminal-power solution. Energy totals are partial.':a.passed?'Pass is provisional. Hardware current limits and flight validation are not implemented.':'Provisional 24 h screen failed. Demand after depletion is counterfactual.';
 $('download').disabled=false;
}
async function run(){
 clearTimeout(timer);let seq=++latest;if(controller)controller.abort();controller=new AbortController();
 $('download').disabled=true;$('runstatus').className='tip';$('runstatus').textContent='Calculating the mission…';$('run').disabled=true;$('results').classList.add('loading');
 try{let res=await fetch('/api/simulate',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(readInputs()),signal:controller.signal});let r=await res.json();if(seq!==latest)return;if(!res.ok)throw Error(r.error||'Error');render(r);$('runstatus').textContent='Updated · 1 Hz simulation';}
 catch(e){if(seq===latest&&e.name!=='AbortError'){$('download').disabled=true;$('source').textContent='Last successful results shown — current inputs not evaluated';$('runstatus').textContent=e.message;$('runstatus').className='tip error'}}
 finally{if(seq===latest){$('run').disabled=false;$('results').classList.remove('loading')}}
}
function preset(key){
 if(!design||!design.presets[key]||key==='custom')return;
 applyingPreset=true;
 const values=design.presets[key];
 for(const d of defs){$(d[0]).value=values[d[0]];$(d[0]).dispatchEvent(new Event('input'))}
 $('mode').value=values.mode;
 const selectedWeather=$('weather').querySelector('[value='+values.weather+']');
 if(!selectedWeather||selectedWeather.disabled){$('weather').value='spring';$('preset').value='custom';$('preset-note').textContent='June archive unavailable; spring substituted as custom input. Import June to run the selected case.';}else{$('weather').value=values.weather;$('preset').value=key;$('preset-note').textContent=design.inputs.presets[key].description;}
 applyingPreset=false;schedule();
}
$('preset').onchange=()=>preset($('preset').value);
$('zero-pv').onclick=()=>{$('area').value=0;$('area').dispatchEvent(new Event('input'))};
$('show-reference').onchange=()=>{if(result)renderCharts()};
$('weather').addEventListener('change',()=>{markCustom();schedule()});$('mode').addEventListener('change',()=>{markCustom();schedule()});$('run').addEventListener('click',run);$('fullpower').addEventListener('change',()=>{if(result)renderCharts()});
$('download').addEventListener('click',()=>{if(!result)return;let lines=['case,time_h,SOC_pct,voltage_V,current_A,PV_W,demand_W'];for(let k of ($('show-reference').checked?['solar','no_solar']:['solar']))for(let r of result[k].trace)lines.push([k,r.t,r.soc,r.voltage,r.current,r.pv,r.load].join(','));let url=URL.createObjectURL(new Blob([lines.join('\n')],{type:'text/csv'}));let a=document.createElement('a');a.href=url;a.download='SCN01_GUI_trace_sampled.csv';a.click();URL.revokeObjectURL(url)});

async function post(path,body={}){
 const res=await fetch(path,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)});
 const data=await res.json();if(!res.ok)throw Error(data.error||'Request failed');return data;
}
let activePage='mission';
document.querySelectorAll('.tab').forEach(btn=>btn.addEventListener('click',()=>{
 activePage=btn.dataset.tab;document.querySelectorAll('.tab').forEach(b=>b.classList.toggle('active',b===btn));
 $('mission-layout').hidden=activePage!=='mission';$('weather-page').hidden=activePage!=='weather';$('engineering-page').hidden=activePage!=='engineering';$('hil-page').hidden=activePage!=='hil';$('aircraft-page').hidden=activePage!=='aircraft';
 if(activePage==='hil')pollHil();
}));
function renderWeather(r){
 const rows=r.weather_trace; if(!rows||!rows.length)return;
 $('weather-selected').textContent=r.solar.date+' · '+r.solar.source;
 const data=[...rows,{...rows.at(-1),t:24}];
 const max=(k)=>Math.max(...data.map(d=>d[k])),min=(k)=>Math.min(...data.map(d=>d[k]));
 chart('ghi-chart',[{data,key:'ghi',name:'GHI',color:'#60d4e1',fill:true}],{min:0,max:Math.max(100,Math.ceil(max('ghi')/100)*100),unit:'W/m²'});
 chart('temp-chart',[{data,key:'temp',name:'Air',color:'#f3ca82'},{data,key:'cell_temp',name:'Panel (model)',color:'#60d4e1'}],{min:Math.floor(Math.min(min('temp'),min('cell_temp'))/5)*5-5,max:Math.ceil(Math.max(max('temp'),max('cell_temp'))/5)*5+5,unit:'°C'});
 chart('direction-chart',[{data,key:'wind_dir',name:'Direction',color:'#60d4e1'}],{min:0,max:360,unit:'°'});
 chart('poa-chart',[{data,key:'poa',name:'Plane irradiance',color:'#60d4e1',fill:true}],{min:0,max:Math.max(100,Math.ceil(max('poa')/100)*100),unit:'W/m²'});
 chart('wind-chart',[{data,key:'wind',name:'Wind',color:'#60d4e1'}],{min:0,max:Math.max(2,Math.ceil(max('wind')/2)*2),unit:'m/s',decimals:1});
 chart('cloud-chart',[{data,key:'cloud',name:'Cloud',color:'#9ba9f2'}],{min:0,max:100,unit:'%'});
}
async function juneStatus(){
 const r=await (await fetch('/api/weather')).json();
 const opt=$('weather').querySelector('[value=june]');opt.disabled=!r.june;opt.textContent=r.june?'June · 21 Jun 2026':'June · import first';
 $('june-status').textContent=r.june?'Available • 24 hourly archive samples. Included in repository; refresh optional.':'Not imported yet. Internet access is needed once on this computer.';
}
$('import-june').onclick=async()=>{
 $('import-june').disabled=true;$('june-status').textContent='Downloading verified archive profile…';
 try{await post('/api/import-june');await juneStatus();$('weather').value='june';markCustom();await run();$('season-status').textContent='June imported. Compare all available days.'}
 catch(e){$('june-status').textContent=e.message+' — no substitute profile was generated.'}
 finally{$('import-june').disabled=false}
};
$('compare-seasons').onclick=async()=>{
 $('compare-seasons').disabled=true;$('season-status').textContent='Calculating weather cases…';
 const input=readInputs();
 try{const rows=await post('/api/scenarios',input);$('season-rows').innerHTML=rows.map(r=>{
 const a=r.solar;return '<tr><td>'+r.date+'</td><td>'+fmt(a.min_soc,2)+'%</td><td>'+constraintLabel(a)+'</td><td>'+fmt(a.pv_wh,1)+' Wh</td><td class="'+(a.passed?'green':'red')+'">'+(a.passed?'PASS':'FAIL')+'</td></tr>'
 }).join('');$('season-status').textContent='Compared '+rows.length+' archived days · PV area '+fmt(input.area,2)+' m² · aircraft '+fmt(input.mass,2)+' kg'+(rows.some(r=>r.weather==='june')?'':' · June not imported');}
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
 $('h-load').textContent=d&&d.load_w!=null?fmt(d.load_w,2)+' W':'—';
 $('h-relerror').textContent=d&&d.pv_error_w!=null&&d.predicted_pv_w>0.1?fmt(100*Math.abs(d.pv_error_w)/d.predicted_pv_w,1)+'%':'—';
 $('h-time').textContent=d&&d.timestamp?new Date(d.timestamp).toLocaleTimeString():'—';
 const channels=[['PV voltage','pv_voltage_v','V'],['PV current','pv_current_a','A'],['Battery voltage','battery_voltage_v','V'],['Battery current','battery_current_a','A'],['Load voltage','load_voltage_v','V'],['Load current','load_current_a','A'],['Panel temperature','panel_temp_c','°C'],['Battery temperature','battery_temp_c','°C'],['Wing tilt','tilt_deg','°'],['Irradiance (panel plane)','irradiance_w_m2','W/m²']];
 $('hil-channels').innerHTML=channels.map(([k,v,u])=>'<div><dt>'+k+'</dt><dd>'+(d&&d[v]!=null?fmt(d[v],2)+' '+u:'—')+'</dd></div>').join('');
 $('hil-quality').textContent=(s.mode==='demo'?'Synthetic data only. ':s.mode==='serial'?'Host-received serial data, not yet calibrated. ':'Disconnected. ')+(s.stale?'No fresh samples. ':'')+'Rejected packets: '+s.bad_packets+'. Bench SOC pending calibrated current, capacity and initial SOC.';
 if(s.error)$('hil-error').textContent=s.error;
 const hist=s.history;
 if(hist.length){const base=hist[0].elapsed_s,data=hist.map(v=>({...v,t:v.elapsed_s-base}));chart('hil-chart',[{data,key:'pv_w',name:'Telemetry',color:'#60d4e1'},{data,key:'predicted_pv_w',name:'Predicted',color:'#f3ca82'}],{min:0,max:Math.max(5,Math.ceil(Math.max(...data.flatMap(v=>[v.pv_w||0,v.predicted_pv_w||0]))/5)*5),duration:Math.max(20,data.at(-1).t),timeUnit:'s',unit:'W'});}
 $('hil-export').disabled=!hist.length;
}
async function pollHil(){if(hilBusy)return;try{renderHil(await (await fetch('/api/hil/status')).json())}catch(e){$('hil-error').textContent=e.message}}
setInterval(()=>{if(activePage==='hil')pollHil()},1000);
$('hil-export').onclick=()=>{if(!hilState?.history.length)return;const keys=Object.keys(hilState.history[0]),rows=[keys.join(','),...hilState.history.map(x=>keys.map(k=>x[k]??'').join(','))];downloadCsv(rows,'EE1_HIL_recent_telemetry.csv')};
function downloadCsv(rows,name){let url=URL.createObjectURL(new Blob([rows.join('\n')],{type:'text/csv'}));let a=document.createElement('a');a.href=url;a.download=name;a.click();URL.revokeObjectURL(url)}
function showAircraft(d){
 const {battery:b,wing:w,propulsion:m,panel:p,pdr_update:u}=d.inputs;
 const card=(title,rows,note)=>'<div class="panel"><h2>'+title+'</h2><dl>'+rows.map(([k,v])=>'<div><dt>'+k+'</dt><dd>'+v+'</dd></div>').join('')+'</dl><p class="tip">'+note+'</p></div>';
 $('aircraft-facts').innerHTML=
  card('EE-2 · preferred candidate (29 Dec)', [['Battery',u.capacity_wh+' Wh / 6S'],['Pack mass',u.pack_mass_g+' g'],['Storage and BMS',u.storage_bms_g+' g'],['Solar array',u.pv_cells+' cells / '+u.stc_w+' Wp'],['Nominal cell footprint',u.nominal_footprint_m2+' m²'],['MPP',u.mpp_v+' V / '+u.mpp_a+' A'],['ESC candidate limits',u.esc_w+' W / '+u.esc_a+' A']], 'BOM proposal, not validated battery or installed PV. Airborne MPPT remains open. The 25 V MPP is close to 25.2 V pack maximum; qualify charging.')+
  card('ME-2 · aircraft integration constraints', [['Target / ceiling',u.mass_target_kg+' / '+u.mass_ceiling_kg+' kg'],['PV target / wing planform',u.me2_pv_target_m2+' / '+u.wing_planform_m2+' m²'],['Storage mass allocation',u.storage_allocation_g+' g'],['PV mass allocation',u.pv_allocation_g+' g'],['EE-2 solar group mass',u.solar_mppt_accounted_g.toFixed(0)+' g'],['EE-2 accounted airborne mass',u.electrical_accounted_g.toFixed(0)+' g'],['Missing mass lines',u.missing_airborne_mass_lines]], 'Different BOM scopes: reconcile overlaps and missing items before adding masses. '+u.wing_geometry_note)+
  card('Battery and electrical bus', [['Bus topology',b.series_cells+'S'],['Energy range',b.energy_wh.join('–')+' Wh'],['Nominal voltage',b.nominal_bus_v.join('–')+' V'],['Operating voltage',b.operating_bus_v.join('–')+' V'],['Pack options',b.candidate_cell_counts.join(' / ')+' cells'],['PDR working case','400 Wh'],['Demo sensitivity','450 Wh']], 'The 400 Wh preset is the midpoint of the received range, not a measured pack. Original Candidate A (700 Wh) is retained as a sensitivity only.')+
  card('ME-1 · wing geometry', [['Airfoil',w.airfoil],['Span',w.span_m+' m'],['Wing area',w.area_m2.toFixed(2)+' m²'],['Root / mid / tip chord',[w.root_chord_mm,w.mid_chord_mm,w.tip_chord_mm].join(' / ')+' mm'],['Outer dihedral',w.outer_dihedral_deg+'°'],['Tip twist',w.tip_twist_deg+'°'],['Relative thickness',w.relative_thickness_pct+'%'],['Planform',w.planform]], 'Total wing planform is not the usable PV collection area. ME-2 target ≈0.60 m²; actual installed layout pending.')+
  card('ME-1 · wing-only analysis', [['Analysis mass',w.analysis_mass_kg+' kg'],['Selected study speed',w.analysis_speed_m_s+' m/s'],['Wing L/D',w.wing_only_ld.toFixed(3)],['Wing drag',w.wing_only_drag_n+' N'],['Wing aerodynamic power',w.wing_only_aero_w+' W'],['Angle of attack',w.angle_of_attack_deg+'°'],['Tested speeds',w.studied_speeds_m_s.join(' / ')+' m/s'],['Max bending moment',w.max_bending_moment_nm+' N·m']], 'The study excludes fuselage, tail and trim drag. We use the mass and speed as a preliminary case; whole-aircraft L/D remains 22 (assumed).')+
  card('ME-3 · propulsion candidates', [['Motor family',m.motor_family],['Approx. motor mass',m.approx_motor_mass_kg+' kg'],['Proposed ESC continuous',m.esc_proposed_continuous_a+' A'],['Proposed ESC peak',m.esc_proposed_peak_a+' A'],['Propeller example',m.propeller_example],['Reported static thrust',m.reported_static_thrust_kgf.join('–')+' kgf']], 'Component candidates, not confirmed selections. Static thrust does not establish cruise electrical power. Propulsion efficiency and phase powers remain provisional.')+
  card('PV · received panel nameplate', [['Model',p.model],['Rated power',p.rated_w+' W ±'+p.rated_tolerance_pct+'%'],['Vmp / Imp',p.vmp_v.toFixed(2)+' V / '+p.imp_a+' A'],['Voc / Isc',p.voc_v+' V / '+p.isc_a+' A'],['Dimensions',p.length_mm+' × '+p.width_mm+' mm'],['Net mass',p.mass_kg.toFixed(2)+' kg'],['Gross area',p.gross_area_m2.toFixed(4)+' m²'],['Gross STC efficiency',p.gross_stc_eff_pct.toFixed(1)+'%']], 'Rating is at 1000 W/m² and 25°C, AM1.5. Nameplate efficiency is based on the gross panel area, not bare cells. The aircraft simulation does not assume this panel is installed.')+
  card('PV integration · open decision', [['Module width',p.width_mm+' mm'],['Max wing chord',w.root_chord_mm+' mm'],['Panel MPP voltage',p.vmp_v+' V'],['6S full voltage',b.operating_bus_v[1]+' V']], 'The 540 mm module exceeds even the wing root chord in the intended spanwise layout. Panel MPP voltage is below the full bus voltage. Confirm bench-only use, cell specifications, permitted bending and compatible lab-approved charge conversion before committing to a design.');
}
function showCatalog(d){
 const selector=$('preset');selector.replaceChildren();
 const groups=new Map();
 for(const [key,info] of Object.entries(d.inputs.presets)){
  const category=info.category||'Other';
  if(!groups.has(category)){const g=document.createElement('optgroup');g.label=category;groups.set(category,g);selector.append(g)}
  const opt=document.createElement('option');opt.value=key;opt.textContent=info.label;groups.get(category).append(opt);
 }
 const custom=document.createElement('option');custom.value='custom';custom.textContent='Custom inputs';selector.append(custom);
 const tbody=$('pdr-scenario-rows');tbody.replaceChildren();
 for(const [key,info] of Object.entries(d.inputs.presets)){
  if(!info.reference_run)continue;
  const r=info.reference_run,p=d.presets[key],tr=document.createElement('tr');
  for(const text of [info.label,fmt(p.capacity,0)+' Wh / '+fmt(p.area,3)+' m²',fmt(r.min_soc,1)+'% / '+(r.passed?'PASS':'FAIL'),r.violation_time==null?'≥24 h':fmt(r.violation_time,2)+' h']){
   const td=document.createElement('td');td.textContent=text;tr.append(td)
  }
  const td=document.createElement('td'),b=document.createElement('button');b.textContent='Load';b.onclick=()=>{document.querySelector('[data-tab="mission"]').click();preset(key)};td.append(b);tr.append(td);tbody.append(tr)
 }
}
async function start(){
 try{const res=await fetch('/api/design');if(!res.ok)throw Error('Aircraft input configuration unavailable');design=await res.json();showAircraft(design);showCatalog(design);await juneStatus();ready=true;preset('ee2_preferred')}
 catch(e){$('runstatus').textContent=e.message;$('preset-note').textContent='Configuration unavailable; check terminal.';$('run').disabled=true}
}
start();
