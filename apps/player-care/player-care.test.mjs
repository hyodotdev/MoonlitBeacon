// Player-care route/content/local-link regressions. Builds to temp dirs only;
// never reads or writes the committed dist/, so failures prove the generator
// or content wrong, not a dirty checkout.
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { runInNewContext } from 'node:vm';
import { GAME_VERSION, GATE_CSV_PATH, build, checkBuilt, compareTrees, expectedOutputs, loadTerms, renderPages } from './build.mjs';
import { LINKS, LOCALES, SITE_BASE, STORES, TRAILERS } from './content/shared.mjs';
import { FONT_PATH, subsetBody, unpackBody } from './tools/build-font.mjs';

const RETENTION_TOKENS = {
  en: 'no configured automatic expiry',
  ko: '자동으로 지워지는 기한',
  ja: '自動で消える期限',
  'zh-Hans': '自动到期',
  'zh-Hant': '自動到期',
};

const HANDLING_TOKENS = {
  en: 'forwarded to the purchase-verification processor',
  ko: '구매 검증 처리 업체',
  ja: '購入確認サービスへ渡',
  'zh-Hans': '购买验证处理方',
  'zh-Hant': '購買驗證處理方',
};

const EXCLUSION_TOKENS = {
  en: 'excludes the purchase token, transaction ID, and IP',
  ko: '구매 토큰, 거래 ID, IP가 들어가지 않습니다',
  ja: '購入トークン、取引ID、IPは入りません',
  'zh-Hans': '不含购买令牌',
  'zh-Hant': '不含購買權杖',
};

const SUPPORT_MINIMUM_TOKENS = {
  en: 'minimum order detail',
  ko: '최소한의 주문 정보',
  ja: '最小限の注文情報',
  'zh-Hans': '最少订单信息',
  'zh-Hant': '最少訂單資訊',
};

// One verbatim substring per Terms paragraph per locale, pinned against the
// game CSV. Any edit to the agreement text breaks this test on purpose.
const TERMS_TOKENS = {
  en: [
    'Starting the game means you accept them',
    'durable ID with a local journey',
    'best-effort: nothing here promises permanent records',
    'Unlinked local data may be lost',
    'adds no extra fees or refund windows',
    'do not submit false records',
    'handled as described in the Privacy Policy',
    'shared under the AGPL-3.0 license',
  ],
  ko: [
    '게임을 시작하면 이 약관과',
    '고유 ID로 로컬 여정',
    '영구 보관이나 즉시 동기화',
    '연결하지 않은 로컬 데이터',
    '별도 수수료나 환불 기한',
    '거짓 기록을 올리거나',
    '개인정보처리방침대로',
    'AGPL-3.0 라이선스',
  ],
  ja: [
    'ゲームを始めるとこの規約と',
    'ローカルの旅を遊びます',
    '永久保存や即時同期を約束しません',
    '連携していないローカルデータ',
    '手数料や返金期限はありません',
    '偽りの記録を送ったり',
    'プライバシーポリシーのとおり',
    'AGPL-3.0ライセンスで共有',
  ],
  'zh-Hans': [
    '开始游戏即表示您接受本条款',
    '专用 ID 进行本地游玩',
    '不保证永久保存或即时同步',
    '未关联的本地数据',
    '不另设费用或退款期限',
    '不要提交虚假记录',
    '按隐私政策处理',
    '按 AGPL-3.0 许可证共享',
  ],
  'zh-Hant': [
    '開始遊戲即表示您接受本條款',
    '專用 ID 進行本地遊玩',
    '不保證永久保存或即時同步',
    '未關聯的本地資料',
    '不另設費用或退款期限',
    '不要提交虛假紀錄',
    '按隱私權政策處理',
    '按 AGPL-3.0 授權共享',
  ],
};

function decodeHtmlEntities(value) {
  return value
    .replace(/&quot;/gu, '"')
    .replace(/&gt;/gu, '>')
    .replace(/&lt;/gu, '<')
    .replace(/&amp;/gu, '&');
}

function termsParagraphs(body) {
  const section = body.match(/<section aria-labelledby="terms">([\s\S]*?)<\/section>/u);
  assert.ok(section, 'terms section present');
  return [...section[1].matchAll(/<p>([\s\S]*?)<\/p>/gu)]
    .map((match) => decodeHtmlEntities(match[1]));
}

