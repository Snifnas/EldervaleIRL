// OP4–OP6: original, edition-independent commentary. Stable IDs match the OP1 catalogue.
import first from './analyses/oracle-001-025.mjs';
import second from './analyses/oracle-026-050.mjs';
import third from './analyses/oracle-051-075.mjs';
import fourth from './analyses/oracle-076-100.mjs';
import fifth from './analyses/oracle-101-125.mjs';
import sixth from './analyses/oracle-126-150.mjs';
import seventh from './analyses/oracle-151-175.mjs';
import eighth from './analyses/oracle-176-200.mjs';
import ninth from './analyses/oracle-201-225.mjs';
import tenth from './analyses/oracle-226-250.mjs';
import eleventh from './analyses/oracle-251-275.mjs';
import twelfth from './analyses/oracle-276-300.mjs';
import examples from './analyses/oracle-examples-001-100.mjs';
import {aphorismId} from './oracle.mjs';
const rows=[...first,...second,...third,...fourth,...fifth,...sixth,...seventh,...eighth,...ninth,...tenth,...eleventh,...twelfth];
export const analyses=Object.freeze(rows.map((r,i)=>{
 const example=i<100?examples[i]:r.example;
 if(r.id!==aphorismId(i+1)||typeof example!=='string'||!example.trim())throw new Error('Oracle commentary catalogue mismatch');
 return Object.freeze({...r,example,tags:Object.freeze([...r.tags])});
}));
export const analysisCount=analyses.length;
const byId=new Map(analyses.map(r=>[r.id,r]));
export function analysisFor(id){return byId.get(id)??null}
