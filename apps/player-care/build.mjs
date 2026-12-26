// Player-care static site generator and checker. No dependencies.
//
//   node apps/player-care/build.mjs              # render dist/
//   node apps/player-care/build.mjs --check      # rebuild to temp, verify, compare with dist/
//   node apps/player-care/build.mjs --out DIR    # render to DIR (tests use this)
//
// Product names/descriptions always come from notes/release/store-localizations.csv,
// so the support page matches the current catalog on every build.
import { copyFileSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, relative, sep } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import {
  COIN_GRANTS,
  CSV_LOCALES,
  DOCS_MOUNT,
  DOCS_PREFIX,
  GATE_LOCALES,
  HREFLANG,
  LINKS,
  LOCALES,
  PERMANENT_IDS,
  PRODUCT_ORDER,
  SITE_BASE,
  SUPPORT_EMAIL,
} from './content/shared.mjs';

const APP_DIR = dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = dirname(APP_DIR);
const CSV_PATH = join(REPO_ROOT, '..', 'notes', 'release', 'store-localizations.csv');
export const GATE_CSV_PATH = join(APP_DIR, '..', 'game', 'localization', 'gate_entry.csv');
const DIST_DIR = join(APP_DIR, 'dist');
// Pictures and the handwriting, made by the two programs in tools/ and copied as they are.
const ART_DIR = join(APP_DIR, 'art');
const ART_FILES = readdirSync(ART_DIR).filter((name) => !name.startsWith('.')).sort();

const CONTENT_MODULES = Object.fromEntries(
  LOCALES.map((locale) => [locale, `./content/${locale}.mjs`]),
);

export async function loadContent() {
  const content = {};
  for (const locale of LOCALES) {
    const module = await import(CONTENT_MODULES[locale]);
    content[locale] = module.CONTENT;
  }
  return content;
}

