const fs=require('fs'),cp=require('child_process'),path=require('path');
function run(name,exe,args){
const t=performance.now(),r=cp.spawnSync(exe,args,{encoding:'utf8'}),ms=(performance.now()-t).toFixed(1);
fs.writeFileSync('out/'+name+'.log',JSON.stringify([exe,...args])+'\n'+ms+' ms, exit '+r.status+'\n--- stdout ---\n'+r.stdout+'\n--- stderr ---\n'+r.stderr);
console.log(name,ms,r.status);
return r.stdout;
}
const git=['--no-pager','-C','review-repo'];
const paths=run('git-paths','git',[...git,'diff','--name-only','HEAD^','HEAD']).trim().split(/\r?\n/);
const head=run('git-refs','git',[...git,'rev-parse','HEAD','HEAD^']).trim().split(/\r?\n/)[0];
run('ocr-rule-diagnostic','./ocr.exe',['delegate','rule','--repo','review-repo','--commit',head,'--format','json',...paths]);
fs.mkdirSync('ocr-out',{recursive:true});
for(const [i,p] of paths.entries())run('git-diff-'+i,'git',[...git,'show','--no-ext-diff','--no-textconv','--no-color','--output='+path.resolve('ocr-out',i+'.patch'),head,'--',p]);
const actual=paths.map((p,i)=>fs.readFileSync('ocr-out/'+i+'.patch','utf8').split(/(?=^diff --git )/m).at(-1)).join('');
const normalize=s=>s.replace(/^(diff --git a\/|--- a\/)(?:a\/|b\/)/gm,'$1').replace(/( b\/|^\+\+\+ b\/)(?:a\/|b\/)/gm,'$1').replace(/\r\n/g,'\n');
if(normalize(actual)!==normalize(fs.readFileSync('review.patch','utf8')))throw Error('patch mismatch');
console.log('Patch verified');
for(const p of ['tools/dispatch.ps1','tools/read-douyin.ps1']){
const b=fs.readFileSync('review-repo/'+p);console.log(p,'non-ASCII lines',b.toString('utf8').split('\n').flatMap((l,i)=>/[^\x00-\x7f]/.test(l)?[i+1]:[]));
}
