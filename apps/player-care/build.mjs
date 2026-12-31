// Player-care static site generator and checker. No dependencies.
//
//   node apps/player-care/build.mjs              # render dist/
//   node apps/player-care/build.mjs --check      # rebuild to temp, verify, compare with dist/
//   node apps/player-care/build.mjs --out DIR    # render to DIR (tests use this)
//
// The version in the footer is the one in the game's project.godot, so nobody has to keep it up to date.
import { copyFileSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, relative, sep } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import {
  APP_STORE_ID,
  GATE_LOCALES,
  HREFLANG,
  LINKS,
  LOCALES,
  SITE_BASE,
  STORES,
  SUPPORT_EMAIL,
  TRAILERS,
} from './content/shared.mjs';

const APP_DIR = dirname(fileURLToPath(import.meta.url));
export const GATE_CSV_PATH = join(APP_DIR, '..', 'game', 'localization', 'gate_entry.csv');
export const GAME_VERSION = /^config\/version="([^"]+)"$/mu.exec(
  readFileSync(join(APP_DIR, '..', 'game', 'project.godot'), 'utf8'),
)[1];
const DIST_DIR = join(APP_DIR, 'dist');
// Pictures and the handwriting, made by the two programs in tools/ and copied as they are.
const ART_DIR = join(APP_DIR, 'art');
const ART_FILES = readdirSync(ART_DIR).filter((name) => !name.startsWith('.')).sort();

// The two programs of the site: one sends a visitor to the pages in the language of the browser, the other
// starts the trailer. Everything can be read and reached without them.
const SCRIPTS = ['language.js', 'trailer.js'];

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

// Names of the heroes and the places as the game writes them, so the two never differ.
const GAME_CSV_PATH = join(APP_DIR, '..', 'game', 'localization', 'moonlit.csv');
const HEROES = ['warden', 'dancer', 'keeper', 'knight', 'eclipse', 'sage'];
const PLACES = ['forest', 'field', 'camp', 'frost', 'marsh', 'ruins'];

export function loadNames(csvText) {
  const [header, ...rows] = parseCsv(csvText);
  const byKey = new Map(rows.map((cells) => [cells[0], cells]));
  const cell = (key, locale) => {
    const value = byKey.get(key)?.[header.indexOf(GATE_LOCALES[locale])];
    if (!value) throw new Error(`the game has no ${key} for ${locale}`);
    return value;
  };
  return Object.fromEntries(LOCALES.map((locale) => [locale, {
    heroes: HEROES.map((hero) => cell(`HERO_${hero.toUpperCase()}_NAME`, locale)),
    places: PLACES.map((place) => cell(`WORLD_${place.toUpperCase()}`, locale)),
  }]));
}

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

// Decoration only: the words beside a picture always say the same, so alt stays empty.
function art(name, size, extra = '') {
  return `<img src="/art/${name}.webp" alt="" width="${size}" height="${size}"${extra}>`;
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
  return escapeHtml(label).replace(/プライバシー|攻撃は自動。/u, '$&<wbr>');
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
  return `<nav class="ridge" aria-label="${escapeHtml(content.mainNavLabel)}"><ul>
${item('home', content.navHome, `${base}/`)}
${item('privacy', content.navPrivacy, `${base}/privacy`)}
${item('terms', content.navTerms, `${base}/terms`)}
${item('support', content.navSupport, `${base}/support`)}
</ul></nav>`;
}

// The language comes from the browser. These quiet links are for whoever wants another one, and for search engines.
function footerBlock(content, locale, kind) {
  // kind: '' (start page) | 'privacy' | 'terms' | 'support'; a language leads to the same page.
  const base = locale === null ? '' : `/${locale}`;
  const pages = kind === ''
    ? `<ul class="foot-pages">
<li><a href="${base}/privacy">${escapeHtml(content.navPrivacy)}</a></li>
<li><a href="${base}/terms">${escapeHtml(content.navTerms)}</a></li>
<li><a href="${base}/support">${escapeHtml(content.navSupport)}</a></li>
</ul>
`
    : '';
  const languages = LOCALES.map((target) => {
    const currentAttr = target === content.lang ? ' aria-current="true"' : '';
    return `<li><a href="/${target}/${kind}"${currentAttr} hreflang="${HREFLANG[target]}" lang="${HREFLANG[target]}">${escapeHtml(content.languageNames[target])}</a></li>`;
  }).join('\n');
  return `<footer>
${pages}<ul class="foot-languages" aria-label="${escapeHtml(content.navLanguageLabel)}">
${languages}
</ul>
<p>${escapeHtml(content.footerContact)}: <a href="mailto:${SUPPORT_EMAIL}">${SUPPORT_EMAIL}</a></p><p>${escapeHtml(content.footerRights)}, v${escapeHtml(GAME_VERSION)}</p></footer>`;
}

