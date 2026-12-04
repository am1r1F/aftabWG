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
    if (text === box.value) return;
    const caret = canonical(box.value.slice(0, box.selectionStart ?? box.value.length)).length;
    box.value = text;
    box.setSelectionRange(caret, caret);
  }, true);
}
