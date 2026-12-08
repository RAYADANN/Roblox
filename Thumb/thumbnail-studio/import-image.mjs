import fs from 'node:fs';
import path from 'node:path';
const [file,title,conceptId='',parentId='',kind='thumbnail',promptFile='']=process.argv.slice(2);
if(!file||!title)throw Error('Usage: node import-image.mjs FILE TITLE [CONCEPT_ID] [PARENT_ID] [thumbnail|screenshot] [PROMPT_FILE]');
const mime={'.png':'png','.jpg':'jpeg','.jpeg':'jpeg','.webp':'webp'}[path.extname(file).toLowerCase()];
if(!mime)throw Error('Use PNG, JPEG, or WebP');
const projectId=process.env.THUMBNAIL_PROJECT_ID||'melt-ice-for-pets';
const r=await fetch('http://127.0.0.1:4317/api/import?projectId='+encodeURIComponent(projectId),{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({title,conceptId,parentId,kind,prompt:promptFile?fs.readFileSync(promptFile,'utf8'):'',data:`data:image/${mime};base64,${fs.readFileSync(file).toString('base64')}`})});
const result=await r.json();if(!r.ok)throw Error(result.error);console.log(JSON.stringify(result));