// A policy numbers its parts; support puts a picture in front of each instead.
function sectionsHtml(sections, pictures = null) {
  return sections.map((section) => {
    const mark = pictures === null
      ? `<span class="num" aria-hidden="true">${escapeHtml(section.num)}</span>`
      : art(pictures[section.id], 56);
    return `<section aria-labelledby="${section.id}"><h2 id="${section.id}">${mark}<span>${escapeHtml(section.h)}</span></h2>
${section.html}</section>`;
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
  restore: 'chest',
  saves: 'ghost',
  refunds: 'pouch',
  offline: 'shrine',
};

// Links to the parts of the policy, as a path beside it.
function contentsNav(content, sections) {
  const items = sections.map((section) => (
    `<li><a href="#${section.id}"><span>${escapeHtml(section.h)}</span></a></li>`
  )).join('\n');
  return `<nav class="path" aria-label="${escapeHtml(content.contentsLabel)}"><p>${escapeHtml(content.contentsLabel)}</p><ul>
${items}
</ul></nav>`;
}

function pageShell({
  lang, kind, title, description, canonical, alternatesHtml, skipText, headHtml, mainHtml, footerHtml, choosesLanguage = false,
}) {
  const home = kind === 'home';
  return `<!doctype html>
<html lang="${lang}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${escapeHtml(title)}</title>
<meta name="description" content="${escapeHtml(description)}">
<meta name="theme-color" content="#191733">
<meta property="og:type" content="website">
<meta property="og:title" content="${escapeHtml(title)}">
<meta property="og:description" content="${escapeHtml(description)}">
<meta property="og:url" content="${canonical}">
<meta property="og:image" content="${SITE_BASE}/art/share.jpg">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta name="twitter:card" content="summary_large_image">
${home ? `<meta name="apple-itunes-app" content="app-id=${APP_STORE_ID}">\n` : ''}<link rel="canonical" href="${canonical}">
${alternatesHtml}
<link rel="icon" href="/art/icon.png">
${choosesLanguage ? '<script src="/language.js"></script>\n' : ''}<link rel="stylesheet" href="/styles.css">
${home ? '<script src="/trailer.js" defer></script>\n' : ''}</head>
<body class="page-${kind}">
<a class="skip" href="#main">${escapeHtml(skipText)}</a>
${headHtml}
<main id="main">
${mainHtml}
</main>
${footerHtml}
</body>
</html>
`;
}

// The night with the row of beacons, over every page but the start page.
function siteHead(content, locale, current) {
  return `<header class="site-head">
<div class="top">
<a class="brand" href="${locale === null ? '' : `/${locale}`}/"><img src="/art/icon.png" alt="" width="44" height="44"><span><span class="brand-name">${escapeHtml(content.gameName)}</span><span class="brand-sub">${escapeHtml(content.homeName)}</span></span></a>
</div>
${navBlock(content, locale, current)}
</header>`;
}

// The page heading leaves out the name of the game, which stands right above it.
function shortTitle(title) {
  return title.split(' \u2014 ')[0];
}

function articleMain(content, { kind, sections, terms }) {
  const contents = kind === 'privacy' ? `${contentsNav(content, sections)}\n` : '';
  const body = kind === 'terms'
    ? termsSectionHtml(terms)
    : sectionsHtml(sections, kind === 'support' ? SUPPORT_ART : null);
  return `<article class="paper paper-${kind}">
<div class="peek" aria-hidden="true">${art(`face_${kind}`, 200)}</div>
<div class="intro"><h1>${breakable(shortTitle(content[`${kind}Title`]))}</h1></div>
${contents}<div class="body">
${body}
<div class="seal" aria-hidden="true"><img src="/art/seal.svg" alt="" width="104" height="104" loading="lazy"></div>
</div>
</article>`;
}

// The stores' own badges, untouched: Apple's from its marketing tools, Google's from its badge page.
const BADGES = {
  apple: { file: 'svg', height: 40, width: { en: 120, ko: 130, ja: 109, 'zh-Hans': 109, 'zh-Hant': 109 } },
  google: { file: 'png', height: 250, width: { en: 646 } },
};

function storeLinks(content) {
  return `<ul class="stores">
${Object.keys(BADGES).map((store) => {
    const { file, height, width } = BADGES[store];
    return `<li class="${store}"><a href="${escapeHtml(STORES[store])}"><img src="/art/badge_${store}_${content.lang}.${file}" alt="${escapeHtml(content.homeStores[store])}" width="${width[content.lang] ?? width.en}" height="${height}"></a></li>`;
  }).join('\n')}
</ul>`;
}

function homeHead(content) {
  const video = TRAILERS[content.lang];
  return `<header class="title">
<section class="trailer" aria-label="${escapeHtml(content.homeTrailer.h)}">
<div class="screen"><h1>${escapeHtml(content.gameName)}</h1>
<a href="https://www.youtube.com/watch?v=${video}" data-trailer="${video}"><img src="/art/trailer.webp" alt="" width="1280" height="720" fetchpriority="high"><span class="play"><span class="label">${escapeHtml(content.homeTrailer.play)}</span><span class="note">${escapeHtml(content.homeTrailer.note)}</span></span></a>
<button class="sound" type="button" hidden>${escapeHtml(content.homeTrailer.sound)}</button></div></section>
${storeLinks(content)}
<div class="title-words"><p class="tagline">${breakable(content.homeTag)}</p>
<p class="free">${escapeHtml(content.homeFree)}</p></div>
<picture><source media="(max-width: 40rem)" srcset="/art/title_tall.webp" width="960" height="1011"><img src="/art/title_wide.webp" alt="" width="2240" height="1280"></picture>
</header>`;
}

const ROW_ART = ['row_dodge', 'row_beacon', 'row_blades'];
const VILLAGERS = ['sol', 'postman', 'oki', 'boatman', 'ricecake'];

function homeMain(content, names) {
  const lazy = ' loading="lazy"';
  const rows = content.homeRows.map((row, index) => {
    const picture = index < ROW_ART.length
      ? `<div class="photo"><img src="/art/${ROW_ART[index]}.webp" alt="" width="1100" height="674"${lazy}></div>`
      : `<div class="villagers" aria-hidden="true">${VILLAGERS.map((who) => art(`face_${who}`, 200, lazy)).join('')}</div>`;
    return `<li>${picture}<div class="words"><h2>${escapeHtml(row.h)}</h2><p>${escapeHtml(row.p)}</p></div></li>`;
  }).join('\n');
  const heroes = HEROES.map((hero, index) => `<li>${art(`hero_${hero}`, 160, lazy)}<span>${escapeHtml(names.heroes[index])}</span></li>`).join('\n');
  const places = PLACES.map((place, index) => (
    `<li><img src="/art/place_${place}.webp" alt="" width="720" height="445"${lazy}><span>${escapeHtml(names.places[index])}</span></li>`
  )).join('\n');
  return `<div class="paper paper-home">
<ul class="rows">
${rows}
</ul>
<section class="heroes" aria-labelledby="heroes"><h2 id="heroes">${escapeHtml(content.homeHeroes.h)}</h2>
<p>${escapeHtml(content.homeHeroes.p)}</p>
<ul>
${heroes}
</ul></section>
</div>
<section class="places" aria-labelledby="places"><h2 id="places">${escapeHtml(content.homePlaces)}</h2>
<ul>
${places}
</ul></section>
<section class="end" aria-labelledby="get"><h2 id="get">${escapeHtml(content.homeEnd.h)}</h2>
${storeLinks(content)}
<p>${escapeHtml(content.homeEnd.p)}</p>
<p class="marks">${escapeHtml(content.homeMarks)}</p></section>`;
}

export async function renderPages() {
  const content = await loadContent();
  const terms = loadTerms(readFileSync(GATE_CSV_PATH, 'utf8'));
  const names = loadNames(readFileSync(GAME_CSV_PATH, 'utf8'));
  const pages = new Map(); // clean route -> { file bodies per output path, lang }

  const emit = (cleanRoute, outputs, body) => {
    pages.set(cleanRoute, { outputs, body });
  };

  const home = (strings, locale) => pageShell({
    lang: strings.lang,
    kind: 'home',
    title: strings.homeTitle,
    description: strings.homeDescription,
    canonical: `${SITE_BASE}/${locale === null ? '' : `${locale}/`}`,
    alternatesHtml: alternates('index'),
    skipText: strings.skip,
    headHtml: homeHead(strings),
    mainHtml: homeMain(strings, names[strings.lang]),
    footerHtml: footerBlock(strings, locale, ''),
    choosesLanguage: locale === null,
  });
  const article = (strings, locale, kind) => pageShell({
    lang: strings.lang,
    kind,
    title: strings[`${kind}Title`],
    description: strings[`${kind}Lede`],
    canonical: `${SITE_BASE}${locale === null ? '' : `/${locale}`}/${kind}`,
    alternatesHtml: alternates(kind),
    skipText: strings.skip,
    headHtml: siteHead(strings, locale, kind),
    mainHtml: articleMain(strings, { kind, sections: strings[`${kind}Sections`], terms: terms[strings.lang] }),
    footerHtml: footerBlock(strings, locale, kind),
    choosesLanguage: locale === null,
  });

  // Without a language in the address: English, and the browser of somebody who reads another of the
  // five languages goes on to that one.
  emit('/', ['index.html'], home(content.en, null));
  for (const kind of ['privacy', 'support', 'terms']) {
    emit(`/${kind}`, [`${kind}.html`, `${kind}/index.html`], article(content.en, null, kind));
  }

  // The start page and the three others in each language.
  for (const locale of LOCALES) {
    emit(`/${locale}/`, [`${locale}.html`, `${locale}/index.html`], home(content[locale], locale));
    for (const kind of ['privacy', 'support', 'terms']) {
      emit(`/${locale}/${kind}`, [`${locale}/${kind}.html`, `${locale}/${kind}/index.html`], article(content[locale], locale, kind));
    }
  }

  // Not-found page (English).
  {
    const en = content.en;
    emit('/404.html', ['404.html'], pageShell({
      lang: 'en',
      kind: 'lost',
      title: 'Page not found: Moonlit Beacon',
      description: 'There is no page at this address.',
      canonical: `${SITE_BASE}/404.html`,
      alternatesHtml: alternates('index'),
      skipText: en.skip,
      headHtml: siteHead(en, null, null),
      mainHtml: `<div class="paper paper-lost">
<div class="peek" aria-hidden="true">${art('face_lost', 200)}</div>
<div class="intro"><h1>Page not found</h1>
<p class="lede">There is no page at this address. <a href="/">Go to the start page</a></p></div>
</div>`,
      footerHtml: footerBlock(en, null, ''),
    }));
  }

  return { pages, content, terms };
}

export function expectedOutputs(pages) {
  const outputs = ['styles.css', ...SCRIPTS, ...ART_FILES.map((name) => `art/${name}`)];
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
  for (const name of SCRIPTS) copyFileSync(join(APP_DIR, name), join(outDir, name));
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
  en: ['Restore purchases', 'Hall', 'Spent Continue Coins are not restored'],
  ko: ['구매 복원', '전당', '이미 쓴 이어하기 코인은 복원되지 않습니다'],
  ja: ['購入の復元', '殿堂', '使ったコンティニューコインは復元されません'],
  'zh-Hans': ['恢复购买', '殿堂', '已使用的继续金币不能恢复'],
  'zh-Hant': ['恢復購買', '殿堂', '已使用的繼續金幣不能恢復'],
};

const OUTBOUND_ALLOWLIST = new Set([
  ...Object.values(LINKS),
  ...Object.values(STORES),
  ...Object.values(TRAILERS).map((video) => `https://www.youtube.com/watch?v=${video}`),
]);

// The only programs a page may load, each in its one form.
const SCRIPT_TAGS = ['<script src="/language.js"></script>', '<script src="/trailer.js" defer></script>'];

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

export async function checkBuilt(outDir) {
  const problems = [];
  const { pages, content, terms } = await renderPages();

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
    const claims = [...KEPT_DAYS, ...SCRIPT_TAGS].reduce((rest, kept) => rest.replaceAll(kept, ''), text);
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
    }

    // Links: local targets must resolve; outbound must be allowlisted.
    for (const match of text.matchAll(/(?:href|src)="([^"]+)"/gu)) {
      const href = match[1].replaceAll('&amp;', '&');
      if (href.startsWith('#')) continue;
      if (href.startsWith('mailto:')) {
        if (href !== `mailto:${SUPPORT_EMAIL}`) {
          problems.push(`${where}: unexpected mailto ${href}`);
        }
        continue;
      }
      if (href.startsWith(SITE_BASE)) {
        const target = resolveLocalLink(file, href.slice(SITE_BASE.length) || '/');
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
        if (!['site', 'public', 'ignore', 'cleanUrls', 'trailingSlash', 'redirects'].includes(key)) {
          problems.push(`firebase.json hosting key not allowed: ${key}`);
        }
      }
      // The course that used to live there was removed; its old addresses lead home.
      // Nothing else may redirect: the stores link straight to the pages.
      const redirects = JSON.stringify(config.redirects ?? []);
      if (redirects !== JSON.stringify([{ source: '/MoonlitBeacon{,/**}', destination: '/', type: 302 }])) {
        problems.push(`firebase.json redirects must be the one for the removed course, found: ${redirects}`);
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
  process.stdout.write(`player-care build ok — ${expectedOutputs(pages).length} files -> ${relative(process.cwd(), outDir) || outDir}\n`);
}

const invokedAsScript = process.argv[1] !== undefined
  && pathToFileURL(process.argv[1]).href === import.meta.url;

if (invokedAsScript) {
  main(process.argv.slice(2)).catch((error) => {
    process.stderr.write(`${error instanceof Error ? error.message : String(error)}\n`);
    process.exitCode = 1;
  });
}

