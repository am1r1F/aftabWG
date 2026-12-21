// One spelling for Persian search. The index (scripts/search-index.mjs) is built from pages written in it, and every query typed into
// the search box is rewritten to it as it is typed, so Arabic ي / ك, Persian / Arabic-Indic / Latin digits and the half-space (ZWNJ)
// find the same pages. Pagefind folds none of these by itself.
const letters = { 'ي': 'ی', 'ى': 'ی', 'ك': 'ک' }; // ي ى → ی, ك → ک

// The half-space goes from inside a word. A word that is only half-spaces stays: the page has it as a word of its own, and the index must count the same words.
export const canonical = (s) =>
  s.replace(/[يىك]/g, (c) => letters[c])
    .replace(/[۰-۹٠-٩]/g, (d) => String(d.charCodeAt(0) % 16)) // ۰-۹ and ٠-٩ → 0-9
    .replace(/\S+/g, (word) => (/^\u200c+$/.test(word) ? word : word.replace(/\u200c/g, '')));

// The search box is made after the page loads, so the listener is on the document, before Pagefind's own (capture phase).
if (typeof document !== 'undefined') {
  document.addEventListener('input', (e) => {
    const box = e.target;
    if (e.isComposing || !(box instanceof HTMLInputElement) || !box.classList.contains('pagefind-ui__search-input')) return; // an input method is mid-word: its text is not ours to rewrite
    const text = canonical(box.value);
    if (text !== box.value) {
      const caret = canonical(box.value.slice(0, box.selectionStart ?? box.value.length)).length;
      box.value = text;
      box.setSelectionRange(caret, caret);
    }
    if (typeof document.querySelector === 'function') showPicks(document);
  }, true);

  // An empty search offers four places. Typing hides them and Pagefind's results take over.
  const picks = {
    en: [
      ['Install', '/manual/en/start/install/'],
      ['First client', '/manual/en/setup/clients-and-plans/'],
      ['Iran path', '/manual/en/start/path-iran/'],
      ['Cannot connect', '/manual/en/guides/cannot-connect/'],
    ],
    fa: [
      ['نصب', '/manual/start/install/'],
      ['کاربران و بسته\u200cها', '/manual/setup/clients-and-plans/'],
      ['کاربرانم در ایران\u200cاند', '/manual/start/path-iran/'],
      ['کاربر وصل نمی\u200cشود', '/manual/guides/cannot-connect/'],
    ],
  };
  function showPicks(doc) {
    const input = doc.querySelector('.pagefind-ui__search-input');
    if (!input) return false;
    const ui = input.closest('.pagefind-ui') || input.parentElement;
    let list = ui.querySelector('.aftab-search-picks');
    if (!list) {
      const lang = doc.documentElement.lang === 'en' ? 'en' : 'fa';
      list = doc.createElement('nav');
      list.className = 'aftab-search-picks';
      list.setAttribute('aria-label', lang === 'en' ? 'Suggested pages' : 'صفحه\u200cهای پیشنهادی');
      for (const [label, href] of picks[lang]) {
        const a = doc.createElement('a');
        a.href = href;
        a.textContent = label;
        list.appendChild(a);
      }
      ui.appendChild(list);
    }
    list.hidden = input.value.trim() !== '';
    return true;
  }
  document.addEventListener('focusin', (e) => {
    const box = e.target;
    if (!box || !box.classList || !box.classList.contains('pagefind-ui__search-input')) return;
    if (typeof document.querySelector === 'function') showPicks(document);
  }, true);
  const afterPagefind = (fn) => { if (typeof setTimeout === 'function') setTimeout(fn, 0); else fn(); };
  document.addEventListener('click', (e) => {
    const t = e.target;
    if (!t || typeof t.closest !== 'function') return;
    // Pagefind clears the box in its own click handler and does not fire input, so the list is painted on the next turn.
    if (t.closest('.pagefind-ui__search-clear')) {
      afterPagefind(() => { if (typeof document.querySelector === 'function') showPicks(document); });
      return;
    }
    if (!(t.closest('button[data-open-modal]') || t.closest('site-search'))) return;
    let tries = 0;
    const paint = () => {
      if (showPicks(document) || ++tries > 20) return;
      if (typeof setTimeout === 'function') setTimeout(paint, 50);
    };
    paint();
  }, true);
  document.addEventListener('keydown', (e) => {
    if (e.key !== 'Escape') return;
    const box = e.target;
    if (!box || !box.classList || !box.classList.contains('pagefind-ui__search-input')) return;
    afterPagefind(() => { if (typeof document.querySelector === 'function') showPicks(document); });
  }, true);
}
