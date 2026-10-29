/// The /admin page. Plain HTML + a little script; no external files or libraries.
/// All server data is written with textContent, never innerHTML.
export const ADMIN_PAGE = `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>PaidCheck licenses</title>
<style>
  body{font:15px/1.4 system-ui,sans-serif;margin:0;padding:20px;background:#f6f5f2;color:#161616}
  h1{font-size:20px;margin:0 0 16px}
  form{display:flex;gap:8px;margin-bottom:16px;flex-wrap:wrap}
  input{padding:9px 10px;border:1px solid #bbb;border-radius:8px;font:inherit;min-width:220px}
  button{padding:9px 14px;border:0;border-radius:8px;background:#161616;color:#fff;font:inherit;cursor:pointer}
  button.quiet{background:#e4e1da;color:#161616;padding:6px 10px}
  #fresh{display:none;padding:12px;margin-bottom:16px;border-radius:8px;background:#fff6d6;border:1px solid #d9b94a}
  #fresh code{font-size:20px;font-weight:700;letter-spacing:1px}
  table{width:100%;border-collapse:collapse;background:#fff;border-radius:8px;overflow:hidden}
  th,td{text-align:left;padding:9px 10px;border-bottom:1px solid #eee;vertical-align:top;font-size:14px}
  th{background:#eceae4;font-weight:600}
  .s-revoked{color:#b3261e;font-weight:600}.s-in-use{color:#1f7a3d;font-weight:600}.s-unused{color:#666}
  .wrap{overflow-x:auto}.mono{font-family:ui-monospace,monospace;font-size:12px}
</style></head><body>
<h1>PaidCheck licenses</h1>
<form id="make"><input id="label" placeholder="Who is it for? (e.g. Ahmed, Gulberg shop)" maxlength="60"><button>Create key</button></form>
<div id="fresh">New key (shown once, copy it now): <code id="newkey"></code></div>
<div class="wrap"><table><thead><tr><th>Label</th><th>Key ID</th><th>Status</th><th>Install</th><th>Created</th><th>Last seen</th><th></th></tr></thead><tbody id="rows"></tbody></table></div>
<h1 style="margin-top:28px">Free checks <span id="freeTotal" style="font-weight:400;font-size:14px"></span></h1>
<div class="wrap"><table><thead><tr><th>Week starting (Mon, PKT)</th><th>Phone</th><th>Used</th><th>Last install</th><th>Last used</th></tr></thead><tbody id="free"></tbody></table></div>
<script>
const H={'x-admin':'1','content-type':'application/json'};
const when=t=>t?new Date(t).toLocaleString():'-';
async function call(path,body){const r=await fetch(path,{method:'POST',headers:H,body:JSON.stringify(body||{})});return r.json();}
function cell(tr,text,cls){const td=document.createElement('td');td.textContent=text;if(cls)td.className=cls;tr.appendChild(td);return td;}
function act(td,label,path,confirmText){const b=document.createElement('button');b.className='quiet';b.textContent=label;
  b.onclick=async()=>{if(confirm(confirmText)){await call(path);load();}};td.appendChild(b);td.appendChild(document.createTextNode(' '));}
async function load(){
  const rows=await (await fetch('/admin/api/keys')).json();
  const body=document.getElementById('rows');body.replaceChildren();
  for(const k of rows){const tr=document.createElement('tr');
    cell(tr,k.label||'(no label)');cell(tr,k.id.slice(0,10),'mono');
    cell(tr,k.status,'s-'+k.status.replace(' ','-'));
    cell(tr,k.install?k.install.slice(0,12)+'...':'-','mono');
    cell(tr,when(k.createdAt));cell(tr,when(k.lastSeen));
    const a=document.createElement('td');
    if(!k.revoked){act(a,'Revoke','/admin/api/keys/'+k.id+'/revoke','Revoke this key? Pro turns off on that phone within a day.');}
    if(k.install&&!k.revoked){act(a,'Unbind','/admin/api/keys/'+k.id+'/unbind','Unbind? The key can then be used on a different phone.');}
    tr.appendChild(a);body.appendChild(tr);}
}
async function loadFree(){
  const d=await (await fetch('/admin/api/free')).json();
  const body=document.getElementById('free');body.replaceChildren();
  const now=d.rows.filter(r=>r.week===d.currentWeek);
  document.getElementById('freeTotal').textContent='this week: '+now.length+' phone(s), '+now.reduce((s,r)=>s+r.used,0)+' checks';
  for(const r of d.rows){const tr=document.createElement('tr');
    cell(tr,new Date(r.week).toLocaleDateString()+(r.week===d.currentWeek?' (this week)':''));
    cell(tr,r.device.slice(0,10),'mono');
    cell(tr,r.used+' / '+d.max,r.used>=d.max?'s-revoked':'');
    cell(tr,r.lastInstall.slice(0,12)+'...','mono');cell(tr,when(r.lastAt));body.appendChild(tr);}
}
document.getElementById('make').onsubmit=async e=>{e.preventDefault();
  const r=await call('/admin/api/keys',{label:document.getElementById('label').value});
  if(r.key){document.getElementById('newkey').textContent=r.key;document.getElementById('fresh').style.display='block';document.getElementById('label').value='';}
  load();};
load();loadFree();
</script></body></html>`;
