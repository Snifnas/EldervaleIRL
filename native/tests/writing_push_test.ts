import {payload,safeEndpoint,secureEqual,validKeys,retry} from '../db/writing-push/handler.ts';
function check(value:unknown){if(!value)throw Error('WR5 test failed')}
Deno.test('endpoint allowlist rejects SSRF and malformed keys',()=>{
 check(safeEndpoint('https://web.push.apple.com/token'));check(safeEndpoint('https://fcm.googleapis.com/fcm/send/token'));
 for(const url of ['http://web.push.apple.com/token','https://web.push.apple.com.evil.example/token','https://127.0.0.1/token','https://evil@web.push.apple.com/token','https://web.push.apple.com:444/token','https://web.push.apple.com/token#secret'])check(!safeEndpoint(url));
 check(validKeys('a'.repeat(87),'b'.repeat(22)));check(!validKeys('a','b'));
});
Deno.test('dispatch secret and payload',()=>{
 check(secureEqual('a'.repeat(64),'a'.repeat(64)));check(!secureEqual('a'.repeat(64),'b'.repeat(64)));check(!secureEqual('a','a'));
 check(Object.keys(JSON.parse(payload)).join(',')==='kind');
});
Deno.test('bounded retry',()=>{
 check(retry(1,410).remove);check(retry(1,401).dead);check(!retry(1,429).dead);check(!retry(1,503).dead);check(retry(5,503).dead);
});
