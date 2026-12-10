// Reading milestone metadata only. No generated philosophical syntheses.
import {milestones} from './oracle.mjs';
export const syntheses=Object.freeze(milestones.map((m,i)=>{
 const kind=i<30?'chapter':i<36?'act':'finale',number=i<30?i+1:i<36?i-29:null;
 const label=kind==='chapter'?'Chapter '+String(number).padStart(2,'0'):kind==='act'?'Act '+number:'Final';
 return Object.freeze({...m,kind,number,label});
}));
const byId=new Map(syntheses.map(x=>[x.id,x]));
export const synthesisFor=id=>byId.get(id)??null;
export function synthesesAt(page){if(!Number.isInteger(page)||page<1||page>300)return [];return syntheses.filter(x=>x.last===page)}
export function milestoneStatus(id,completed){
 const m=synthesisFor(id);if(!m||!Number.isInteger(completed)||completed<0||completed>300)return null;
 const covered=Math.min(m.last-m.first+1,Math.max(0,completed-m.first+1)),total=m.last-m.first+1;
 return {covered,total,complete:covered===total};
}
