// Shared player-care site data: locales and outbound links. No dependencies.

export const SITE_BASE = 'https://moonlitbeacon.hyo.dev';

export const SUPPORT_EMAIL = 'hyo@hyo.dev';

export const LOCALES = ['en', 'ko', 'ja', 'zh-Hans', 'zh-Hant'];

// hreflang values per site path (x-default handled separately).
export const HREFLANG = {
  en: 'en',
  ko: 'ko',
  ja: 'ja',
  'zh-Hans': 'zh-Hans',
  'zh-Hant': 'zh-Hant',
};

// Canonical outbound links used by the pages.
export const LINKS = {
  appleRefund: 'https://reportaproblem.apple.com',
  googleRefund: 'https://support.google.com/googleplay/answer/2479637',
  firebasePrivacy: 'https://firebase.google.com/support/privacy',
  googlePrivacy: 'https://policies.google.com/privacy',
  applePrivacy: 'https://www.apple.com/legal/privacy/',
  iapkitDocs: 'https://kit.openiap.dev/docs/api',
  iapkitPrivacy: 'https://kit.openiap.dev/privacy-policy',
  convexPrivacy: 'https://www.convex.dev/legal/privacy',
  mixpanelPrivacy: 'https://mixpanel.com/legal/privacy-policy/',
  issues: 'https://github.com/hyodotdev/MoonlitBeacon/issues',
};

// Game Terms locale columns (apps/game/localization/gate_entry.csv header)
// mapped onto site paths. Terms bodies are read from this CSV at build.
export const GATE_LOCALES = {
  en: 'en',
  ko: 'ko',
  ja: 'ja',
  'zh-Hans': 'zh_CN',
  'zh-Hant': 'zh_TW',
};
