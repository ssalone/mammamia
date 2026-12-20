/* ============================================================
   Pizzeria Mamma Mia — POC front-end
   Renders the scraped data.json into the responsive page.
   ============================================================ */
'use strict';

const $ = sel => document.querySelector(sel);

/** Escape text before inserting into HTML. */
const esc = s => String(s ?? '')
  .replace(/&/g, '&')
  .replace(/</g, '<')
  .replace(/>/g, '>')
  .replace(/"/g, '"');

/* ------------------------------------------------------------ init */

async function main() {
  let data;
  try {
    data = await fetch('data.json').then(r => r.json());
  } catch (e) {
    console.error('data.json could not be loaded:', e);
    return;
  }
  // One broken render must never take down the whole page (or the
  // back-to-top button): each step is isolated and failures are logged.
  const safe = (name, fn) => {
    try { fn(data); }
    catch (e) { console.error(name + ' failed:', e); }
  };
  safe('renderRestaurant', renderRestaurant);
  safe('renderHero', renderHero);
  safe('renderHours', renderHours);
  safe('renderHomeSections', renderHomeSections);
  safe('renderAllergy', renderAllergy);   // first: builds CODE_LEGEND used by the menus
  safe('renderMenu', renderMenu);
  safe('renderWeekly', renderWeekly);
  safe('renderContact', renderContact);
  safe('renderImpressum', renderImpressum);
  safe('renderPrivacy', renderPrivacy);
  safe('renderFooter', renderFooter);
}

/* ------------------------------------------- floating back-to-top */

function initToTop() {
  const btn = $('#toTop');
  if (!btn) return;
  // half a viewport is enough on tall phones; pageYOffset covers
  // browsers that report scrollY oddly (e.g. Samsung Internet)
  const pos = () => window.pageYOffset || document.documentElement.scrollTop || 0;
  const toggle = () => { btn.hidden = !(pos() > window.innerHeight / 2); };
  window.addEventListener('scroll', toggle, { passive: true });
  toggle();
  btn.addEventListener('click', () => window.scrollTo({ top: 0, behavior: 'smooth' }));
}

/* ------------------------------------------------- restaurant info */

function renderRestaurant(data) {
  const r = data.restaurant;
  for (const id of ['callBtn', 'callBtn2', 'navCall']) {
    const el = document.getElementById(id);
    if (el && r.phoneHref) {
      el.href = r.phoneHref;
      el.hidden = false;
      el.textContent = id === 'navCall'
        ? `Telefon: ${r.phone}`
        : `Reservierung: ${r.phone}`;
    }
  }
  const map = document.getElementById('mapBtn');
  if (map && r.mapsUrl) { map.href = r.mapsUrl; map.hidden = false; }
}

/* ---------------------------------------------------------- hero */

function renderHero(data) {
  const slides = $('#heroSlides');
  if (data.home.banner.length) {
    slides.innerHTML = data.home.banner
      .map((src, i) =>
        `<img src="${esc(src)}" alt="Impression aus dem Lokal" class="${i === 0 ? 'visible' : ''}" loading="${i < 2 ? 'eager' : 'lazy'}" decoding="async">`)
      .join('');
    startSlideshow(slides, data.home.banner.length);
  }
  renderAbout(data);
}

/* Old sidebar texts: "Sie finden uns auch auf" (Facebook link) and the
   Venetien welcome paragraph - now shown on the start page. */
function renderAbout(data) {
  const about = data.home.about || [];
  const sec = $('#ueberuns');
  if (!about.length) { sec.hidden = true; return; }
  $('#aboutTitle').textContent = data.home.aboutTitle || 'Sie finden uns auch auf';
  const fb = data.restaurant.facebook;
  $('#aboutBody').innerHTML = about.map(l =>
    (fb && l.includes('facebook'))
      ? `<p><a href="${esc(fb)}" target="_blank" rel="noopener">${esc(l)}</a></p>`
      : `<p>${esc(l)}</p>`).join('');
  sec.hidden = false;
}

function startSlideshow(container, count) {
  if (count < 2) return;
  let idx = 0;
  setInterval(() => {
    const imgs = container.querySelectorAll('img');
    imgs[idx].classList.remove('visible');
    idx = (idx + 1) % count;
    imgs[idx].classList.add('visible');
  }, 5000);
}

/* ---------------------------------------------------------- hours */

function renderHours(data) {
  $('#hoursList').innerHTML =
    data.home.hours.map(l => `<li>${esc(l)}</li>`).join('');

  const photo = $('#hoursPhoto');
  if (data.home.photo) { photo.src = data.home.photo; photo.hidden = false; }
  // Click on the thumbnail opens the full-size image in the
  // lightbox overlay (click anywhere or Esc closes it again).
  const full = data.home.photoFull;
  const lb = $('#lightbox'), lbImg = $('#lightboxImg');
  if (data.home.photo && full) {
    photo.classList.add('zoomable');
    photo.alt = 'Bild aus dem Lokal (zum Vergr\u00f6\u00dfern anklicken)';
    photo.addEventListener('click', () => {
      lbImg.src = full;
      lb.hidden = false;
    });
    const close = () => { lb.hidden = true; lbImg.src = ''; };
    lb.addEventListener('click', close);
    document.addEventListener('keydown', e => { if (e.key === 'Escape') close(); });
  }
}

/* Every h2 section of the old root page, paragraph by paragraph in
   document order - adapts automatically when the owner rewords, adds
   or removes sections on the start page. The hours section renders
   without its own heading (the hours grid already carries it) and
   without its first paragraph (that is the hours list itself). */
function renderHomeSections(data) {
  const box = $('#homeSections');
  // plain-text URLs become links (the old pages carry e.g. the
  // Facebook address as text inside a paragraph)
  const linkify = t => esc(t).replace(/(https?:\/\/\S+)/g,
    u => `<a href="${u}" target="_blank" rel="noopener">${u}</a>`);
  box.innerHTML = (data.home.sections || []).map(sec => {
    const isHours = /gesch\u00e4ftszeiten/i.test(sec.title || '');
    const paras = (isHours ? sec.paras.slice(1) : sec.paras)
      .map(p => `<p>${p.map(l => linkify(l)).join('<br>')}</p>`)
      .join('');
    if (!paras) return '';
    return (sec.title && !isHours)
      ? `<section><h2>${esc(sec.title)}</h2>${paras}</section>`
      : paras;
  }).join('');
}

/* ------------------------------------------------------ menu pages */

const euro = p => `€&nbsp;${esc(p)}`;

function renderMenu(data) {
  const tabs = $('#menuTabs');
  const body = $('#menuBody');
  const cats = data.menus.main.categories;

  // "Speisekarte als PDF" download link (hidden when the mirror
  // did not include the pdf).
  const pdf = data.menus.menuPdf;
  if (pdf) {
    $('#menuPdfLink').href = pdf;
    $('#menuPdfHint').hidden = false;
  }

  // "Alle" shows every category one below the other; then one tab per category
  tabs.innerHTML =
    `<button role="tab" data-i="all" aria-selected="true">Alle</button>` +
    cats
      .map((c, i) => `<button role="tab" data-i="${i}" aria-selected="false">${esc(c.title)}</button>`)
      .join('');

  const show = sel => {
    tabs.querySelectorAll('button').forEach(b =>
      b.setAttribute('aria-selected', String(b.dataset.i === String(sel))));
    if (sel === 'all') {
      body.innerHTML = cats.map(categoryHtml).join('');
    } else {
      body.innerHTML = categoryHtml(cats[Number(sel)]);
    }
  };
  tabs.addEventListener('click', e => {
    const b = e.target.closest('button[data-i]');
    if (b) show(b.dataset.i);
  });
  show('all');
}

function renderWeekly(data) {
  $('#weeklyBody').innerHTML =
    data.menus.weekly.categories.map(categoryHtml).join('');
}

/* Legend lookup: code char -> {label, target anchor id} */
let CODE_LEGEND = {};

function codesHtml(codes) {
  if (!codes) return '';
  const badges = [...codes].map(ch => {
    const entry = CODE_LEGEND[ch];
    if (!entry) return esc(ch);
    return `<a class="code-badge" href="#code-${esc(entry.id)}" data-label="${esc(entry.label)}">${esc(ch)}</a>`;
  }).join('');
  return ` <span class="dish-codes">(${badges})</span>`;
}

function categoryHtml(cat) {
  const dishes = cat.dishes
    .map(d => {
      const sizes = d.prices.length > 1 ? ['klein', 'groß'] : [];
      const prices = d.prices
        .map((p, i) =>
          sizes.length
            ? `<span><span class="size">${esc(sizes[i])}&nbsp;</span>${euro(p)}</span>`
            : `<span>${euro(p)}</span>`)
        .join('');
      const codes = codesHtml(d.codes);
      return `<div class="dish">
        <div class="dish-head">
          <p class="dish-name">${esc(d.name)}${codes}</p>
          <p class="dish-prices">${prices}</p>
        </div>
        ${d.desc ? `<p class="dish-desc">${esc(d.desc)}</p>` : ''}
      </div>`;
    })
    .join('');
  const note = (cat.note && cat.note.length)
    ? `<div class="menu-note">${cat.note.map(esc).join('<br/>')}</div>`
    : '';
  const catCodes = codesHtml(cat.codes);
  return `<div class="menu-category"><h3>${esc(cat.title)}${catCodes}</h3>${dishes}${note}</div>`;
}

/* -------------------------------------------------------- allergy */

function renderAllergy(data) {
  // build lookup table for the dish code badges, with unique anchor ids
  CODE_LEGEND = {};
  const legend = (items, prefix) =>
    items.map(i => {
      const id = `${prefix}-${esc(i.key)}`;
      CODE_LEGEND[i.key] = { label: i.label, id };
      return `<dt id="code-${id}">${esc(i.key)}</dt><dd>${esc(i.label)}</dd>`;
    }).join('');
  $('#allergenList').innerHTML = legend(data.allergy.allergens, 'a');
  $('#additiveList').innerHTML = legend(data.allergy.additives, 'z');
}

/* -------------------------------------------------------- contact */

function renderContact(data) {
  const lines = data.contact;
  $('#contactLines').innerHTML =
    lines.map(l => `<p>${esc(l)}</p>`).join('');
}

function renderImpressum(data) {
  $('#impressumBody').innerHTML =
    data.impressum.map(l => `<p>${esc(l)}</p>`).join('');
}

function renderPrivacy(data) {
  const body = $('#privacyBody');
  if (!data.privacy || !data.privacy.length) {
    // Old mirrors may not contain the privacy page yet.
    body.closest('section').hidden = true;
    return;
  }
  body.innerHTML =
    data.privacy.map(l => `<p>${esc(l)}</p>`).join('');
}

/* -------------------------------------------------------- footer */

function renderFooter(data) {
  const fb = data.restaurant.facebook;
  if (fb) {
    $('#fbLine').innerHTML =
      `Sie finden uns auch auf <a href="${esc(fb)}" target="_blank" rel="noopener">Facebook</a> — seit 1978 kocht unsere Mamma für Sie.`;
  }
}

/* ------------------------------------------------- mobile nav menu */

function initNav() {
  const toggle = $('#navToggle');
  const nav = $('#mainNav');
  toggle.addEventListener('click', () => {
    const open = nav.classList.toggle('open');
    toggle.setAttribute('aria-expanded', String(open));
  });
  nav.addEventListener('click', e => {
    if (e.target.matches('a') && window.innerWidth < 1024) {
      nav.classList.remove('open');
      toggle.setAttribute('aria-expanded', 'false');
    }
  });
}

document.addEventListener('DOMContentLoaded', () => {
  // navigation and back-to-top work even if the data fetch fails
  initNav();
  initToTop();
  main();
});
