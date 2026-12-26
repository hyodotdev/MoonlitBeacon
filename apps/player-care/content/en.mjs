// English player-care copy. Master text; other locales translate this page
// structure section by section.
import { LINKS, SUPPORT_EMAIL } from './shared.mjs';

const mailto = `mailto:${SUPPORT_EMAIL}`;

export const CONTENT = {
  lang: 'en',
  gameName: 'Moonlit Beacon',
  homeName: 'Player Care',
  skip: 'Skip to content',
  navHome: 'Home',
  navPrivacy: 'Privacy Policy',
  navTerms: 'Terms',
  navSupport: 'Support',
  navDocs: 'Course & Docs',
  mainNavLabel: 'Pages',
  contentsLabel: 'On this page',
  navLanguageLabel: 'Language',
  languageNames: {
    en: 'English',
    ko: '한국어',
    ja: '日本語',
    'zh-Hans': '简体中文',
    'zh-Hant': '繁體中文',
  },

  homeTitle: 'Moonlit Beacon — Player Care',
  homeTag: 'Relic-powered survival',
  homeLede:
    'Nari is gone and someone in our village put out the beacons. Light the road, lull the Guardians and solve thirty nights, then go on without end.',
  homeFeatures: [
    { h: 'Light three beacons', p: 'Walk the night road, light all three beacons, and lull the Guardian who waits at the end.' },
    { h: 'Relics shape your weapon', p: 'Every relic you pick changes how you fight. No two nights build the same weapon.' },
    { h: 'Thirty nights of story', p: 'Talk with the people of the village and find out why Nari disappeared.' },
  ],
  homeHelp: 'Need a hand?',
  homeContact:
    `Questions: <a href="${mailto}">${SUPPORT_EMAIL}</a>. Include your player ID so the request can be matched to your records.`,

  privacyTitle: 'Privacy Policy — Moonlit Beacon',
  privacyLede: 'What Moonlit Beacon collects, and how it is handled.',
  updated: 'Updated for version 5.1.0.',
  privacySections: [
    {
      id: 'sign-in',
      num: '1',
      h: 'Ways to sign in',
      html: `<ul class="tight">
<li>Entry offers a guest door plus Google and Apple sign-in where the build configures them.</li>
<li>Guest entry creates an anonymous sign-in identity where the device supports it.</li>
<li>Google and Apple are separate sign-in identities. The Play Games gaming profile is a separate Android-only option and is not offered in this build.</li>
</ul>`,
    },
    {
      id: 'sign-in-data',
      num: '2',
      h: 'What sign-in handles',
      html: `<ul class="tight">
<li>Firebase and the Google or Apple provider you choose process identifiers, sign-in and session credentials, and the profile fields your consent and provider settings make available, to authenticate and recover the account.</li>
<li>The game keeps its own records: your public player ID, the private link between your signed-in account and that ID, and your checkpoint saves.</li>
<li>Only the game's on-device account list stores the server account reference in hashed form. Account and save records held by the backend carry the raw account reference and stay private to your account.</li>
<li>The game itself holds sign-in tokens in memory while it reaches your records. Gameplay save files contain no sign-in tokens, and tokens are never placed in public ranking. Staying signed in across launches is handled separately by the Firebase and provider SDKs, which keep their own session data under SDK and OS storage.</li>
<li>Email and profile information is not shown in public Hall rows. Provider-side profile handling follows that provider's own policy: <a href="${LINKS.firebasePrivacy}">Firebase</a>, <a href="${LINKS.googlePrivacy}">Google</a>, <a href="${LINKS.applePrivacy}">Apple</a>.</li>
</ul>`,
    },
    {
      id: 'player-id',
      num: '3',
      h: 'Your player ID',
      html: `<ul class="tight">
<li>Each install mints a durable public player ID of the form <code>MB-</code> plus 32 hexadecimal characters before first play.</li>
<li>It names your saved gate and your Hall rows, and it survives linking: connecting Google to the original guest keeps the same ID and the same checkpoint ownership.</li>
<li>Signing out starts a fresh guest ID on the device while the previous ID and its saves stay kept. Signing back in with the same provider returns to that account's ID and kept saves. One install can therefore hold more than one ID over time.</li>
<li>Include your player ID, shown in the game's account panel, when you contact support.</li>
</ul>`,
    },
    {
      id: 'cloud-saves',
      num: '4',
      h: 'Cloud saves',
      html: `<ul class="tight">
<li>A signed-in account owns one private versioned save holding its progress (cycle, hero, relics, growth, scores).</li>
<li>Saves land on the device first; uploads follow in the background.</li>
<li>Saves never carry purchase or balance records.</li>
<li>Downloads are fully checked before install, and a differing cloud copy waits for you to choose which side to keep.</li>
<li>Signed-in accounts also hold one private attendance record (last claim time) that paces the free continue-coin reward; it never appears in the Hall.</li>
<li>On phones, Settings can switch on a local reminder when the next attendance coins are ready. The notice is scheduled on the device from the last claim time and carries neither account references, tokens, nor personal data; it grants no coins by itself and is cancelled entirely by turning it off in Settings. Notices repeat roughly every twelve hours while away, up to 48 scheduled notices that refresh whenever the game is opened.</li>
</ul>`,
    },
    {
      id: 'hall',
      num: '5',
      h: 'Hall board',
      html: `<ul class="tight">
<li>The Hall keeps one best entry per player ID: player ID, hero, score, progress, app version, update time, and — once claimed — the account's public game handle.</li>
<li>Board reads are public; only the owning account may write its entry. Scores only increase, and standing is derived from scores so equal scores share one rank.</li>
<li>Each account may claim one permanent public handle of 2–12 letters, digits, or Chinese/Japanese/Korean characters. Claiming needs a connection; afterwards the handle shows on the account's Hall entry on every device. Handles cannot be renamed or moved to another account.</li>
<li>The handle is a game name, not a real name, and it is the only name in a Hall entry. No email, account reference, token, or save appears in one.</li>
</ul>`,
    },
    {
      id: 'deletion',
      num: '6',
      h: 'Deletion',
      html: `<ul class="tight">
<li>Delete your cloud account from the game's account settings. Deletion first removes its Hall entry, claimed name and adventurer record, attendance record, cloud save, reservation, and profile together in one verified step; only after that confirmation is the sign-in itself deleted.</li>
<li>On iOS, deleting an Apple-linked account may ask you to confirm again through the Apple sign-in sheet.</li>
<li>Signing out ends the sign-in session and switches to a fresh guest ID; it deletes nothing on the device or in the cloud.</li>
<li>Deleting your cloud account removes its cloud records and sign-in, its local journey save files, and its on-device account binding; other accounts' local saves and separate on-device files such as purchases, Vault, and settings remain.</li>
<li>Account, name, checkpoint, attendance, and Hall records have no configured automatic expiry: they remain until the account is deleted.</li>
<li>You can also request access, correction, or deletion of your data by email at <a href="${mailto}">${SUPPORT_EMAIL}</a>. Include your player ID.</li>
<li>Support requests are matched to your records through your player ID; deletion requests that concern purchase records are forwarded to the purchase-verification processor.</li>
</ul>`,
    },
    {
      id: 'guests',
      num: '7',
      h: 'Guests and offline play',
      html: `<ul class="tight">
<li>Guest play works offline as a device-only guest and is never shown as a registered cloud account.</li>
<li>If background sign-up fails, or the build has no sign-in setup, play continues anyway. Builds without sign-in setup make no registration attempt and show no error.</li>
<li>Sign-in, cloud saves, the Hall, attendance claims, the store, and purchase verification need an internet connection.</li>
</ul>`,
    },
    {
      id: 'analytics',
      num: '8',
      h: 'Analytics',
      html: `<ul class="tight">
<li>Gameplay analytics are optional. The game asks when you first start it and sends nothing unless you agree. You can switch this on or off in Settings at any time, and refusing changes nothing about the game or its rewards.</li>
<li>If you agree, the game sends how it was played: that it was opened and whether that was the first time that day, week or month; the heroes, relics and upgrades chosen; the nights and places reached; the length, score and outcome of a run; the day you first agreed and whether you came back 1, 7 or 30 days later; the app version, the kind of device (such as Android or iOS), the language and the time.</li>
<li>It never sends your name, player ID, account, email, purchases, advertising ID or device ID. Records carry only temporary numbers, made anew each time the game starts and each time a run begins.</li>
<li>Records are stored on servers in the United States provided by Convex (<a href="${LINKS.convexPrivacy}">privacy policy</a>) and deleted after 90 days. Convex handles your IP address to make the connection; it is not stored with the game's records.</li>
<li>They are used only to find and fix the hard parts of the game. They are not used for advertising or tracking, and they are not sold.</li>
<li>Switching it off deletes unsent records and the analytics data kept on your device at once. Records already sent cannot be traced to you, so they cannot be picked out; they are deleted after 90 days.</li>
</ul>`,
    },
    {
      id: 'purchases',
      num: '9',
      h: 'Purchases',
      html: `<ul class="tight">
<li>Store receipts are verified through the <a href="${LINKS.iapkitDocs}">IAPKit purchase-verification service</a>. Store and product plus the receipt or token (Apple's signed JWS or Google's purchase token) are sent for verification.</li>
<li>Its validation record may retain transaction and order identifiers, store responses, request IP, verification result, and processing duration. Processing serves entitlement grants, restores and revocations, refunds, fraud and duplicate prevention, diagnosis, and service statistics.</li>
<li>For service statistics, IAPKit may send a project-first-valid-receipt event and the store kind to Mixpanel; that event excludes the purchase token, transaction ID, and IP. Convex provides IAPKit's infrastructure. Their policies: <a href="${LINKS.iapkitPrivacy}">IAPKit</a>, <a href="${LINKS.convexPrivacy}">Convex</a>, <a href="${LINKS.mixpanelPrivacy}">Mixpanel</a>. These third-party service statistics are separate from the game's optional gameplay analytics, which stays off unless you enable it in Settings.</li>
<li>Neither the app nor the developer receives your payment-card information or store-account password. Keys, signatures, and purchase tokens are kept out of logs and error messages.</li>
<li>Store-side purchase processing follows each store's own policy: <a href="${LINKS.applePrivacy}">Apple</a>, <a href="${LINKS.googlePrivacy}">Google</a>.</li>
</ul>`,
    },
    {
      id: 'support-requests',
      num: '10',
      h: 'Support requests',
      html: `<ul class="tight">
<li>Emailing support processes your email address, message, and any attachments you choose to send, together with the email service provider, to resolve your request.</li>
<li>Support keeps your request only while needed to resolve it and to meet legal duties.</li>
<li>When a purchase is involved, support asks only for the minimum order detail needed to locate the record — never a full receipt, password, or verification code.</li>
<li>Providers retain validation records as necessary for restoration, refunds, fraud prevention, statistics, accounting, and legal obligations; no uniform expiry is promised.</li>
<li>Records the law requires to keep can remain, and requests about processor-held records can be relayed to the processor.</li>
<li>Your support request and the verification above may be processed outside your country.</li>
</ul>`,
    },
    {
      id: 'changes',
      num: '11',
      h: 'Changes to this policy',
      html: `<p>When the game changes how it handles data, this page is updated with the new version. This edition covers version 5.1.0.</p>`,
    },
  ],

  supportTitle: 'Support — Moonlit Beacon',
  supportLede:
    'Help with purchases, accounts, saves, and the Hall.',
  supportSections: [
    {
      id: 'contact',
      num: '1',
      h: 'Contact us',
      html: `<ul class="tight">
<li>Email <a href="${mailto}">${SUPPORT_EMAIL}</a>. Include your player ID (<code>MB-</code>&#8230;, shown in the game's account panel), your device model and OS version, and what happened.</li>
<li>Never send passwords, purchase tokens, or verification codes; support never asks for them.</li>
<li>Bug reports are also welcome at <a href="${LINKS.issues}">GitHub Issues</a>.</li>
</ul>`,
    },
    {
      id: 'products',
      num: '2',
      h: 'Current items',
      html: `<p>The store sells 10 items: 7 permanent one-time items and 3 Continue Coin packs.</p>
%%PRODUCT_TABLE%%
<ul class="tight">
<li>Permanent items stay with your store account across reinstalls and come back through Restore purchases.</li>
<li>Coin packs grant 1, 5, or 10 coins. One coin resumes a run where you fell with score, level, and relics kept. Spent coins are not restored; each pack can be bought again after verification and consumption.</li>
<li>Prices and taxes follow each store's listing.</li>
</ul>`,
    },
    {
      id: 'restore',
      num: '3',
      h: 'Restore purchases vs game-account sign-in',
      html: `<ul class="tight">
<li>Restore purchases (at the bottom of the Store) recovers the 7 permanent items on the same store account (same Apple Account, same Google Play account) after reinstall or on a new device. It needs a connection to the store and the verification service.</li>
<li>Game-account sign-in (Google or Apple in the moon gate) recovers cloud saves and the Hall entry. It is separate from store restore: signing in does not restore purchases, and restoring does not sign you in.</li>
<li>No login is needed to open the Store: from the title screen, Store shows the items and Restore purchases is always visible.</li>
</ul>`,
    },
    {
      id: 'guests',
      num: '4',
      h: 'Guests and lost progress',
      html: `<ul class="tight">
<li>Guest progress is device-only. Reinstalling or moving to a new device without signing in loses it.</li>
<li>Sign in with Google or Apple to keep a cloud copy of your checkpoint.</li>
<li>Signing out keeps the old ID and saves on the device and starts a fresh guest; signing back in with the same provider returns to that account's ID and kept saves.</li>
<li>Unlinked local data may be lost if you reinstall or clear storage (<a href="/en/terms">Terms</a>).</li>
</ul>`,
    },
    {
      id: 'conflicts',
      num: '5',
      h: 'Cloud save conflicts',
      html: `<p>When the cloud copy differs, the game shows both sides and asks which to keep before anything is overwritten.</p>`,
    },
    {
      id: 'refunds',
      num: '6',
      h: 'Refunds',
      html: `<ul class="tight">
<li>Purchases follow each store's own payment, restore, and refund procedures; this game adds no extra fees or refund windows.</li>
<li>Apple purchases: request through Apple's official <a href="${LINKS.appleRefund}">Report a Problem</a> page.</li>
<li>Google Play purchases: request through Google Play's official <a href="${LINKS.googleRefund}">refund help</a>.</li>
<li>After a confirmed refund, only that purchase's entitlement is revoked; other permanent items stay.</li>
</ul>`,
    },
    {
      id: 'offline',
      num: '7',
      h: 'Connection and offline play',
      html: `<ul class="tight">
<li>Core play and local records work offline as a guest.</li>
<li>Loading store products, purchasing, purchase verification, sign-in, cloud saves, and the Hall need an internet connection.</li>
<li>Returning after twelve hours grants two continue coins; claiming needs a connection, and offline play continues without the grant.</li>
<li>On phones, Settings can switch on a local reminder when the next two coins are ready; turning it off cancels it. The notice never grants coins by itself.</li>
<li>There are no ads.</li>
</ul>`,
    },
    {
      id: 'privacy',
      num: '8',
      h: 'Privacy',
      html: `<ul class="tight">
<li>How the game handles accounts, saves, and the Hall: <a href="/en/privacy">Privacy Policy</a>.</li>
<li>Provider policies: <a href="${LINKS.firebasePrivacy}">Firebase</a>, <a href="${LINKS.googlePrivacy}">Google</a>, <a href="${LINKS.applePrivacy}">Apple</a>.</li>
</ul>`,
    },
  ],

  termsTitle: 'Terms of Use — Moonlit Beacon',
  termsLede: 'The Terms of Use as shown in the game.',
  termsNote: 'Same text as the in-game Terms.',

  tableCaption: 'All 10 items sold in the store.',
  typePermanent: 'Permanent',
  typeConsumable: 'Consumable',
  grantSupporter:
    'Supporter mark beside your name in Settings \u203a Credits, kept permanently.',
  grantHero:
    'Unlocks this hero in the Moon Shrine, permanently. Balanced sidegrade.',
  grantLantern:
    'Beacon flames in Ember, Moon, Violet, and Jade. Cosmetic only.',
  grantCoins: (count) =>
    count === 1
      ? 'Adds 1 coin to your balance.'
      : `Adds ${count} coins to your balance.`,

  footerContact: 'Questions',
  footerRights: '\u00a9 2026 Hyo Jang, Hyo Dev',
};
