// OP7: the synthesis catalogue is a read-only projection of OP1 milestone IDs.
import {milestones,aphorismId} from './oracle.mjs';
import {analysisFor} from './oracle-analyses.mjs';
import chapters from './syntheses/oracle-chapters.mjs';
import {acts,finale} from './syntheses/oracle-acts.mjs';
if(chapters.length!==30||acts.length!==6)throw Error('Oracle synthesis coverage mismatch');
const content=[...chapters,...acts,finale];
export const syntheses=Object.freeze(milestones.map((m,i)=>{
 const [title,synthesis,tension,application,reflection,refs]=content[i]??[];
 if(![title,synthesis,tension,application,reflection].every(v=>typeof v==='string'&&v.trim())||!Array.isArray(refs)||!refs.length||new Set(refs).size!==refs.length||refs.some(n=>!Number.isInteger(n)||n<m.first||n>m.last||!analysisFor(aphorismId(n))))throw Error('Invalid synthesis '+m.id);
 const kind=i<30?'chapter':i<36?'act':'finale',number=i<30?i+1:i<36?i-29:null;
 const label=kind==='chapter'?'Chapter '+String(number).padStart(2,'0'):kind==='act'?'Act '+number:'Final';
 return Object.freeze({...m,kind,number,label,title,synthesis,tension,application,reflection,refs:Object.freeze([...refs])});
}));
const byId=new Map(syntheses.map(x=>[x.id,x]));
export const synthesisFor=id=>byId.get(id)??null;
export function synthesesAt(page){
 if(!Number.isInteger(page)||page<1||page>300)return [];
 return syntheses.filter(x=>x.last===page);
}
// Only the authenticated OP2 ledger's validated completed count may be supplied by the bridge.
// A page number, preview, or viewed synthesis never changes progress.
export function milestoneStatus(id,completed){
 const m=synthesisFor(id);if(!m||!Number.isInteger(completed)||completed<0||completed>300)return null;
 const covered=Math.min(m.last-m.first+1,Math.max(0,completed-m.first+1)),total=m.last-m.first+1;
 return {covered,total,complete:covered===total};
}
