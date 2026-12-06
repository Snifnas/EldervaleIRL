// Generates disposable PostgreSQL seed SQL and a signed fixture JWT.
// Never accepts live credentials; only used by the local CI service.
import {readFileSync,writeFileSync} from 'node:fs';
import {createHmac} from 'node:crypto';
const c=JSON.parse(readFileSync('native/data/catalog.json','utf8'));
const schema=readFileSync(process.argv[2],'utf8').split('create policy eldervale_world_read')[0];
if(!schema.includes('create policy own_update') || !schema.includes('create policy own_read')) throw Error('Browser RLS source missing');
const ids=['11111111-1111-4111-8111-111111111111','22222222-2222-4222-8222-222222222222'];
const secret='local-eldervale-disposable-jwt-signing-key-not-for-production';
const enc=v=>Buffer.from(JSON.stringify(v)).toString('base64url');
const msg=enc({alg:'HS256',typ:'JWT'})+'.'+enc({role:'authenticated',sub:ids[0],exp:Math.floor(Date.now()/1000)+3600});
const jwt=msg+'.'+createHmac('sha256',secret).update(msg).digest('base64url');
const esc=v=>"'"+v.replaceAll("'","''")+"'";
let sql=`create role anon nologin;
create role authenticated nologin;
create role service_role nologin bypassrls;
create role authenticator login password 'fixture-only' noinherit;
grant anon, authenticated to authenticator;
create schema auth;
create table auth.users(id uuid primary key);
create function auth.uid() returns uuid language sql stable as $uid$ select nullif(current_setting('request.jwt.claims', true),'')::jsonb->>'sub' $uid$;
`;
// Explicit cast is necessary for the UUID-returning auth.uid fixture.
sql=sql.replace("select nullif(current_setting('request.jwt.claims', true),'')::jsonb->>'sub'", "select (nullif(current_setting('request.jwt.claims', true),'')::jsonb->>'sub')::uuid");
sql+="grant usage on schema auth to authenticated; grant execute on function auth.uid() to authenticated;\n"+schema+"\n";
// Apply the original discovery/reward migrations and canonical-name trigger to
// the empty disposable table, reproducing the current live constraints.
for(const filename of process.argv.slice(3))sql+=readFileSync(filename,"utf8")+"\n";
for(let i=0;i<ids.length;i++){
 const name='fixture_'+i;
 const state={...c.base,name,future:{nested:[1,{retain:true}]}};
 sql+="insert into auth.users values ("+esc(ids[i])+");\n";
 sql+="insert into public.adventurers(user_id,username,season,state,updated_at) values ("+[esc(ids[i]),esc(name),'15',esc(JSON.stringify(state))+'::jsonb',esc('2026-11-30T00:00:00Z')].join(',')+");\n";
}
writeFileSync('/tmp/eldervale-fixture.sql',sql);
writeFileSync('/tmp/eldervale-fixture.jwt',jwt);
