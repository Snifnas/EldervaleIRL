import assert from 'node:assert/strict';
export function patchFinalIntegrationQO12(html){
 const replace=(a,b)=>{assert(html.includes(a),'QO12 anchor missing: '+a.slice(0,120));html=html.replace(a,b)};
 // Remove superseded presentation functions, not the underlying acceptance,
 // reward, archive, or recovery operations used by existing links.
 const remove=(start,end)=>{const a=html.indexOf(start),b=html.indexOf(end,a+start.length);assert(a>=0&&b>a,'QO12 cleanup boundary missing');html=html.slice(0,a)+html.slice(b)};
 remove('function qo3DiscoverLegacyQO7(root){','function qo3Archive(root){');
 remove('function qo3Archive(root){','let qo4OwnerKey=');
 // Keep the older QF9 manager helpers for existing compatibility routes.
 replace("const stages=qo4Button('Choose or revisit stage',", "const stages=qo4Button('Choose or revisit stage',");
 replace("stages.disabled=!qf3Ready();box.append(stages);return box;","stages.dataset.qo12Stages=name;stages.disabled=!qf3Ready();box.append(stages);return box;");
 assert(html.includes('data-qo9')||html.includes('dataset.qo9Complete'),'Direct quest completion missing');
 assert(html.includes('qo9MediaRecaps(t.index)')&&html.includes('qo9MediaRecaps(route.index)'),'Scarlet recap paths missing');
 assert(html.includes('window.irlQuestLifecycleQF2.commit'),'Lifecycle transaction missing');
 assert(html.includes('summary.addEventListener(\'click\',event=>'),'Synchronous disclosure fix missing');
 assert(!html.includes('content-visibility:auto;contain-intrinsic-size:auto 240px'),'Unsafe quest paint containment restored');
 return html;
}
