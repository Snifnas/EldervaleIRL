// OP4: original, edition-independent commentary. Stable IDs match the OP1 catalogue.
import first from './analyses/oracle-001-025.mjs';
import second from './analyses/oracle-026-050.mjs';
import third from './analyses/oracle-051-075.mjs';
import fourth from './analyses/oracle-076-100.mjs';
import examples from './analyses/oracle-examples-001-100.mjs';
import {aphorismId} from './oracle.mjs';
const rows=[...first,...second,...third,...fourth];
export const analyses=Object.freeze(rows.map((r,i)=>{
 if(r.id!==aphorismId(i+1)||typeof examples[i]!=='string'||!examples[i].trim())throw new Error('Oracle commentary catalogue mismatch');
 return Object.freeze({...r,example:examples[i],tags:Object.freeze([...r.tags])});
}));
export const analysisCount=analyses.length;
const byId=new Map(analyses.map(r=>[r.id,r]));
export function analysisFor(id){return byId.get(id)??null}