export function escapeHtml(value) {
  return String(value)
    .replace(/&/gu, '&amp;')
    .replace(/</gu, '&lt;')
    .replace(/>/gu, '&gt;')
    .replace(/"/gu, '&quot;');
}

// Minimal RFC-4180 reader: quoted cells, escaped quotes, embedded newlines.
export function parseCsv(text) {
  const rows = [];
  let row = [];
  let cell = '';
  let quoted = false;
  let i = 0;
  while (i < text.length) {
    const ch = text[i];
    if (quoted) {
      if (ch === '"') {
        if (text[i + 1] === '"') {
          cell += '"';
          i += 2;
        } else {
          quoted = false;
          i += 1;
        }
      } else {
        cell += ch;
        i += 1;
      }
    } else if (ch === '"') {
      quoted = true;
      i += 1;
    } else if (ch === ',') {
      row.push(cell);
      cell = '';
      i += 1;
    } else if (ch === '\n') {
      row.push(cell);
      cell = '';
      rows.push(row);
      row = [];
      i += 1;
    } else if (ch === '\r') {
      i += 1;
    } else {
      cell += ch;
      i += 1;
    }
  }
  if (cell !== '' || row.length > 0) {
    row.push(cell);
    rows.push(row);
  }
  return rows.filter((candidate) => candidate.length > 1 || candidate[0] !== '');
}

// Products per site locale from the live catalog. Both platforms must agree
// on name/description/type for the same product and locale.
export function loadProducts(csvText) {
  const rows = parseCsv(csvText);
  const header = rows[0];
  const byName = Object.fromEntries(header.map((name, index) => [name, index]));
  const records = rows.slice(1).map((cells) => Object.fromEntries(
    header.map((name, index) => [name, cells[index] ?? '']),
  ));
  const products = {};
  for (const locale of LOCALES) {
    products[locale] = PRODUCT_ORDER.map((productId) => {
      const matches = records.filter(
        (record) => record.record_type === 'iap'
          && record.product_id === productId
          && CSV_LOCALES[locale].includes(record.locale),
      );
      if (matches.length === 0) {
        throw new Error(`catalog has no ${locale} row for ${productId}`);
      }
      const first = matches[0];
      for (const match of matches) {
        for (const key of ['product_type', 'display_name', 'description']) {
          if (match[key] !== first[key]) {
            throw new Error(`catalog disagrees on ${productId} ${locale} ${key}`);
          }
        }
      }
      return {
        id: productId,
        type: first.product_type,
        name: first.display_name,
        desc: first.description,
      };
    });
  }
  return products;
}

// In-game Terms rows, in modal order. The site publishes these cells
// verbatim (escaped); the agreement itself is never edited here.
export const TERMS_TITLE_KEY = 'gate.terms.title';
export const TERMS_KEYS = [
  'gate.terms.p1',
  'gate.terms.p2',
  'gate.terms.p3',
  'gate.terms.p4',
  'gate.terms.p5',
  'gate.terms.p6',
  'gate.terms.p7',
  'gate.terms.p8',
];

export function loadTerms(csvText) {
  const rows = parseCsv(csvText);
  const header = rows[0];
  const byKey = new Map(rows.slice(1).map((cells) => [
    cells[0],
    Object.fromEntries(header.map((name, index) => [name, cells[index] ?? ''])),
  ]));
  const titleRow = byKey.get(TERMS_TITLE_KEY);
  if (titleRow === undefined) {
    throw new Error(`terms source is missing ${TERMS_TITLE_KEY}`);
  }
  const terms = {};
  for (const locale of LOCALES) {
    const column = GATE_LOCALES[locale];
    const title = titleRow[column];
    if (title === undefined || title === '') {
      throw new Error(`terms source is missing ${TERMS_TITLE_KEY} for ${locale}`);
    }
    const paragraphs = TERMS_KEYS.map((key) => {
      const row = byKey.get(key);
      if (row === undefined) {
        throw new Error(`terms source is missing ${key}`);
      }
      const cell = row[column];
      if (cell === undefined || cell === '') {
        throw new Error(`terms source is missing ${key} for ${locale}`);
      }
      return cell;
    });
    terms[locale] = { title, paragraphs };
  }
  return terms;
}

function grantText(content, product) {
  if (product.id.endsWith('.supporter')) return content.grantSupporter;
  if (product.id.endsWith('.lantern_colors')) return content.grantLantern;
  if (product.id.includes('.hero_')) return content.grantHero;
  return content.grantCoins(COIN_GRANTS[product.id]);
}

// Decoration only: the words beside a picture always say the same, so alt stays empty.
function art(name, size, extra = '') {
  return `<img src="/art/${name}.webp" alt="" width="${size}" height="${size}"${extra}>`;
}

const PRODUCT_ART = {
  supporter: 'second_light',
  hero_dancer: 'hero_dancer',
  hero_keeper: 'hero_keeper',
  hero_knight: 'hero_knight',
  hero_eclipse: 'hero_eclipse',
  hero_sage: 'hero_sage',
  lantern_colors: 'lantern_familiar',
  continue_coin: 'sharp_moon',
  continue_coin_5: 'pouch',
  continue_coin_10: 'chest',
};

export function productList(content, products) {
  const items = products.map((product) => {
    const permanent = PERMANENT_IDS.has(product.id);
    const type = permanent ? content.typePermanent : content.typeConsumable;
    return `<li>${art(PRODUCT_ART[product.id.split('.').pop()], 72, ' loading="lazy"')}<div><strong>${escapeHtml(product.name)}</strong> <span class="tag${permanent ? '' : ' tag-used'}">${escapeHtml(type)}</span><p>${escapeHtml(product.desc)}</p><p class="grant">${escapeHtml(grantText(content, product))}</p></div></li>`;
  }).join('\n');
  return `<ul class="goods" aria-label="${escapeHtml(content.tableCaption)}">
${items}
</ul>`;
}

function alternates(kind) {
  // kind: 'privacy' | 'support' | 'terms' | 'index'
  const links = LOCALES.map((locale) => {
    const path = kind === 'index' ? `/${locale}/` : `/${locale}/${kind}`;
    return `<link rel="alternate" hreflang="${HREFLANG[locale]}" href="${SITE_BASE}${path}">`;
  });
  const xDefault = kind === 'index' ? '/' : `/${kind}`;
  links.push(`<link rel="alternate" hreflang="x-default" href="${SITE_BASE}${xDefault}">`);
  return links.join('\n');
}

// Some Japanese words are too long for one line under a beacon or on a phone: say where they may break.
function breakable(label) {
  return escapeHtml(label).replace(/プライバシー|講座・|烽火を灯す(?=エ)/u, '$&<wbr>');
}

// The menu is the row of beacons on the ridge. The one of the open page burns.
function navBlock(content, locale, current) {
  // current: 'home' | 'privacy' | 'terms' | 'support' | null
  const base = locale === null ? '' : `/${locale}`;
  const beacon = `<span class="beacon" aria-hidden="true">${art('beacon_off', 64)}${art('beacon_on', 64, ' class="lit"')}</span>`;
  const item = (key, label, href) => {
    const currentAttr = key === current ? ' aria-current="page"' : '';
    return `<li><a href="${href}"${currentAttr}>${beacon}<span class="name">${breakable(label)}</span></a></li>`;
  };
  // The course/reference link stays origin-absolute: the docs mount lives at
  // the combined site root, outside every locale subtree.
  return `<nav class="ridge" aria-label="${escapeHtml(content.mainNavLabel)}"><ul>
${item('home', content.navHome, `${base}/`)}
${item('privacy', content.navPrivacy, `${base}/privacy`)}
${item('terms', content.navTerms, `${base}/terms`)}
${item('support', content.navSupport, `${base}/support`)}
${item('docs', content.navDocs, DOCS_MOUNT)}
</ul></nav>`;
}

function languageNav(content, locale, pagePath) {
  // pagePath: '' (index) | 'privacy' | 'terms' | 'support'; links to the same page.
  const items = LOCALES.map((target) => {
    const href = pagePath === '' ? `/${target}/` : `/${target}/${pagePath}`;
    const currentAttr = target === locale ? ' aria-current="page"' : '';
    return `<li><a href="${href}"${currentAttr} hreflang="${HREFLANG[target]}" lang="${HREFLANG[target]}">${escapeHtml(content.languageNames[target])}</a></li>`;
  }).join('\n');
  return `<nav class="lang-nav" aria-label="${escapeHtml(content.navLanguageLabel)}"><details><summary><span class="lang-label">${escapeHtml(content.navLanguageLabel)}</span> ${escapeHtml(content.languageNames[locale])}</summary><ul>
${items}
</ul></details></nav>`;
}

function footerBlock(content) {
  return `<footer><p>${escapeHtml(content.footerContact)}: <a href="mailto:${SUPPORT_EMAIL}">${SUPPORT_EMAIL}</a></p><p>${escapeHtml(content.footerRights)}</p></footer>`;
}

function sectionsHtml(sections, productsHtml) {
  return sections.map((section) => {
    const body = productsHtml === null
      ? section.html
      : section.html.replace('%%PRODUCT_TABLE%%', productsHtml);
    if (body.includes('%%PRODUCT_TABLE%%')) {
      throw new Error(`unresolved product list in section ${section.id}`);
    }
    return `<section aria-labelledby="${section.id}"><h2 id="${section.id}"><span class="num" aria-hidden="true">${escapeHtml(section.num)}</span><span>${escapeHtml(section.h)}</span></h2>
${body}</section>`;
  }).join('\n');
}

function termsSectionHtml(localeTerms) {
  // One section whose heading is the in-game modal title and whose eight
  // paragraphs are the CSV cells, escaped, in modal order. The page heading
  // already shows the title, so this one is only read aloud.
  const body = localeTerms.paragraphs
    .map((paragraph) => `<p>${escapeHtml(paragraph)}</p>`)
    .join('\n');
  return `<section aria-labelledby="terms"><h2 id="terms" class="heard">${escapeHtml(localeTerms.title)}</h2>
${body}</section>`;
}

const SUPPORT_ART = {
  contact: 'letter',
  products: 'pouch',
  restore: 'chest',
  guests: 'ghost',
  conflicts: 'swords',
  refunds: 'trophy',
  offline: 'shrine',
  privacy: 'book',
};

// Links to the sections of the page: a path beside the policy, or picture tiles for support.
function contentsNav(content, sections, tiles) {
  const items = sections.map((section) => (
    `<li><a href="#${section.id}">${tiles ? art(SUPPORT_ART[section.id], 56) : ''}<span>${escapeHtml(section.h)}</span></a></li>`
  )).join('\n');
  return `<nav class="${tiles ? 'tiles' : 'path'}" aria-label="${escapeHtml(content.contentsLabel)}"><p>${escapeHtml(content.contentsLabel)}</p><ul>
${items}
</ul></nav>`;
}

function pageShell({
  lang, kind, title, description, canonical, alternatesHtml, skipText,
  brandHref, brandName, brandSub, navHtml, langNavHtml, mainHtml, footerHtml,
}) {
  return `<!doctype html>
<html lang="${lang}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${escapeHtml(title)}</title>
<meta name="description" content="${escapeHtml(description)}">
<meta name="theme-color" content="#191733">
<meta property="og:title" content="${escapeHtml(title)}">
<meta property="og:description" content="${escapeHtml(description)}">
<meta property="og:image" content="${SITE_BASE}/art/icon.png">
<link rel="canonical" href="${canonical}">
${alternatesHtml}
<link rel="icon" href="/art/icon.png">
<link rel="stylesheet" href="/styles.css">
</head>
<body class="page-${kind}">
<a class="skip" href="#main">${escapeHtml(skipText)}</a>
<header class="site-head">
<div class="top">
<a class="brand" href="${brandHref}"><img src="/art/icon.png" alt="" width="44" height="44"><span><span class="brand-name">${escapeHtml(brandName)}</span><span class="brand-sub">${escapeHtml(brandSub)}</span></span></a>
${langNavHtml}
</div>
${navHtml}
</header>
<main id="main">
${mainHtml}
</main>
${footerHtml}
</body>
</html>
`;
}

// The page heading leaves out the name of the game, which stands right above it.
function shortTitle(title) {
  return title.split(' \u2014 ')[0];
}

const CARD_ART = { privacy: 'shrine', terms: 'book', support: 'letter' };

function cardList(content, base, kinds) {
  const labels = { privacy: content.navPrivacy, terms: content.navTerms, support: content.navSupport };
  const ledes = { privacy: content.privacyLede, terms: content.termsLede, support: content.supportLede };
  const items = kinds.map((kind) => (
    `<li><a href="${base}/${kind}">${art(CARD_ART[kind], 88)}<strong>${breakable(labels[kind])}</strong><span>${escapeHtml(ledes[kind])}</span></a></li>`
  )).join('\n');
  return `<ul class="cards">
${items}
</ul>`;
}

function articleMain(content, { kind, base, sections, terms, productsHtml }) {
  const title = content[`${kind}Title`];
  const note = kind === 'terms' ? content.termsNote : content.updated;
  const contents = kind === 'terms' ? '' : `${contentsNav(content, sections, kind === 'support')}\n`;
  const body = kind === 'terms' ? termsSectionHtml(terms) : sectionsHtml(sections, productsHtml);
  const others = ['privacy', 'terms', 'support'].filter((other) => other !== kind);
  return `<article class="paper paper-${kind}">
<div class="peek" aria-hidden="true">${art(`face_${kind}`, 200)}</div>
<div class="intro"><h1>${breakable(shortTitle(title))}</h1>
<p class="lede">${escapeHtml(content[`${kind}Lede`])}</p>
<p class="updated">${escapeHtml(note)}</p></div>
${contents}<div class="body">
${body}
<div class="seal" aria-hidden="true"><img src="/art/seal.svg" alt="" width="104" height="104" loading="lazy"></div>
</div>
</article>
${cardList(content, base, others)}`;
}

const FEATURE_ART = ['beacon_on', 'chest', 'sharp_moon'];
const HEROES = ['warden', 'dancer', 'keeper', 'knight', 'eclipse', 'sage'];

function homeMain(content, heading, linksHtml) {
  const features = content.homeFeatures.map((feature, index) => (
    `<li>${art(FEATURE_ART[index], 88)}<h2>${escapeHtml(feature.h)}</h2><p>${escapeHtml(feature.p)}</p></li>`
  )).join('\n');
  return `<div class="paper paper-home">
<div class="peek peek-row" aria-hidden="true">${HEROES.map((hero) => art(`hero_${hero}`, 132)).join('')}</div>
<div class="intro"><h1>${escapeHtml(heading)}</h1>
<p class="tagline">${breakable(content.homeTag)}</p>
<p class="lede">${escapeHtml(content.homeLede)}</p></div>
<ul class="features">
${features}
</ul>
<h2 class="help">${escapeHtml(content.homeHelp)}</h2>
${linksHtml}
<p class="contact">${content.homeContact}</p>
</div>`;
}

export async function renderPages() {
  const content = await loadContent();
  const csvText = readFileSync(CSV_PATH, 'utf8');
  const products = loadProducts(csvText);
  const terms = loadTerms(readFileSync(GATE_CSV_PATH, 'utf8'));
  const pages = new Map(); // clean route -> { file bodies per output path, lang }

  const emit = (cleanRoute, outputs, body) => {
    pages.set(cleanRoute, { outputs, body });
  };

  // Root chooser (English, x-default).
  {
    const en = content.en;
    const languages = LOCALES.map((locale) => {
      const strings = content[locale];
      return `<li lang="${HREFLANG[locale]}"><a class="language" href="/${locale}/">${escapeHtml(strings.languageNames[locale])}</a><span class="title">${escapeHtml(strings.gameName)}</span>
<a href="/${locale}/privacy">${escapeHtml(strings.navPrivacy)}</a>
<a href="/${locale}/terms">${escapeHtml(strings.navTerms)}</a>
<a href="/${locale}/support">${escapeHtml(strings.navSupport)}</a></li>`;
    }).join('\n');
    const main = homeMain(en, en.gameName, `<ul class="languages">\n${languages}\n</ul>`);
    const nav = navBlock(en, null, 'home');
    const lang = languageNav(en, 'en', '');
    emit('/', ['index.html'], pageShell({
      lang: 'en',
      kind: 'home',
      title: en.homeTitle,
      description: en.homeLede,
      canonical: `${SITE_BASE}/`,
      alternatesHtml: alternates('index'),
      skipText: en.skip,
      brandHref: '/',
      brandName: en.gameName,
      brandSub: en.homeName,
      navHtml: nav,
      langNavHtml: lang,
      mainHtml: main,
      footerHtml: footerBlock(en),
    }));
  }

  // x-default privacy/support/terms: full English bodies.
  for (const kind of ['privacy', 'support', 'terms']) {
    const en = content.en;
    const title = en[`${kind}Title`];
    const lede = en[`${kind}Lede`];
    const main = articleMain(en, {
      kind,
      base: '',
      sections: en[`${kind}Sections`],
      terms: terms.en,
      productsHtml: kind === 'support' ? productList(en, products.en) : null,
    });
    const nav = navBlock(en, null, kind);
    const lang = languageNav(en, 'en', kind);
    emit(`/${kind}`, [`${kind}.html`, `${kind}/index.html`], pageShell({
      lang: 'en',
      kind,
      title,
      description: lede,
      canonical: `${SITE_BASE}/${kind}`,
      alternatesHtml: alternates(kind),
      skipText: en.skip,
      brandHref: '/',
      brandName: en.gameName,
      brandSub: en.homeName,
      navHtml: nav,
      langNavHtml: lang,
      mainHtml: main,
      footerHtml: footerBlock(en),
    }));
  }

  // Locale indexes and the 15 localized pages.
  for (const locale of LOCALES) {
    const strings = content[locale];
    const indexMain = homeMain(strings, strings.gameName, cardList(strings, `/${locale}`, ['privacy', 'terms', 'support']));
    const indexNav = navBlock(strings, locale, 'home');
    const indexLang = languageNav(strings, locale, '');
    emit(`/${locale}/`, [`${locale}.html`, `${locale}/index.html`], pageShell({
      lang: strings.lang,
      kind: 'home',
      title: strings.homeTitle,
      description: strings.homeLede,
      canonical: `${SITE_BASE}/${locale}/`,
      alternatesHtml: alternates('index'),
      skipText: strings.skip,
      brandHref: `/${locale}/`,
      brandName: strings.gameName,
      brandSub: strings.homeName,
      navHtml: indexNav,
      langNavHtml: indexLang,
      mainHtml: indexMain,
      footerHtml: footerBlock(strings),
    }));

    for (const kind of ['privacy', 'support', 'terms']) {
      const title = strings[`${kind}Title`];
      const lede = strings[`${kind}Lede`];
      const main = articleMain(strings, {
        kind,
        base: `/${locale}`,
        sections: strings[`${kind}Sections`],
        terms: terms[locale],
        productsHtml: kind === 'support' ? productList(strings, products[locale]) : null,
      });
      const nav = navBlock(strings, locale, kind);
      const langNav = languageNav(strings, locale, kind);
      emit(`/${locale}/${kind}`, [`${locale}/${kind}.html`, `${locale}/${kind}/index.html`], pageShell({
        lang: strings.lang,
        kind,
        title,
        description: lede,
        canonical: `${SITE_BASE}/${locale}/${kind}`,
        alternatesHtml: alternates(kind),
        skipText: strings.skip,
        brandHref: `/${locale}/`,
        brandName: strings.gameName,
        brandSub: strings.homeName,
        navHtml: nav,
        langNavHtml: langNav,
        mainHtml: main,
        footerHtml: footerBlock(strings),
      }));
    }
  }

  // Not-found page (English, links every locale index).
  {
    const en = content.en;
    const links = LOCALES.map((locale) => (
      `<li lang="${HREFLANG[locale]}"><a class="language" href="/${locale}/">${escapeHtml(content[locale].languageNames[locale])}</a><span class="title">${escapeHtml(content[locale].gameName)}</span></li>`
    )).join('\n');
    const main = `<div class="paper paper-home">
<div class="peek" aria-hidden="true">${art('face_lost', 200)}</div>
<div class="intro"><h1>Page not found</h1>
<p class="lede">This address has no privacy, support, or terms page. Start from a language below.</p></div>
<ul class="languages">
${links}
</ul>
</div>`;
    emit('/404.html', ['404.html'], pageShell({
      lang: 'en',
      kind: 'home',
      title: 'Page not found — Moonlit Beacon',
      description: 'This address has no privacy, support, or terms page.',
      canonical: `${SITE_BASE}/404.html`,
      alternatesHtml: alternates('index'),
      skipText: en.skip,
      brandHref: '/',
      brandName: en.gameName,
      brandSub: en.homeName,
      navHtml: navBlock(en, null, null),
      langNavHtml: languageNav(en, 'en', ''),
      mainHtml: main,
      footerHtml: footerBlock(en),
    }));
  }

  return { pages, products, content, terms };
}

export function expectedOutputs(pages) {
  const outputs = ['styles.css', ...ART_FILES.map((name) => `art/${name}`)];
  for (const { outputs: pageOutputs } of pages.values()) {
    outputs.push(...pageOutputs);
  }
  return outputs.sort();
}

export async function build(outDir) {
  const { pages } = await renderPages();
  rmSync(outDir, { recursive: true, force: true });
  mkdirSync(outDir, { recursive: true });
  for (const { outputs, body } of pages.values()) {
    for (const output of outputs) {
      const target = join(outDir, output);
      mkdirSync(dirname(target), { recursive: true });
      writeFileSync(target, body, 'utf8');
    }
  }
  const css = readFileSync(join(APP_DIR, 'styles.css'), 'utf8');
  writeFileSync(join(outDir, 'styles.css'), css, 'utf8');
  mkdirSync(join(outDir, 'art'), { recursive: true });
  for (const name of ART_FILES) copyFileSync(join(ART_DIR, name), join(outDir, 'art', name));
  return pages;
}

// ---------------------------------------------------------------------------
// Checks. checkBuilt() throws one Error listing every problem found.
// ---------------------------------------------------------------------------

// The banned lesson term is spelled with a join so this file does not match
// its own needle (same split-needle trick as check-hygiene.mjs AUTHOR_HOME).
const BANNED_TERM = new RegExp(`\\bphas${'e'}\\b`, 'i');

// The day counts the policy may name, because something keeps them: the analytics server's own
// deletion date, read from its code, and the return checks of the game.
const RETENTION_DAYS = /RETENTION_DAYS = (\d+);/.exec(
  readFileSync(new URL('../../services/analytics/convex/contract.ts', import.meta.url), 'utf8'),
)[1];
const KEPT_DAYS = [`deleted after ${RETENTION_DAYS} days`, 'came back 1, 7 or 30 days later'];

const FORBIDDEN = [
  [BANNED_TERM, 'banned lesson term'],
  [/no accounts?/i, 'stale no-account framing'],
  [/global (board|ladder)/i, 'stale global board/ladder framing'],
  [/\bdisabl\w*\b/i, 'stale disabled-service framing'],
  [/all [^<>{}]{0,30}non-?consumable/i, 'stale all-nonconsumable framing'],
  [/three permanent items/i, 'stale three-item framing'],
  [/\b3 permanent items/i, 'stale three-item framing'],
  [/bundle/i, 'legacy bundle reference'],
  [/hero_bundle/i, 'legacy bundle SKU'],
  [/audit item/i, 'internal audit note published as player copy'],
  [/device proof/i, 'internal audit note published as player copy'],
  [/proof is pending/i, 'internal audit note published as player copy'],
  [/pending evidence/i, 'internal audit note published as player copy'],
  [/\b\d+\s*-?\s*days?\b/i, 'invented day-count deadline'],
  [/all identifiers/i, 'blanket identifier claim'],
  [/every identifier/i, 'blanket identifier claim'],
  [/never leaves your (device|phone)/i, 'false on-device-only claim'],
  [/we (never|do not) collect/i, 'false no-collection claim'],
  [/TODO|FIXME/i, 'unfinished marker'],
  [/lorem ipsum/i, 'placeholder text'],
  [/placeholder/i, 'placeholder text'],
  [/\{locale\}/, 'unsubstituted locale template'],
  [/<script/i, 'embedded script'],
  [/<form/i, 'embedded form'],
  [/javascript:/i, 'script URL'],
  [/ on[a-z]+=("|')/i, 'inline event handler'],
  [/http:\/\//i, 'insecure link'],
  [/\.chatgpt\.site/i, 'old support site reference'],
  [/web\.app/i, 'default Firebase site URL in player copy'],
  [/moonlitbeacon-778ee/i, 'Firebase project identifier in player copy'],
];

const PRIVACY_COMMON = [
  'MB-',
  'Google',
  'Apple',
  'Firebase',
  'IAPKit',
  SUPPORT_EMAIL,
  '5.1.0',
  LINKS.iapkitDocs,
  LINKS.iapkitPrivacy,
  LINKS.convexPrivacy,
  LINKS.mixpanelPrivacy,
  LINKS.firebasePrivacy,
  LINKS.googlePrivacy,
  LINKS.applePrivacy,
  'Mixpanel',
  'Convex',
  RETENTION_DAYS,
];

const PRIVACY_LOCALE = {
  en: ['Hall', 'delet', 'anonymous', 'not offered', 'no configured automatic expiry', 'SDK', 'forwarded to the purchase-verification processor', 'excludes the purchase token, transaction ID, and IP', 'minimum order detail', 'outside your country'],
  ko: ['전당', '삭제', '익명', '제공하지 않습니다', '자동으로 지워지는 기한', 'SDK', '구매 검증 처리 업체', '구매 토큰, 거래 ID, IP가 들어가지 않습니다', '최소한의 주문 정보', '거주 국가 밖'],
  ja: ['殿堂', '削除', '匿名', '提供しません', '自動で消える期限', 'SDK', '購入確認サービスへ渡', '購入トークン、取引ID、IPは入りません', '最小限の注文情報', '国の外'],
  'zh-Hans': ['殿堂', '删除', '匿名', '不提供', '自动到期', 'SDK', '购买验证处理方', '不含购买令牌', '最少订单信息', '国家之外'],
  'zh-Hant': ['殿堂', '刪除', '匿名', '不提供', '自動到期', 'SDK', '購買驗證處理方', '不含購買權杖', '最少訂單資訊', '國家之外'],
};

const SUPPORT_COMMON = [
  SUPPORT_EMAIL,
  LINKS.appleRefund,
  LINKS.googleRefund,
  LINKS.issues,
];

const SUPPORT_LOCALE = {
  en: ['Restore purchases', 'Hall', '1, 5, or 10', 'stay with your store account'],
  ko: ['구매 복원', '전당', '1개·5개·10개', '스토어 계정에 남아'],
  ja: ['購入の復元', '殿堂', '1枚・5枚・10枚', 'ストアのアカウントに残り'],
  'zh-Hans': ['恢复购买', '殿堂', '1、5、10', '归属商店账号'],
  'zh-Hant': ['恢復購買', '殿堂', '1、5、10', '歸屬商店帳號'],
};

const OUTBOUND_ALLOWLIST = new Set(Object.values(LINKS));

const BALANCED_TAGS = ['html', 'head', 'body', 'header', 'main', 'footer', 'nav', 'table', 'ul'];

function routeLang(cleanRoute) {
  if (cleanRoute === '/' || cleanRoute === '/privacy' || cleanRoute === '/support' || cleanRoute === '/terms') return 'en';
  if (cleanRoute === '/404.html') return 'en';
  const segment = cleanRoute.split('/')[1];
  return LOCALES.includes(segment) ? segment : null;
}

function resolveLocalLink(fromFile, href) {
  // Returns the dist-relative target path, or null for non-file links.
  if (href.startsWith('#') || href === '') return null;
  const path = href.split('#')[0].split('?')[0];
  if (path === '') return null;
  let target;
  if (path.startsWith('/')) {
    target = path.slice(1);
  } else {
    const fromDir = dirname(fromFile);
    target = fromDir === '.' ? path : `${fromDir}/${path}`;
  }
  const parts = [];
  for (const segment of target.split('/')) {
    if (segment === '' || segment === '.') continue;
    if (segment === '..') {
      if (parts.length === 0) return null;
      parts.pop();
    } else {
      parts.push(segment);
    }
  }
  const normalized = parts.join('/');
  if (normalized === '') return 'index.html';
  if (normalized.endsWith('/')) return `${normalized}index.html`;
  if (normalized.includes('.')) return normalized;
  return `${normalized}.html`;
}

export function isDocsMountTarget(target) {
  // The docs mount ships only in the combined hosting output, where the
  // hosting checker resolves it against the real docs build. Narrow to this
  // one prefix: nothing else skips local resolution here.
  const mountRoot = `${DOCS_PREFIX.slice(0, -1)}.html`;
  return target === mountRoot || target.startsWith(DOCS_PREFIX);
}

export async function checkBuilt(outDir) {
  const problems = [];
  const { pages, products, content, terms } = await renderPages();

  const expected = new Set(expectedOutputs(pages));

  // 1. Every expected file exists; nothing unexpected sits beside them.
  const actualFiles = [];
  const collect = (dir) => {
    for (const entry of readdirSync(dir)) {
      const full = join(dir, entry);
      if (statSync(full).isDirectory()) collect(full);
      else actualFiles.push(relative(outDir, full).split(sep).join('/'));
    }
  };
  collect(outDir);
  const actual = new Set(actualFiles);
  for (const file of [...expected].sort()) {
    if (!actual.has(file)) problems.push(`missing route file: ${file}`);
  }
  for (const file of [...actual].sort()) {
    if (!expected.has(file)) problems.push(`unexpected file in output: ${file}`);
  }

  // 2. Dual-layout routes are byte-identical.
  for (const [cleanRoute, { outputs, body }] of pages) {
    if (outputs.length < 2) continue;
    const bodies = outputs.map((output) => {
      const full = join(outDir, output);
      return existsSync(full) ? readFileSync(full, 'utf8') : null;
    });
    for (let index = 1; index < bodies.length; index += 1) {
      if (bodies[index] !== bodies[0]) {
        problems.push(`dual layout differs: ${outputs[0]} vs ${outputs[index]} (${cleanRoute})`);
      }
    }
    if (bodies[0] !== null && bodies[0] !== body) {
      problems.push(`stale output: ${outputs[0]} does not match a fresh render`);
    }
  }
  // Single-output routes must also match a fresh render.
  for (const [cleanRoute, { outputs, body }] of pages) {
    if (outputs.length !== 1) continue;
    const full = join(outDir, outputs[0]);
    if (existsSync(full) && readFileSync(full, 'utf8') !== body) {
      problems.push(`stale output: ${outputs[0]} does not match a fresh render (${cleanRoute})`);
    }
  }

  // 3. Per-page structure, forbidden patterns, required content, links.
  const htmlFiles = actualFiles.filter((file) => file.endsWith('.html')).sort();
  for (const file of htmlFiles) {
    const where = `${file}`;
    const text = readFileSync(join(outDir, file), 'utf8');
    const cleanRoute = [...pages].find(([, value]) => value.outputs.includes(file))?.[0] ?? file;
    const expectedLang = routeLang(cleanRoute);
    if (!text.startsWith('<!doctype html>')) {
      problems.push(`${where}: missing doctype`);
    }
    if (expectedLang !== null && !text.includes(`<html lang="${expectedLang}">`)) {
      problems.push(`${where}: expected <html lang="${expectedLang}">`);
    }
    if (!text.includes('<meta name="viewport" content="width=device-width, initial-scale=1">')) {
      problems.push(`${where}: missing viewport meta`);
    }
    if (!/<title>[^<]+<\/title>/u.test(text)) {
      problems.push(`${where}: missing title`);
    }
    if (!text.includes('class="skip"')) {
      problems.push(`${where}: missing skip link`);
    }
    if (!text.includes(`<link rel="canonical" href="${SITE_BASE}`)) {
      problems.push(`${where}: missing canonical URL`);
    }
    for (const tag of BALANCED_TAGS) {
      const opens = (text.match(new RegExp(`<${tag}(\\s|>)`, 'gu')) ?? []).length;
      const closes = (text.match(new RegExp(`</${tag}>`, 'gu')) ?? []).length;
      if (opens !== closes || (tag === 'main' && opens !== 1)) {
        problems.push(`${where}: <${tag}> opens ${opens}, closes ${closes}`);
      }
    }
    const claims = KEPT_DAYS.reduce((rest, kept) => rest.replaceAll(kept, ''), text);
    for (const [pattern, label] of FORBIDDEN) {
      if (pattern.test(claims)) problems.push(`${where}: ${label}`);
    }

    const strings = LOCALES.includes(expectedLang) ? content[expectedLang] : content.en;
    if (/\/terms(\.html|\/index\.html)$/u.test(`/${file}`)) {
      const localeTerms = terms[strings.lang];
      let lastIndex = -1;
      for (const [position, paragraph] of localeTerms.paragraphs.entries()) {
        const needle = escapeHtml(paragraph);
        const at = text.indexOf(needle);
        if (at === -1) {
          problems.push(`${where}: terms page lacks paragraph ${position + 1}`);
        } else if (at < lastIndex) {
          problems.push(`${where}: terms paragraphs out of order at ${position + 1}`);
        } else {
          lastIndex = at;
        }
      }
      const sectionStart = text.indexOf('<section aria-labelledby="terms">');
      const sectionEnd = sectionStart === -1 ? -1 : text.indexOf('</section>', sectionStart);
      if (sectionStart === -1 || sectionEnd === -1) {
        problems.push(`${where}: terms section missing`);
      } else {
        const count = (text.slice(sectionStart, sectionEnd).match(/<p>/gu) ?? []).length;
        if (count !== localeTerms.paragraphs.length) {
          problems.push(`${where}: expected ${localeTerms.paragraphs.length} terms paragraphs, found ${count}`);
        }
      }
    }
    if (/\/privacy(\.html|\/index\.html)$/u.test(`/${file}`)) {
      for (const token of [...PRIVACY_COMMON, ...PRIVACY_LOCALE[strings.lang]]) {
        if (!text.includes(token)) problems.push(`${where}: privacy page lacks "${token}"`);
      }
    }
    if (/support(\.html|\/index\.html)$/u.test(file)) {
      for (const token of [...SUPPORT_COMMON, ...SUPPORT_LOCALE[strings.lang]]) {
        if (!text.includes(token)) problems.push(`${where}: support page lacks "${token}"`);
      }
      for (const product of products[strings.lang]) {
        if (!text.includes(product.name)) {
          problems.push(`${where}: support page lacks product "${product.name}"`);
        }
        if (!text.includes(product.desc)) {
          problems.push(`${where}: support page lacks description for "${product.name}"`);
        }
      }
      for (const count of [1, 5, 10]) {
        const grant = strings.grantCoins(count);
        if (!text.includes(grant)) problems.push(`${where}: support page lacks coin grant "${grant}"`);
      }
      const permanentCount = (text.match(new RegExp(strings.typePermanent.replace(/[.*+?^${}()|[\]\\]/gu, '\\$&'), 'gu')) ?? []).length;
      if (permanentCount < 7) {
        problems.push(`${where}: expected 7 permanent rows, found ${permanentCount}`);
      }
    }

    // Links: local targets must resolve; outbound must be allowlisted.
    for (const match of text.matchAll(/(?:href|src)="([^"]+)"/gu)) {
      const href = match[1];
      if (href.startsWith('#')) continue;
      if (href.startsWith('mailto:')) {
        if (href !== `mailto:${SUPPORT_EMAIL}`) {
          problems.push(`${where}: unexpected mailto ${href}`);
        }
        continue;
      }
      if (href.startsWith(SITE_BASE)) {
        const target = resolveLocalLink(file, href.slice(SITE_BASE.length) || '/');
        if (target !== null && isDocsMountTarget(target)) continue;
        if (target === null || !existsSync(join(outDir, target))) {
          problems.push(`${where}: same-origin link target missing: ${href}`);
        }
        continue;
      }
      if (href.startsWith('https://')) {
        if (!OUTBOUND_ALLOWLIST.has(href)) {
          problems.push(`${where}: outbound link not allowlisted: ${href}`);
        }
        continue;
      }
      const target = resolveLocalLink(file, href);
      if (target !== null && isDocsMountTarget(target)) continue;
      if (target === null) {
        problems.push(`${where}: link escapes output: ${href}`);
      } else if (!existsSync(join(outDir, target))) {
        problems.push(`${where}: local link target missing: ${href} -> ${target}`);
      }
    }
  }

  // 4. Hosting configuration stays narrow and scoped.
  const hostingPath = join(APP_DIR, 'firebase.json');
  const firebasercPath = join(APP_DIR, '.firebaserc');
  if (!existsSync(hostingPath) || !existsSync(firebasercPath)) {
    problems.push('firebase.json or .firebaserc is missing');
  } else {
    let hosting;
    let rc;
    try {
      hosting = JSON.parse(readFileSync(hostingPath, 'utf8'));
      rc = JSON.parse(readFileSync(firebasercPath, 'utf8'));
    } catch {
      problems.push('firebase.json or .firebaserc is not valid JSON');
      hosting = null;
    }
    if (hosting !== null) {
      const topKeys = Object.keys(hosting);
      if (topKeys.length !== 1 || topKeys[0] !== 'hosting') {
        problems.push(`firebase.json must be hosting-only, found keys: ${topKeys.join(',')}`);
      }
      const config = hosting.hosting ?? {};
      if (config.site !== 'moonlitbeacon-778ee') {
        problems.push('firebase.json hosting.site must be moonlitbeacon-778ee');
      }
      if (config.public !== 'dist') {
        problems.push('firebase.json hosting.public must be dist');
      }
      if (config.cleanUrls !== true) {
        problems.push('firebase.json hosting.cleanUrls must be true');
      }
      for (const key of Object.keys(config)) {
        if (!['site', 'public', 'ignore', 'cleanUrls', 'trailingSlash'].includes(key)) {
          problems.push(`firebase.json hosting key not allowed: ${key}`);
        }
      }
      if (rc?.projects?.default !== 'moonlitbeacon-778ee') {
        problems.push('.firebaserc default project must be moonlitbeacon-778ee');
      }
    }
  }

  if (problems.length > 0) {
    throw new Error(`player-care check failed — ${problems.length} problem(s):\n${problems.map((problem) => `  ${problem}`).join('\n')}`);
  }
  return { files: actualFiles.length, pages: pages.size };
}

export function compareTrees(freshDir, distDir, expected) {
  const mismatches = [];
  for (const file of expected) {
    const fresh = readFileSync(join(freshDir, file));
    const distPath = join(distDir, file);
    if (!existsSync(distPath)) {
      mismatches.push(`missing in dist: ${file}`);
    } else if (!readFileSync(distPath).equals(fresh)) {
      mismatches.push(`bytes differ: ${file}`);
    }
  }
  return mismatches;
}

async function main(args) {
  if (args.includes('--check')) {
    const fresh = mkdtempSync(join(tmpdir(), 'player-care-'));
    try {
      const pages = await build(fresh);
      await checkBuilt(fresh);
      const mismatches = compareTrees(fresh, DIST_DIR, expectedOutputs(pages));
      if (mismatches.length > 0) {
        throw new Error(`dist/ is stale — rebuild with pnpm player-care:build:\n${mismatches.map((line) => `  ${line}`).join('\n')}`);
      }
      await checkBuilt(DIST_DIR);
      process.stdout.write(`player-care check ok — ${expectedOutputs(pages).length} files, 15 localized pages\n`);
    } finally {
      rmSync(fresh, { recursive: true, force: true });
    }
    return;
  }
  const outIndex = args.indexOf('--out');
  const outDir = outIndex >= 0 ? args[outIndex + 1] : DIST_DIR;
  if (outIndex >= 0 && !outDir) throw new Error('--out needs a directory');
  const pages = await build(outDir);
  process.stdout.write(`player-care build ok — ${expectedOutputs(pages).length} files -> ${relative(REPO_ROOT, outDir) || outDir}\n`);
}

const invokedAsScript = process.argv[1] !== undefined
  && pathToFileURL(process.argv[1]).href === import.meta.url;

if (invokedAsScript) {
  main(process.argv.slice(2)).catch((error) => {
    process.stderr.write(`${error instanceof Error ? error.message : String(error)}\n`);
    process.exitCode = 1;
  });
}

