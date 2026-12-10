import assert from 'node:assert/strict';
export function patchOracleOP3(html,css){
 const replace=(a,b)=>{assert(html.includes(a),'OP3 anchor missing: '+a.slice(0,120));html=html.replace(a,b)};
 replace('</head>','<style id="op3-style">'+css+'</style></head>');
 const bridge='async function op3Open(){const owner=op2Owner(),v=op2View();if(!owner||v.status!=="accepted"||!["active","completed","on-hold","abandoned"].includes(op2Lifecycle()?.status))return;try{const M=await import("./shared/reading/oracle-reader.mjs");if(op2Owner()!==owner)return;await M.openOracleReader({owner,next:v.next??300,live:()=>op2Owner()===owner})}catch{if(op2Owner()===owner)toast("Reader unavailable. Reconnect and try again.")}}\n';
 replace('function op2Panel(row){',bridge+'function op2Panel(row){');
 replace('qo4Node("p","The integrated reader is being prepared. No reading completion or reward can be claimed in this release.")','qo4Button("Open Oracle reader",op3Open,"mc6-primary")');
 // Preserve existing archive recovery, add read-only access for accepted archived routes.
 return html;
}
