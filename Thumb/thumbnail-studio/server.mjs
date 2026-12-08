import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import {fileURLToPath} from 'node:url';
const ROOT=path.dirname(fileURLToPath(import.meta.url));
const DATA=process.env.THUMBNAIL_DATA_DIR||path.join(ROOT,'data');
const REFS=process.env.THUMBNAIL_REFERENCE_DIR||'C:/Roblox/References';
const PORT=Number(process.env.PORT||4317);
for(const dir of [DATA,path.join(DATA,'images'),path.join(ROOT,'exports')])fs.mkdirSync(dir,{recursive:true});
const db=path.join(DATA,'project.json');
if(!fs.existsSync(db))fs.copyFileSync(path.join(ROOT,'seed.json'),db);
const DEFAULT_PROJECT='melt-ice-for-pets';
const projectsDir=path.join(DATA,'projects');fs.mkdirSync(projectsDir,{recursive:true});
function projectFile(id){if(id===DEFAULT_PROJECT)return db;if(!/^[a-f0-9-]{36}$/.test(id))throw Error('Unknown project');const file=path.join(projectsDir,id+'.json');if(!fs.existsSync(file))throw Error('Unknown project');return file;}
const read=(id=DEFAULT_PROJECT)=>JSON.parse(fs.readFileSync(projectFile(id),'utf8'));
function save(s,id=DEFAULT_PROJECT){const file=projectFile(id);s.updatedAt=new Date().toISOString();fs.writeFileSync(file+'.tmp',JSON.stringify(s,null,2));fs.renameSync(file+'.tmp',file);}
function projectList(){return [{id:DEFAULT_PROJECT,name:read().project.name},...fs.readdirSync(projectsDir).filter(n=>/^[a-f0-9-]{36}\.json$/.test(n)).map(n=>({id:n.slice(0,-5),name:read(n.slice(0,-5)).project.name}))];}
const extOK=/\.(png|jpe?g|webp)$/i;
function references(){try{return fs.readdirSync(REFS,{withFileTypes:true}).filter(f=>f.isFile()&&extOK.test(f.name)).map(f=>({id:crypto.createHash('sha256').update(f.name).digest('hex').slice(0,16),name:f.name}));}catch{return [];}}
const mime={'.html':'text/html; charset=utf-8','.js':'text/javascript; charset=utf-8','.css':'text/css; charset=utf-8','.png':'image/png','.jpg':'image/jpeg','.jpeg':'image/jpeg','.webp':'image/webp','.json':'application/json'};
function file(res,p){if(!fs.existsSync(p)){res.writeHead(404);return res.end('Not found');}res.writeHead(200,{'Content-Type':mime[path.extname(p)]||'application/octet-stream'});fs.createReadStream(p).pipe(res);}
function json(res,data,status=200){res.writeHead(status,{'Content-Type':'application/json'});res.end(JSON.stringify(data));}
async function body(req){let chunks=[],size=0;for await(const c of req){size+=c.length;if(size>30*1024*1024)throw Error('File too large (maximum 20 MB image).');chunks.push(c);}return JSON.parse(Buffer.concat(chunks).toString());}
const statuses=['pending','approved','rejected','revise'];
export const server=http.createServer(async(req,res)=>{
 res.setHeader('X-Content-Type-Options','nosniff');res.setHeader('Cache-Control','no-store');
 if(!['127.0.0.1:'+PORT,'localhost:'+PORT].includes(req.headers.host))return json(res,{error:'Invalid host'},403);
 if(req.method!=='GET'&&req.headers.origin&&!['http://127.0.0.1:'+PORT,'http://localhost:'+PORT].includes(req.headers.origin))return json(res,{error:'Invalid origin'},403);
 try{const u=new URL(req.url,'http://localhost');const p=u.pathname;const projectId=u.searchParams.get('projectId')||DEFAULT_PROJECT;
 const readProject=()=>read(projectId),saveProject=s=>save(s,projectId);
 if(req.method==='GET'&&p==='/api/projects')return json(res,{projects:projectList()});
 if(req.method==='POST'&&p==='/api/projects'){
 const b=await body(req),name=String(b.name||'').trim().slice(0,200);if(!name)throw Error('Enter a project name');
 const id=crypto.randomUUID(),s={project:{name,description:'',direction:'Use shared face and Bacon proportion references. Preserve actual pet models and black/white animal outlines.',target:25},research:{date:'',findings:[],limitation:'Game research and Studio captures have not been collected yet.',competitorSummary:''},competitors:[],concepts:[],referenceNotes:{},images:[],updatedAt:new Date().toISOString()};
 fs.writeFileSync(path.join(projectsDir,id+'.json'),JSON.stringify(s,null,2),{flag:'wx'});return json(res,{id,name},201);}
 if(req.method==='GET'&&p==='/api/state')return json(res,{...readProject(),projectId,projects:projectList(),references:references(),referenceFolder:REFS,referenceAvailable:fs.existsSync(REFS)});
 if(req.method==='GET'&&p==='/api/health')return json(res,{app:'thumbnail-studio',ok:true});
 if(req.method==='GET'&&p.startsWith('/reference/')){const r=references().find(r=>r.id===p.split('/')[2]);return r?file(res,path.join(REFS,r.name)):json(res,{error:'Not found'},404);}
 if(req.method==='GET'&&p.startsWith('/image/')){const a=readProject().images.find(a=>a.id===p.split('/')[2]);return a?file(res,path.join(DATA,'images',path.basename(a.file))):json(res,{error:'Not found'},404);}
 if(req.method==='GET'&&p==='/api/brief'){
 const s=readProject();res.setHeader('Content-Disposition','attachment; filename="generation-brief.json"');return json(res,{project:s.project,concepts:s.concepts.filter(c=>c.status==='approved'),referenceNotes:s.referenceNotes,images:s.images,workflow:'Generate only approved concepts using the built-in image generator in chat. First round: 10 individually generated images. Read revisions and preserve version lineage. Import each output through /api/import. Target 25 user-approved final images.'});}
 if(req.method==='POST'&&p==='/api/review'){
 const b=await body(req),s=readProject();if(!['concepts','images'].includes(b.collection))throw Error('Invalid collection');const item=s[b.collection].find(x=>x.id===b.id);if(!item)throw Error('Item not found');
 if(b.status!==undefined){if(!statuses.includes(b.status))throw Error('Invalid status');item.status=b.status;}
 if(b.feedback!==undefined)item.feedback=String(b.feedback).slice(0,10000);
 item.history??=[];item.history.push({at:new Date().toISOString(),status:item.status,feedback:item.feedback||''});saveProject(s);return json(res,{ok:true});}
 if(req.method==='POST'&&p==='/api/concepts'){
 const b=await body(req),s=readProject();if(!Array.isArray(b.concepts)||!b.concepts.length)throw Error('Provide concepts');
 const seen=new Set(s.concepts.map(c=>c.id));const additions=b.concepts.map(c=>{if(!/^[a-zA-Z0-9_-]{1,80}$/.test(c.id||'')||seen.has(c.id))throw Error('Concept ID must be unique');seen.add(c.id);const item={id:c.id,status:'pending',feedback:'',history:[]};for(const key of ['title','hook','scene','composition','why','needs'])item[key]=String(c[key]||'').slice(0,20000);item.referenceNames=Array.isArray(c.referenceNames)?c.referenceNames.map(String):[];item.captureIds=Array.isArray(c.captureIds)?c.captureIds.filter(id=>s.images.some(i=>i.id===id&&i.kind==='screenshot')):[];return item;});
 s.concepts.push(...additions);saveProject(s);return json(res,{ok:true,ids:additions.map(c=>c.id)});}
 if(req.method==='POST'&&p==='/api/reference'){
 const b=await body(req),s=readProject();if(!references().some(r=>r.id===b.id))throw Error('Unknown reference');s.referenceNotes[b.id]={favorite:!!b.favorite,note:String(b.note||'').slice(0,5000)};saveProject(s);return json(res,{ok:true});}
 if(req.method==='POST'&&p==='/api/project'){
 const b=await body(req),s=readProject();for(const k of ['name','description','direction'])if(typeof b[k]==='string')s.project[k]=b[k].slice(0,20000);saveProject(s);return json(res,{ok:true});}
 if(req.method==='POST'&&p==='/api/import'){
 const b=await body(req),s=readProject();const match=/^data:image\/(png|jpeg|webp);base64,([A-Za-z0-9+/=\r\n]+)$/.exec(b.data||'');if(!match)throw Error('Choose a PNG, JPEG, or WebP image');
 const buffer=Buffer.from(match[2],'base64');if(buffer.length>20*1024*1024)throw Error('Image exceeds 20 MB');
 const valid=match[1]==='png'?buffer.subarray(0,8).equals(Buffer.from([137,80,78,71,13,10,26,10])):match[1]==='jpeg'?buffer[0]===255&&buffer[1]===216:buffer.toString('ascii',0,4)==='RIFF'&&buffer.toString('ascii',8,12)==='WEBP';if(!valid)throw Error('Image contents do not match format');
 if(b.conceptId&&!s.concepts.some(c=>c.id===b.conceptId))throw Error('Unknown concept');
 const parent=b.parentId?s.images.find(i=>i.id===b.parentId):null;if(b.parentId&&!parent)throw Error('Unknown previous version');
 const id=crypto.randomUUID(),name=id+'.'+(match[1]==='jpeg'?'jpg':match[1]);fs.writeFileSync(path.join(DATA,'images',name),buffer);
 s.images.push({id,file:name,title:String(b.title||'Untitled').slice(0,200),kind:b.kind==='screenshot'?'screenshot':'thumbnail',conceptId:b.conceptId||parent?.conceptId||'',parentId:parent?.id||'',version:parent?parent.version+1:1,prompt:String(b.prompt||''),status:'pending',feedback:'',createdAt:new Date().toISOString(),history:[]});saveProject(s);return json(res,{ok:true,id});}
 if(req.method==='POST'&&p==='/api/export'){
 const s=readProject(),approved=s.images.filter(i=>i.kind==='thumbnail'&&i.status==='approved');if(!approved.length)throw Error('Approve at least one thumbnail first');
 const folder=path.join(ROOT,'exports',new Date().toISOString().replace(/[:.]/g,'-'));fs.mkdirSync(folder,{recursive:true});approved.forEach((a,i)=>fs.copyFileSync(path.join(DATA,'images',a.file),path.join(folder,String(i+1).padStart(2,'0')+'-'+a.file)));fs.writeFileSync(path.join(folder,'manifest.json'),JSON.stringify({project:s.project,images:approved},null,2));return json(res,{ok:true,folder,count:approved.length});}
 if(req.method==='GET'&&['/','/app.js','/style.css'].includes(p))return file(res,path.join(ROOT,'public',p==='/'?'index.html':p.slice(1)));
 json(res,{error:'Not found'},404);
 }catch(e){json(res,{error:e.message},400);}
});
server.listen(PORT,'127.0.0.1',()=>console.log('Thumbnail Studio: http://127.0.0.1:'+PORT));