function freshBuild() {
  const dir = mkdtempSync(join(tmpdir(), 'player-care-test-'));
  return build(dir).then((pages) => ({ dir, pages }));
}

test('renders every route plus the stylesheet and the pictures', async () => {
  const { dir, pages } = await freshBuild();
  try {
    const outputs = expectedOutputs(pages);
    // 1 root + 3 x-default x2 + 5 locale indexes x2 + 15 localized x2 + 404 + css + two scripts
    assert.equal(outputs.filter((output) => !output.startsWith('art/')).length, 1 + 6 + 10 + 30 + 1 + 1 + 2);
    assert.ok(outputs.includes('art/hand.woff2'));
    assert.ok(outputs.includes('en/privacy.html'));
    assert.ok(outputs.includes('zh-Hant/support/index.html'));
    assert.ok(outputs.includes('terms.html'));
    assert.ok(outputs.includes('zh-Hant/terms/index.html'));
    await checkBuilt(dir);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('the handwriting holds exactly the letters the pages use', async () => {
  const { body } = await subsetBody();
  assert.ok(
    unpackBody(readFileSync(FONT_PATH)).equals(body),
    'art/hand.woff2 is old: run node apps/player-care/tools/build-font.mjs, then pnpm player-care:build',
  );
});

test('every picture named in the pages and the stylesheet ships, and none is left over', async () => {
  const { dir, pages } = await freshBuild();
  try {
    const text = expectedOutputs(pages)
      .filter((output) => !output.startsWith('art/'))
      .map((output) => readFileSync(join(dir, output), 'utf8'))
      .join('\n');
    const named = new Set([...text.matchAll(/\/(art\/[\w.-]+)/gu)].map((match) => match[1]));
    const shipped = expectedOutputs(pages).filter((output) => output.startsWith('art/'));
    assert.deepEqual([...named].sort(), shipped);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('a changed picture is reported as stale', async () => {
  const { dir, pages } = await freshBuild();
  const { dir: other } = await freshBuild();
  try {
    writeFileSync(join(other, 'art', 'letter.webp'), 'changed');
    assert.deepEqual(compareTrees(dir, other, expectedOutputs(pages)), ['bytes differ: art/letter.webp']);
  } finally {
    rmSync(dir, { recursive: true, force: true });
    rmSync(other, { recursive: true, force: true });
  }
});

test('a day count that nothing keeps is refused', async () => {
  const { dir } = await freshBuild();
  try {
    const page = join(dir, 'en', 'privacy.html');
    const text = readFileSync(page, 'utf8');
    assert.ok(text.includes('deleted after 90 days'));
    writeFileSync(page, text.replace('deleted after 90 days', 'deleted after 60 days'));
    await assert.rejects(checkBuilt(dir), /en\/privacy\.html: invented day-count deadline/u);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

// Runs the program of the pages without a language and says where it sends the visitor, if anywhere.
function sentTo(languages, pathname = '/') {
  let target = null;
  runInNewContext(readFileSync(new URL('./language.js', import.meta.url), 'utf8'), {
    navigator: { languages },
    location: { pathname, search: '?a=1', hash: '#b', replace: (to) => { target = to; } },
  });
  return target;
}

test('the browser chooses the language, and an English one stays', () => {
  assert.equal(sentTo(['ko-KR', 'en-US']), '/ko/?a=1#b');
  assert.equal(sentTo(['ja']), '/ja/?a=1#b');
  assert.equal(sentTo(['zh-CN']), '/zh-Hans/?a=1#b');
  assert.equal(sentTo(['zh']), '/zh-Hans/?a=1#b');
  assert.equal(sentTo(['zh-Hans-HK']), '/zh-Hans/?a=1#b');
  assert.equal(sentTo(['zh-TW']), '/zh-Hant/?a=1#b');
  assert.equal(sentTo(['zh-Hant-TW']), '/zh-Hant/?a=1#b');
  assert.equal(sentTo(['zh-HK']), '/zh-Hant/?a=1#b');
  assert.equal(sentTo(['fr-FR', 'ko']), '/ko/?a=1#b');
  assert.equal(sentTo(['ko'], '/privacy'), '/ko/privacy?a=1#b');
  for (const stays of [['en-US', 'ko'], ['fr'], []]) assert.equal(sentTo(stays), null);
});

test('only pages without a language in their address look at the browser', async () => {
  const { dir, pages } = await freshBuild();
  try {
    const looking = [...pages].filter(([, { body }]) => body.includes('/language.js')).map(([route]) => route);
    assert.deepEqual(looking.sort(), ['/', '/privacy', '/support', '/terms']);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('every start page has its own trailer and both stores, twice', async () => {
  const { dir, pages } = await freshBuild();
  try {
    assert.equal(new Set(Object.values(TRAILERS)).size, LOCALES.length);
    for (const locale of LOCALES) {
      const { body } = pages.get(`/${locale}/`);
      assert.ok(body.includes(`data-trailer="${TRAILERS[locale]}"`), locale);
      assert.ok(body.includes(`href="https://www.youtube.com/watch?v=${TRAILERS[locale]}"`), locale);
      for (const store of Object.values(STORES)) {
        assert.equal(decodeHtmlEntities(body).split(`href="${store}"`).length - 1, 2, `${locale} ${store}`);
      }
      // The trailer is the first thing on the page and the stores' own badges stand right under it.
      const order = ['data-trailer=', `/art/badge_apple_${locale}.svg`, `/art/badge_google_${locale}.png`, 'class="tagline"']
        .map((part) => body.indexOf(part));
      assert.ok(order.every((at, index) => at > (order[index - 1] ?? 0)), `${locale} ${order}`);
      // Without the program the picture stays a plain link, and the button that needs it is not seen.
      assert.ok(!body.includes('<iframe'), locale);
      assert.match(body, /<button class="sound" type="button" hidden>[^<]+<\/button>/u, locale);
    }
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

/** Runs trailer.js on a page of stand-ins and returns what it built. */
function openStartPage({ lessMotion = false, saveData = false } = {}) {
  const frames = [];
  const handlers = {};
  const classes = new Set();
  const classList = { toggle: (name, on) => (on ? classes.add(name) : classes.delete(name)), contains: (name) => classes.has(name) };
  const sound = { hidden: true };
  const screen = {
    classList,
    querySelector: () => sound,
    append: (frame) => frames.push(frame),
    addEventListener: (_, handler) => { handlers.screen = handler; },
  };
  const link = {
    parentElement: screen,
    dataset: { trailer: 'film' },
    querySelector: () => ({ textContent: 'Trailer' }),
    addEventListener: (_, handler) => { handlers.link = handler; },
  };
  const orders = [];
  const context = {
    document: {
      querySelector: () => link,
      createElement: () => ({
        contentWindow: { postMessage: (message) => orders.push(JSON.parse(message)) },
        remove() { frames.splice(frames.indexOf(this), 1); },
        focus() {},
      }),
    },
    window: { addEventListener: (_, handler) => { handlers.message = handler; } },
    location: { origin: 'https://moonlitbeacon.hyo.dev' },
    navigator: { connection: { saveData } },
    matchMedia: () => ({ matches: lessMotion }),
    setInterval: () => 0,
    clearInterval: () => {},
  };
  runInNewContext(readFileSync(new URL('./trailer.js', import.meta.url), 'utf8'), context);
  const say = (info, origin = 'https://www.youtube-nocookie.com') => handlers.message({
    origin, source: frames[0]?.contentWindow, data: JSON.stringify({ event: 'infoDelivery', info }),
  });
  return { classes, frames, handlers, orders, say, sound };
}

test('the trailer starts by itself without sound and is seen once it runs', () => {
  const page = openStartPage();
  assert.equal(page.frames.length, 1);
  assert.match(page.frames[0].src, /\/embed\/film\?autoplay=1&mute=1&/u);
  assert.ok(!page.classes.has('playing'), 'the picture stays until the film runs');
  page.say({ playerState: 1 }, 'https://example.com');
  assert.ok(!page.classes.has('playing'), 'only the player is believed');
  page.say({ playerState: 1 });
  assert.ok(page.classes.has('playing'));
  assert.equal(page.sound.hidden, false);
  page.say({ playerState: 0 });
  assert.deepEqual(page.orders.map(({ func }) => func), ['seekTo', 'playVideo'], 'it goes round');
  page.handlers.screen();
  assert.equal(page.frames.length, 1);
  assert.match(page.frames[0].src, /mute=0/u);
  assert.equal(page.sound.hidden, true);
  page.say({ playerState: 0 });
  assert.equal(page.frames.length, 0, 'the picture comes back after a film with sound');
});

test('the trailer waits for a press when less motion or less data is asked for', () => {
  for (const wish of [{ lessMotion: true }, { saveData: true }]) {
    const page = openStartPage(wish);
    assert.equal(page.frames.length, 0);
    page.handlers.link({ preventDefault() {} });
    assert.match(page.frames[0].src, /mute=0/u);
  }
});

test('a program that is not one of ours is refused', async () => {
  const { dir } = await freshBuild();
  try {
    const page = join(dir, 'ko', 'index.html');
    writeFileSync(page, readFileSync(page, 'utf8').replace('</head>', '<script src="/art/other.js"></script></head>'));
    await assert.rejects(checkBuilt(dir), /ko\/index\.html: embedded script/u);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('dual layouts are byte-identical', async () => {
  const { dir, pages } = await freshBuild();
  try {
    for (const { outputs } of pages.values()) {
      if (outputs.length < 2) continue;
      const first = readFileSync(join(dir, outputs[0]), 'utf8');
      for (const output of outputs.slice(1)) {
        assert.equal(readFileSync(join(dir, output), 'utf8'), first, output);
      }
    }
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('the version stands once, in the footer, and is the one of the game', async () => {
  const { dir, pages } = await freshBuild();
  try {
    assert.match(GAME_VERSION, /^\d+\.\d+\.\d+$/u);
    for (const file of expectedOutputs(pages)) {
      if (!file.endsWith('.html')) continue;
      const body = readFileSync(join(dir, file), 'utf8');
      assert.equal(body.split(GAME_VERSION).length - 1, 1, file);
      assert.ok(body.indexOf(GAME_VERSION) > body.indexOf('<footer>'), file);
    }
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('pins the canonical custom origin on every page', async () => {
  assert.equal(SITE_BASE, 'https://moonlitbeacon.hyo.dev');
  const { dir, pages } = await freshBuild();
  try {
    for (const file of expectedOutputs(pages)) {
      if (!file.endsWith('.html')) continue;
      const body = readFileSync(join(dir, file), 'utf8');
      assert.ok(
        body.includes(`<link rel="canonical" href="${SITE_BASE}`),
        `${file} canonical uses the custom origin`,
      );
      for (const stale of ['chatgpt.site', 'web.app', 'moonlitbeacon-778ee']) {
        assert.ok(!body.includes(stale), `${file} has no ${stale}`);
      }
    }
    const body = readFileSync(join(dir, 'ko', 'privacy.html'), 'utf8');
    assert.ok(body.includes(`${SITE_BASE}/ko/privacy`), 'hreflang uses the custom origin');
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('privacy pages disclose retention, native sessions, and request handling', async () => {
  const { dir } = await freshBuild();
  try {
    for (const locale of LOCALES) {
      const body = readFileSync(join(dir, locale, 'privacy.html'), 'utf8');
      assert.ok(body.includes(RETENTION_TOKENS[locale]), `${locale} states no automatic expiry`);
      assert.ok(body.includes('SDK'), `${locale} names native SDK session storage`);
      assert.ok(body.includes(HANDLING_TOKENS[locale]), `${locale} states processor forwarding`);
      const support = readFileSync(join(dir, locale, 'support.html'), 'utf8');
      for (const absolute of ['owned forever', '영원히 소유', '永久に持ち', '永久拥有', '永久擁有']) {
        assert.ok(!support.includes(absolute), `${locale} support promises no ${absolute}`);
      }
    }
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('privacy pages link processor policies and explain support handling', async () => {
  assert.equal(LINKS.iapkitPrivacy, 'https://kit.openiap.dev/privacy-policy');
  assert.equal(LINKS.convexPrivacy, 'https://www.convex.dev/legal/privacy');
  assert.equal(LINKS.mixpanelPrivacy, 'https://mixpanel.com/legal/privacy-policy/');
  const { dir } = await freshBuild();
  try {
    for (const locale of LOCALES) {
      const body = readFileSync(join(dir, locale, 'privacy.html'), 'utf8');
      for (const url of [LINKS.iapkitPrivacy, LINKS.convexPrivacy, LINKS.mixpanelPrivacy]) {
        assert.ok(body.includes(`href="${url}"`), `${locale} links ${url}`);
      }
      assert.ok(body.includes(EXCLUSION_TOKENS[locale]), `${locale} scopes the statistics event`);
      assert.ok(body.includes(SUPPORT_MINIMUM_TOKENS[locale]), `${locale} limits order detail`);
    }
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('terms pages match the in-game CSV paragraphs exactly, in order', async () => {
  const { dir } = await freshBuild();
  try {
    const { terms } = await renderPages();
    for (const locale of LOCALES) {
      assert.equal(terms[locale].paragraphs.length, 8, `${locale} has 8 paragraphs`);
      const body = readFileSync(join(dir, locale, 'terms.html'), 'utf8');
      assert.deepEqual(termsParagraphs(body), terms[locale].paragraphs, `${locale} paragraphs verbatim`);
    }
    const xDefault = readFileSync(join(dir, 'terms.html'), 'utf8');
    assert.deepEqual(termsParagraphs(xDefault), terms.en.paragraphs, 'x-default terms are English');
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('terms pages carry every pinned paragraph per locale', async () => {
  const { dir } = await freshBuild();
  try {
    for (const locale of LOCALES) {
      assert.equal(TERMS_TOKENS[locale].length, 8, `${locale} pins 8 paragraphs`);
      const body = readFileSync(join(dir, locale, 'terms.html'), 'utf8');
      let lastIndex = -1;
      for (const [position, token] of TERMS_TOKENS[locale].entries()) {
        const at = body.indexOf(token);
        assert.ok(at !== -1, `${locale} paragraph ${position + 1} keeps "${token}"`);
        assert.ok(at > lastIndex, `${locale} paragraph ${position + 1} in order`);
        lastIndex = at;
      }
    }
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('terms loader rejects a source missing a paragraph', () => {
  const csvText = readFileSync(GATE_CSV_PATH, 'utf8');
  const dropped = csvText.split('\n').filter((line) => !line.startsWith('gate.terms.p8,')).join('\n');
  assert.throws(() => loadTerms(dropped), /terms source is missing gate\.terms\.p8/);
  const emptied = csvText.split('\n').map((line) => {
    if (!line.startsWith('gate.terms.p6,')) return line;
    const cells = line.split(',');
    cells[1] = '';
    return cells.join(',');
  }).join('\n');
  assert.throws(() => loadTerms(emptied), /terms source is missing gate\.terms\.p6 for ko/);
});

test('checker fails when a terms paragraph is removed from output', async () => {
  const { dir } = await freshBuild();
  try {
    const target = join(dir, 'zh-Hant', 'terms.html');
    const body = readFileSync(target, 'utf8');
    const stripped = body.replace(/<p>[^<]*不要提交虛假紀錄[^<]*<\/p>\n?/u, '');
    assert.notEqual(stripped, body, 'a paragraph was removed');
    writeFileSync(target, stripped);
    await assert.rejects(() => checkBuilt(dir), /terms page lacks paragraph 6/);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('checker fails on a removed route file', async () => {
  const { dir } = await freshBuild();
  try {
    rmSync(join(dir, 'ja', 'privacy.html'));
    await assert.rejects(() => checkBuilt(dir), /missing route file: ja\/privacy\.html/);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('checker fails on stale no-account framing', async () => {
  const { dir } = await freshBuild();
  try {
    const target = join(dir, 'en', 'support.html');
    writeFileSync(target, readFileSync(target, 'utf8').replace('Guest progress is device-only.', 'Guest progress needs no account and is device-only.'));
    await assert.rejects(() => checkBuilt(dir), /stale no-account framing/);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('checker fails on a broken local link', async () => {
  const { dir } = await freshBuild();
  try {
    const target = join(dir, 'ko', 'privacy.html');
    writeFileSync(target, readFileSync(target, 'utf8').replace('/ko/support', '/ko/missing-page'));
    await assert.rejects(() => checkBuilt(dir), /local link target missing/);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('checker fails on a non-allowlisted outbound link', async () => {
  const { dir } = await freshBuild();
  try {
    const target = join(dir, 'en', 'privacy.html');
    writeFileSync(
      target,
      readFileSync(target, 'utf8').replace('https://kit.openiap.dev/docs/api', 'https://example.com/docs'),
    );
    await assert.rejects(() => checkBuilt(dir), /not allowlisted/);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
