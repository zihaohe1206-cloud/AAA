const fs=require('node:fs');
const cp=require('node:child_process');
function run(name,exe,args){
 const t=performance.now();
 const r=cp.spawnSync(exe,args,{cwd:name.startsWith('ocr-') ? 'review-repo' : '.',encoding:'utf8',maxBuffer:32*1024*1024});
 const ms=(performance.now()-t).toFixed(1);
 fs.writeFileSync('out/'+name+'.log',JSON.stringify([exe,...args])+'\n'+ms+' ms, exit '+r.status+'\n--- stdout ---\n'+(r.stdout??'')+'\n--- stderr ---\n'+(r.stderr??'')+(r.error?'\n'+r.error:''));
 console.log(name,ms,r.status,(r.stderr??'').slice(0,1000));
 if(r.status!==0)throw r.error??Error(name);
 return r.stdout;
}
const head=run('git-head','git',['--no-pager','-C','review-repo','rev-parse','HEAD','HEAD^']).trim().split(/\s+/)[0];
const opts=['--commit',head,'--format','json'];
console.log(run('ocr-version-cwd','../ocr.exe',['--version']));
const p=JSON.parse(run('ocr-preview-cwd','../ocr.exe',['delegate','preview',...opts,'--background-file','../SPEC.md']));
console.log(JSON.stringify(p));
if(p.reviewable_files?.length){
 const paths=p.reviewable_files.map(f=>f.path);
 console.log(run('ocr-rule','../ocr.exe',['delegate','rule',...opts,...paths]));
 fs.mkdirSync('ocr-out',{recursive:true});
 for(const [i,path] of paths.entries())
  run('git-diff-'+i,'git',['--no-pager','-C','review-repo','show','--no-ext-diff','--no-textconv','--no-color','--output='+require('node:path').resolve('ocr-out',i+'.patch'),head,'--',path]);
}


