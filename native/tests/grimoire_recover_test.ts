// WR6 — synthetic PDF only, no live manuscript, credentials or network.
import { handler, recoverText } from "../db/grimoire-recover/handler.ts";
const assert = (condition: unknown, message: string) => { if (!condition) throw new Error(message); };
function fixturePdf(text: string): Uint8Array {
  const stream = text ? "BT /F1 14 Tf 50 700 Td (" + text + ") Tj ET" : "";
  const objects = [
    "<< /Type /Catalog /Pages 2 0 R >>",
    "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
    "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>",
    "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
    "<< /Length " + stream.length + " >>\nstream\n" + stream + "\nendstream"
  ];
  let pdf = "%PDF-1.4\n";
  const offsets = [0];
  objects.forEach((value,i) => { offsets.push(pdf.length); pdf += (i+1) + " 0 obj\n" + value + "\nendobj\n"; });
  const start = pdf.length;
  pdf += "xref\n0 6\n0000000000 65535 f \n";
  offsets.slice(1).forEach(n => { pdf += String(n).padStart(10,"0") + " 00000 n \n"; });
  pdf += "trailer\n<< /Size 6 /Root 1 0 R >>\nstartxref\n" + start + "\n%%EOF\n";
  return new TextEncoder().encode(pdf);
}
Deno.test("recover synthetic exact text; reject empty or malformed PDFs", async () => {
  const result = await recoverText(fixturePdf("Synthetic original."));
  assert(result.pages === 1 && result.text.trim() === "Synthetic original.", "original text mismatch");
  for (const data of [fixturePdf(""), new Uint8Array([0,1,2]), new Uint8Array(10*1024*1024+1)]) {
    let rejected = false;
    try { await recoverText(data); } catch { rejected = true; }
    assert(rejected, "invalid or empty PDF accepted");
  }
});
Deno.test("authenticated path is derived from the verified owner; no arbitrary path", async () => {
  const oldFetch = globalThis.fetch;
  const oldUrl = Deno.env.get("SUPABASE_URL");
  const oldKey = Deno.env.get("SUPABASE_ANON_KEY");
  const owner = "11111111-1111-4111-8111-111111111111";
  const authorization = "Bearer synthetic.fixture.authorization";
  let storageCalls = 0;
  Deno.env.set("SUPABASE_URL","https://fixture.invalid");
  Deno.env.set("SUPABASE_ANON_KEY","fixture-not-a-secret");
  try {
    globalThis.fetch = async (input, init) => {
      const url = String(input);
      assert(new Headers(init?.headers).get("Authorization") === authorization,"wrong caller token");
      assert(new Headers(init?.headers).get("apikey") === "fixture-not-a-secret","unexpected key");
      if (url === "https://fixture.invalid/auth/v1/user") return Response.json({id:owner,is_anonymous:false});
      assert(url === "https://fixture.invalid/storage/v1/object/authenticated/quest-manuscripts/" + owner + "/the-hundred-word-tale/manuscript.pdf","untrusted storage path");
      storageCalls++;
      return new Response(new Uint8Array(fixturePdf("Synthetic original.")),{headers:{"Content-Type":"application/pdf"}});
    };
    const call = (body: unknown, auth = authorization) => handler(new Request("https://fixture.invalid/functions/v1/grimoire-recover",{method:"POST",headers:{Authorization:auth,"Content-Type":"application/json"},body:JSON.stringify(body)}));
    assert((await call({quest_key:"the-hundred-word-tale"},"")).status === 401,"anonymous accepted");
    assert((await call({quest_key:"../other-owner"})).status === 400,"traversal accepted");
    assert((await call({quest_key:"the-hundred-word-tale",owner_id:"other"})).status === 400,"owner override accepted");
    assert(storageCalls === 0,"invalid request accessed storage");
    const result = await call({quest_key:"the-hundred-word-tale"});
    const payload = await result.json();
    assert(result.status === 200 && payload.text.trim() === "Synthetic original." && storageCalls === 1,"owner recovery failed");
    assert(result.headers.get("Cache-Control") === "private, no-store","private response cacheable");
    globalThis.fetch = async () => new Response(null,{status:401});
    assert((await call({quest_key:"the-hundred-word-tale"})).status === 401,"invalid identity accepted");
  } finally {
    globalThis.fetch=oldFetch;
    if (oldUrl === undefined) Deno.env.delete("SUPABASE_URL"); else Deno.env.set("SUPABASE_URL",oldUrl);
    if (oldKey === undefined) Deno.env.delete("SUPABASE_ANON_KEY"); else Deno.env.set("SUPABASE_ANON_KEY",oldKey);
  }
});
