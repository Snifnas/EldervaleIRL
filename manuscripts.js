// These quests leave the player with a written work they may want to keep.
const writingQuests = new Set([
  'The Hundred-Word Tale', 'The Unreliable Narrator', 'A Story Worth Keeping',
  'The Play That Ate Its Author', 'The Unsent Letter', 'Return to Sender',
  'The Address That Vanished', 'Mail for the Future', 'The Guestbook of Ordinary Days',
  'The Clockwork Diorama', 'The Invisible City', 'A Puzzle for the Ages', 'The Scrolls of Tomorrow',
  'The Alderwick Dossier', 'The Trial of the Missing Ring', 'The Festival of False Endings',
  'The Locked Room Without a Lock', 'A Message Across the Void', 'The Museum of Failed Inventions',
  'The Letter to a Fictional Stranger', 'The Great Migration', 'The Pocket Field Guide', 'The Moon’s Missing Face', "The Moon's Missing Face", 'The Shield of Common Sense'
]);

function manuscriptButton(title, label) {
  return writingQuests.has(title)
    ? (window.irlWritingWR?.button(title)||'') + '<button type="button" class="btn" data-manuscript="' + esc(title) + '">' + label + '</button>'
    : '';
}

async function guestManuscript(key, file) {
  const db = await new Promise((resolve, reject) => {
    const request = indexedDB.open('eldervale-guest-manuscripts', 1);
    request.onupgradeneeded = () => request.result.createObjectStore('pdfs');
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(request.error);
  });
  try {
    return await new Promise((resolve, reject) => {
      const tx = db.transaction('pdfs', file ? 'readwrite' : 'readonly');
      const store = tx.objectStore('pdfs');
      const request = file ? store.put(file, key) : store.get(key);
      tx.oncomplete = () => resolve(request.result);
      tx.onabort = () => reject(tx.error);
    });
  } finally { db.close(); }
}

let manuscriptURL;
function releaseManuscript() {
  if (manuscriptURL) URL.revokeObjectURL(manuscriptURL);
  manuscriptURL = null;
}
document.addEventListener('close', event => {
  if (event.target.id === 'modal') releaseManuscript();
}, true);
window.addEventListener('irl-profile-change', () => {
  if (document.querySelector('#manuscript-editor')) closeDialog();
  releaseManuscript();
});

async function openManuscript(title) {
  const quest = QUESTS.find(q => q[0] === title);
  if (!writingQuests.has(title) || !complete(quest) || window.irlProgressReady?.() === false) return;
  const cloud = window.irlManuscriptStore?.();
  const character = S;
  const key = title.toLowerCase().replace(/[^a-z0-9]+/g, '-');
  const folder = cloud && cloud.owner + '/' + key;
  const path = folder + '/manuscript.pdf';
  releaseManuscript();
  showDialog('<section id="manuscript-editor"><h2>' + esc(title) + '</h2><p class="sub">' +
    (cloud ? 'Your private manuscript, available on devices signed in to this character.' :
      'Guest manuscripts are kept in this browser on this device.') +
    '</p><p role="status"></p><div class="row" data-reader></div>' +
    '<label for="manuscript-file">Final work · optional PDF, up to 10 MB</label>' +
    '<input type="file" id="manuscript-file" accept="application/pdf,.pdf"><div class="row">' +
    '<button type="button" class="btn" data-store disabled>Save PDF</button>' +
    '<button type="button" class="btn" onclick="closeDialog()">Close</button></div></section>');
  const editor = el('manuscript-editor'), picker = el('manuscript-file');
  const status = editor.querySelector('[role=status]'), saveButton = editor.querySelector('[data-store]');
  const reader = editor.querySelector('[data-reader]');
  const current = () => editor.isConnected && el('modal').open && S === character &&
    (window.irlManuscriptStore?.()?.owner || null) === (cloud?.owner || null);
  function showFile(blob) {
    releaseManuscript();
    manuscriptURL = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.className = 'btn';
    link.textContent = 'Read PDF';
    link.href = manuscriptURL;
    link.target = '_blank';
    link.rel = 'noopener';
    const download = link.cloneNode(true);
    download.textContent = 'Download';
    download.download = title + '.pdf';
    reader.replaceChildren(link, download);
    saveButton.textContent = 'Replace PDF';
  }

  picker.disabled = true;
  try {
    let existing;
    if (cloud) {
      const list = await cloud.bucket.list(folder, { limit: 1, search: 'manuscript.pdf' });
      if (list.error) throw list.error;
      if (list.data.some(entry => entry.name === 'manuscript.pdf')) {
        const result = await cloud.bucket.download(path);
        if (result.error) throw result.error;
        existing = result.data;
      }
    } else existing = await guestManuscript(key);
    if (!current()) return;
    if (existing) showFile(existing);
    status.textContent = existing ? 'Saved manuscript' : 'No manuscript attached yet.';
  } catch {
    if (current()) status.textContent = 'Could not load your manuscript. Close and reopen to retry.';
    return;
  }
  picker.disabled = false;
  picker.onchange = () => { saveButton.disabled = !picker.files.length; };
  saveButton.onclick = async () => {
    const file = picker.files[0];
    if (!file || !current() || window.irlProgressReady?.() === false) return;
    saveButton.disabled = picker.disabled = true;
    try {
      if (file.size > 10 * 1024 * 1024 || !file.size ||
          !(await file.slice(0, 1024).text()).includes('%PDF-')) {
        status.textContent = 'Choose a PDF of up to 10 MB.';
        return;
      }
      if (!current()) return;
      const pdf = file.slice(0, file.size, 'application/pdf');
      status.textContent = 'Saving manuscript…';
      if (cloud) {
        const result = await cloud.bucket.upload(path, pdf, { contentType: 'application/pdf', upsert: true, cacheControl: '0' });
        if (result.error) throw result.error;
      } else await guestManuscript(key, pdf);
      if (!current()) return;
      showFile(pdf);
      picker.value = '';
      status.textContent = 'Manuscript saved. You can read it again in Adventure Log.';
    } catch {
      if (current()) status.textContent = 'The PDF could not be saved. Try again.';
    } finally {
      picker.disabled = false;
      saveButton.disabled = !picker.files.length;
    }
  };
}
document.addEventListener('click', event => {
  const button = event.target.closest?.('[data-manuscript]');
  if (button) openManuscript(button.dataset.manuscript);
});
