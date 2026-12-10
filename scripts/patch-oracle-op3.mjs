import assert from 'node:assert/strict';
export function patchOracleOP3(html,css){
 const replace=(a,b)=>{assert(html.includes(a),'OP3 anchor missing: '+a.slice(0,120));html=html.replace(a,b)};
 replace('</head>','<style id="op3-style">'+css+'</style></head>');
 const bridge='async function op3Open(reviewId=null){const owner=op2Owner(),v=op2View();if(!owner||v.status!=="accepted"||!["active","completed","on-hold","abandoned"].includes(op2Lifecycle()?.status))return;try{const M=await import("./shared/reading/oracle-reader.mjs");if(op2Owner()!==owner)return;await M.openOracleReader({owner,next:v.next??300,live:()=>op2Owner()===owner,claim:id=>op8Complete(owner,id),canClaim:()=>op8Ready(owner),syncReady:()=>op2Owner()===owner&&qf3Ready(),receiptFor:id=>window.irlOracleOP2.rewardHistory(S,owner)?.find(r=>r.id===id)??null,initialCodex:reviewId==="codex",initialReview:typeof reviewId==="string"?reviewId:null,history:()=>{if(op2Owner()!==owner)return [];const fresh=op2View();return fresh.status==="accepted"?fresh.history:[]},progress:()=>{if(op2Owner()!==owner)return null;const fresh=op2View();return fresh.status==="accepted"?fresh.completed:null}})}catch{if(op2Owner()===owner)toast("Reader unavailable. Reconnect and try again.")}}\n';
 replace('function op2Panel(row){',bridge+'function op2Panel(row){');
 replace('qo4Node("p","The integrated reader is being prepared. No reading completion or reward can be claimed in this release.")','qo4Button("Open Oracle reader",op3Open,"mc6-primary"),qo4Button("Open Codex of Prudence",()=>op3Open("codex"))');
 replace('const b=qo4Button("View reading adventure",()=>qo5Open(r.id),"mc6-primary")','const b=qo4Button("Open Oracle reader",op3Open,"mc6-primary")');
 replace("const history=qo5Section('Saved adventure record')","if(r.id===window.irlOracleOP2.ID&&op2View().status==='accepted'){const reading=qo5Section('Revisit the Oracle');reading.append(qo4Button('Open Oracle reader',op3Open,'mc6-primary'),qo4Button('Open Codex of Prudence',()=>op3Open('codex')));host.append(reading,op10RewardsPanel())}\n const history=qo5Section('Saved adventure record')");
 return html;
}
