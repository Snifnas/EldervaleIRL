// WR6: authenticated, read-only recovery of an existing private manuscript.
// No service-role key, arbitrary URLs, writes, response caching, or text logging.
import { getDocumentProxy, extractText } from "npm:unpdf@1.6.2";

const MAX_PDF = 10 * 1024 * 1024;
const MAX_TEXT = 65536;
const ALLOWED = new Set([
  "the-hundred-word-tale", "the-unreliable-narrator", "a-story-worth-keeping",
  "the-play-that-ate-its-author", "the-unsent-letter", "return-to-sender",
  "the-address-that-vanished", "mail-for-the-future", "the-guestbook-of-ordinary-days",
  "the-clockwork-diorama", "the-invisible-city", "a-puzzle-for-the-ages",
  "the-scrolls-of-tomorrow", "the-alderwick-dossier", "the-trial-of-the-missing-ring",
  "the-festival-of-false-endings", "the-locked-room-without-a-lock", "a-message-across-the-void",
  "the-museum-of-failed-inventions", "the-letter-to-a-fictional-stranger", "the-great-migration",
  "the-pocket-field-guide", "the-moon-s-missing-face", "the-shield-of-common-sense"
]);
const json = (status: number, body: Record<string, unknown>) => new Response(JSON.stringify(body), {
  status, headers: { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "private, no-store", "X-Content-Type-Options": "nosniff" }
});
async function bounded(response: Request | Response, maximum: number): Promise<Uint8Array> {
  const size = Number(response.headers.get("content-length") || 0);
  if (size > maximum || !response.body) throw new Error("size");
  const reader = response.body.getReader();
  const parts: Uint8Array[] = [];
  let total = 0;
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      total += value.byteLength;
      if (total > maximum) throw new Error("size");
      parts.push(value);
    }
  } finally { await reader.cancel().catch(() => {}); reader.releaseLock(); }
  const bytes = new Uint8Array(total);
  let offset = 0;
  for (const part of parts) { bytes.set(part, offset); offset += part.byteLength; }
  return bytes;
}
export async function recoverText(bytes: Uint8Array): Promise<{text: string; pages: number}> {
  if (bytes.length < 5 || bytes.length > MAX_PDF || new TextDecoder().decode(bytes.slice(0, 5)) !== "%PDF-") throw new Error("invalid");
  const pdf = await getDocumentProxy(bytes, { isEvalSupported: false, stopAtErrors: true, useSystemFonts: false, disableFontFace: true, verbosity: 0 });
  try {
    if (pdf.numPages < 1 || pdf.numPages > 32) throw new Error("page_limit");
    const result = await extractText(pdf, { mergePages: false });
    if (!Array.isArray(result.text) || result.text.some((page) => !page.trim())) throw new Error("missing_text_layer");
    const text = result.text.join("\n\n");
    if (!text.trim() || text.includes("\u0000") || text.includes("\ufffd") || new TextEncoder().encode(text).length > MAX_TEXT) throw new Error("unsupported_text");
    return {text, pages: pdf.numPages};
  } finally { await pdf.destroy(); }
}
export async function handler(req: Request): Promise<Response> {
  if (req.method !== "POST") return json(405, { error: "method" });
  const auth = req.headers.get("Authorization") || "";
  if (!/^Bearer [A-Za-z0-9._-]{20,8192}$/.test(auth)) return json(401, { error: "authentication" });
  const url = Deno.env.get("SUPABASE_URL");
  const key = Deno.env.get("SUPABASE_ANON_KEY");
  if (!url || !key) return json(503, { error: "unavailable" });
  const headers = { apikey: key, Authorization: auth };
  try {
    const identity = await fetch(url + "/auth/v1/user", { headers, redirect: "error", signal: AbortSignal.timeout(8000) });
    if (!identity.ok) return json(401, { error: "authentication" });
    const user = await identity.json();
    if (user.is_anonymous || typeof user.id !== "string" || !/^[0-9a-f-]{36}$/i.test(user.id)) return json(401, { error: "authentication" });
    let body;
    try { body = JSON.parse(new TextDecoder().decode(await bounded(req, 1024))); }
    catch { return json(400, { error: "invalid_request" }); }
    if (!body || Object.keys(body).length !== 1 || !ALLOWED.has(body.quest_key)) return json(400, { error: "invalid_quest" });
    const path = [user.id, body.quest_key, "manuscript.pdf"].map(encodeURIComponent).join("/");
    const pdf = await fetch(url + "/storage/v1/object/authenticated/quest-manuscripts/" + path, { headers, redirect: "error", signal: AbortSignal.timeout(15000) });
    if (!pdf.ok) return json(pdf.status === 401 || pdf.status === 403 ? 403 : 404, { error: "original_unavailable" });
    const result = await recoverText(await bounded(pdf, MAX_PDF));
    return json(200, { quest_key: body.quest_key, ...result });
  } catch { return json(422, { error: "extraction_unavailable" }); }
}
if (import.meta.main) Deno.serve(handler);
