// Generic payload only: no player text, title, owner ID or push keys in logs.
export const payload=JSON.stringify({kind:'writing-letter-ready'});
const allowedHosts=new Set(['web.push.apple.com','fcm.googleapis.com','updates.push.services.mozilla.com','push.services.mozilla.com']);
export function safeEndpoint(input:unknown):input is string{
 if(typeof input!=='string'||input.length>2048)return false;
 try{const u=new URL(input);return u.protocol==='https:'&&!u.username&&!u.password&&!u.port&&!u.hash&&(allowedHosts.has(u.hostname)||u.hostname.endsWith('.push.apple.com'))&&u.pathname.length>1}catch{return false}
}
export function secureEqual(a:string,b:string):boolean{
 if(a.length!==64||b.length!==64)return false;
 let diff=0;for(let i=0;i<64;i++)diff|=a.charCodeAt(i)^b.charCodeAt(i);return diff===0;
}
export function validKeys(p:unknown,a:unknown):boolean{
 return typeof p==='string'&&/^[A-Za-z0-9_-]{87}$/.test(p)&&typeof a==='string'&&/^[A-Za-z0-9_-]{22}$/.test(a);
}
export function retry(attempts:number,code:number,now=Date.now()){
 if(code===404||code===410)return {remove:true,dead:true};
 const dead=attempts>=5||(code>=400&&code<500&&code!==408&&code!==429);
 return {remove:false,dead,next_attempt_at:new Date(now+Math.min(60,2**Math.max(1,attempts))*60000).toISOString()};
}
