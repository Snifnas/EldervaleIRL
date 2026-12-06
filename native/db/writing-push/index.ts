import {createClient} from 'npm:@supabase/supabase-js@2.49.4';
import webpush from 'npm:web-push@3.6.7';
import {payload,safeEndpoint,secureEqual,validKeys,retry} from './handler.ts';
const url=Deno.env.get('SUPABASE_URL')||'', secret=Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')||'';
const headers={'Content-Type':'application/json','Cache-Control':'no-store','Access-Control-Allow-Origin':'*','Access-Control-Allow-Headers':'authorization, apikey, content-type, x-client-info','Access-Control-Allow-Methods':'POST, OPTIONS'};
const reply=(status:number,body:Record<string,unknown>)=>new Response(JSON.stringify(body),{status,headers});
const configCols='dispatch_secret,vapid_public,vapid_private';
Deno.serve(async req=>{
 if(req.method==='OPTIONS')return new Response(null,{status:204,headers});
 if(req.method!=='POST'||!url||!secret)return reply(503,{error:'Unavailable'});
 const admin=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false}});
 try{
  const dispatch=req.headers.get('x-wr-dispatch-key');
  if(dispatch!==null){
   const {data:config,error}=await admin.from('wr_push_config').select(configCols).eq('id',true).single();
   if(error||!config||!secureEqual(dispatch,config.dispatch_secret))return reply(403,{error:'Forbidden'});
   if(!config.vapid_public||!config.vapid_private)return reply(200,{processed:0});
   const {data:jobs,error:claimError}=await admin.rpc('wr_claim_push',{batch_size:10});
   if(claimError||!Array.isArray(jobs))return reply(503,{error:'Unavailable'});
   const options={TTL:86400,urgency:'normal' as const,topic:'eldervale-letter',timeout:8000,vapidDetails:{subject:url,publicKey:config.vapid_public,privateKey:config.vapid_private}};
   await Promise.all(jobs.map(async job=>{
    let result:Record<string,unknown>={lease_until:null};
    if(!safeEndpoint(job.endpoint)||!validKeys(job.p256dh,job.auth))result.dead=true;
    else{
     try{
      await webpush.sendNotification({endpoint:job.endpoint,keys:{p256dh:job.p256dh,auth:job.auth}},payload,options);
      result.sent_at=new Date().toISOString();
     }catch(e){
      const code=Number((e as {statusCode?:number})?.statusCode)||0;
      const next=retry(job.attempts,code);
      if(next.remove){await admin.from('wr_push_subscriptions').delete().eq('owner_id',job.owner_id).eq('endpoint',job.endpoint);return}
      result={...result,dead:next.dead,next_attempt_at:next.next_attempt_at};
     }
    }
    await admin.from('wr_push_deliveries').update(result).eq('owner_id',job.owner_id).eq('quest_key',job.quest_key).eq('endpoint',job.endpoint).eq('claim_id',job.claim_id);
   }));
   return reply(200,{processed:jobs.length});
  }
  const token=(req.headers.get('authorization')||'').replace(/^Bearer /i,'');
  if(!token)return reply(401,{error:'Authentication required'});
  const {data:{user},error:authError}=await admin.auth.getUser(token);
  if(authError||!user)return reply(401,{error:'Authentication required'});
  const first=await admin.from('wr_push_config').select('vapid_public').eq('id',true).single();
  if(first.error||!first.data)return reply(503,{error:'Unavailable'});
  if(first.data.vapid_public)return reply(200,{publicKey:first.data.vapid_public});
  const generated=webpush.generateVAPIDKeys();
  const updated=await admin.from('wr_push_config').update({vapid_public:generated.publicKey,vapid_private:generated.privateKey}).eq('id',true).is('vapid_public',null);
  if(updated.error)return reply(503,{error:'Unavailable'});
  const final=await admin.from('wr_push_config').select('vapid_public').eq('id',true).single();
  return final.error||!final.data?.vapid_public?reply(503,{error:'Unavailable'}):reply(200,{publicKey:final.data.vapid_public});
 }catch{return reply(503,{error:'Unavailable'})}
});
