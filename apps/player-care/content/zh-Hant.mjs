// Traditional Chinese player-care copy. Translates the English structure.
import { LINKS, SUPPORT_EMAIL } from './shared.mjs';

const mailto = `mailto:${SUPPORT_EMAIL}`;

export const CONTENT = {
  lang: 'zh-Hant',
  gameName: '月光烽火',
  homeName: '玩家服務',
  skip: '跳到正文',
  navHome: '首頁',
  navPrivacy: '隱私權政策',
  navTerms: '使用條款',
  navSupport: '支援',
  mainNavLabel: '頁面',
  contentsLabel: '本頁內容',
  navLanguageLabel: '語言',
  languageNames: {
    en: 'English',
    ko: '한국어',
    ja: '日本語',
    'zh-Hans': '简体中文',
    'zh-Hant': '繁體中文',
  },

  homeTitle: '月光烽火：邊躲邊打的3D生存遊戲',
  homeDescription:
    '攻擊自動進行，你只管躲。這是一款有三十夜故事的3D彈幕生存遊戲，免費、沒有廣告，iPhone和Android手機離線也能玩。',
  homeTag: '攻擊自動，躲避靠你',
  homeFree: '免費，沒有廣告，不連網也能玩。',
  homeStores: {
    apple: '在App Store下載',
    google: '在Google Play下載',
  },
  homeMarks: 'Apple和App Store徽章是Apple Inc.的商標。Google Play和Google Play標誌是Google LLC的商標。',
  homeTrailer: { h: '預告片', play: '觀看預告片', note: 'YouTube，39秒', sound: '開啟聲音' },
  homeRows: [
    {
      h: '從彈幕的縫裡鑽過去',
      p: '一根拇指管移動，攻擊會自己打出去。快被打中的那一刻衝刺試試：夜晚會慢下來一會兒，下一擊也更重。',
    },
    {
      h: '把熄滅的烽火重新點上',
      p: '點亮三座，這片土地的守護者就會醒來。輕輕點，火馬上就著；讓它燒旺，精靈會湧過來，不過禮物也更多。',
    },
    {
      h: '攢好的刀一次全扔出去',
      p: '打著打著，刀會繞著你轉。可以直接撞上去用掉，也可以攢夠六把，用必殺技一起放出去。',
    },
    {
      h: '熄滅烽火的人就在村裡',
      p: '娜莉不見已經三天了。走過三十個夜晚，聽聽村裡人怎麼說。你現在選的英雄也有嫌疑。',
    },
  ],
  homeHeroes: {
    h: '六位英雄',
    p: '月光守望者從一開始就陪著你，只靠這一位也能看完整個故事。另外五位在商店裡，打法各不相同。',
  },
  homePlaces: '六個地方的夜晚',
  homeEnd: {
    h: '免費下載',
    p: '遊戲裡出售五位英雄、烽火顏色和繼續金幣。一樣都不買，也能玩到最後。',
  },

  privacyTitle: '隱私權政策 — 月光烽火',
  privacyLede: '說明月光烽火收集哪些資訊，以及如何處理。',
  privacySections: [
    {
      id: 'sign-in',
      num: '1',
      h: '登入方式',
      html: `<ul class="tight">
<li>訪客入口之外，已設定的版本提供 Google/Apple 登入。</li>
<li>訪客入口在受支援裝置上建立匿名認證身分。</li>
<li>Google 與 Apple 是不同的登入身分；Play 遊戲資料是另一個僅限 Android 的選項，本版本不提供。</li>
</ul>`,
    },
    {
      id: 'sign-in-data',
      num: '2',
      h: '登入處理的範圍',
      html: `<ul class="tight">
<li>為完成認證與找回，Firebase 與所選 Google/Apple 提供方會處理識別碼、登入與工作階段憑證，以及按同意和提供方設定開放的資料欄位。</li>
<li>遊戲另存自己的紀錄：公開玩家 ID、登入帳號與該 ID 的非公開關聯、檢查點存檔。</li>
<li>只有裝置上遊戲自帶的帳號清單以雜湊形式存放伺服器端帳號參照；後端保存的帳號與存檔紀錄攜帶原始參照，僅對本帳號保密。</li>
<li>遊戲本體的登入權杖只在存取本人紀錄期間留在記憶體中。玩法存檔檔案不含登入權杖，權杖也絕不放入公開排行。跨啟動保持登入由 Firebase 與提供方 SDK 另行處理，它們在 SDK 與系統儲存中保留自己的工作階段資料。</li>
<li>信箱與資料資訊不在公開殿堂紀錄中顯示。提供方側的資料處理遵循各提供方自己的政策：<a href="${LINKS.firebasePrivacy}">Firebase</a>、<a href="${LINKS.googlePrivacy}">Google</a>、<a href="${LINKS.applePrivacy}">Apple</a>。</li>
</ul>`,
    },
    {
      id: 'player-id',
      num: '3',
      h: '玩家 ID',
      html: `<ul class="tight">
<li>首次遊玩前簽發 <code>MB-</code> 加 32 位十六進制字元的持久公開 ID，作為已儲存月之門與殿堂紀錄的名稱。</li>
<li>關聯後保持不變：原訪客關聯 Google 後，同一 ID 與同一檢查點歸屬繼續有效。</li>
<li>登出會在裝置上啟用全新訪客 ID，原 ID 與存檔繼續保留；用同一提供方重新登入則回到該帳號的 ID 與保留的存檔。因此一次安裝隨時間可能留下多個 ID。</li>
<li>聯絡支援時，請附上遊戲帳號畫面中顯示的玩家 ID。</li>
</ul>`,
    },
    {
      id: 'cloud-saves',
      num: '4',
      h: '雲存檔',
      html: `<ul class="tight">
<li>已登入帳號擁有一個帶版本號的非公開存檔，保存其進度(輪次、英雄、遺物、成長、分數)。</li>
<li>先落盤再後台上傳。</li>
<li>存檔不含購買或餘額紀錄。</li>
<li>下載須通過完整檢查才會安裝；不一致的雲端副本等待玩家選擇保留哪一側。</li>
<li>已登入帳號還持有一條非公開出勤紀錄（上次領取時間），用於限定免費繼續金幣獎勵的間隔；它絕不會顯示在殿堂中。</li>
<li>在手機上，可在設定中開啟本地提醒，在下次簽到幣可領取時通知您。通知根據上次簽到時間在裝置上安排，不包含帳號資訊、權杖或個人資料，也不會直接發放金幣。在設定中關閉後，所有已安排的提醒都會取消。通知在您離開期間大約每十二小時重複一次，最多安排24天的通知，每次開啟遊戲時都會重新整理。</li>
</ul>`,
    },
    {
      id: 'hall',
      num: '5',
      h: '殿堂榜',
      html: `<ul class="tight">
<li>殿堂按玩家 ID 保存一條最佳紀錄(玩家 ID、英雄、分數、進度、應用版本、更新時間，以及已認領時的帳號公開遊戲名)。</li>
<li>讀取公開，僅歸屬帳號可寫，分數只增不減，名次由分數推導，同分同名次。</li>
<li>每個帳號可認領一個 2–12 字的永久公開名：字母、數字或中日韓文字。認領需要連線；認領後，該名會顯示在所有裝置的殿堂紀錄中。公開名不可改名，也不可轉移到其他帳號。</li>
<li>該名是遊戲名而非真實姓名，是殿堂紀錄中唯一的名稱。殿堂紀錄不含信箱、帳號參照、權杖或存檔。</li>
</ul>`,
    },
    {
      id: 'deletion',
      num: '6',
      h: '刪除',
      html: `<ul class="tight">
<li>在遊戲的帳號設定中刪除雲帳號。刪除先以一次已驗證的步驟同時清除殿堂紀錄、已認領的名稱與冒險者紀錄、出勤紀錄、雲存檔、預留與資料；確認後再刪除登入本身。</li>
<li>iOS 上刪除 Apple 關聯帳號時，可能要求重開 Apple 登入頁重新確認。</li>
<li>登出會結束登入工作階段並切換到全新訪客 ID；在裝置或雲端都不刪除任何內容。</li>
<li>刪除雲帳號會清除其雲端紀錄與登入，以及其本地旅程存檔檔案和裝置上的帳號綁定；其他帳號的本地存檔，以及購買、Vault、設定等單獨的裝置檔案會繼續保留。</li>
<li>帳號、名稱、檢查點、出勤與殿堂紀錄沒有預設的自動到期：保留至帳號刪除為止。</li>
<li>也可以寫信到 <a href="${mailto}">${SUPPORT_EMAIL}</a>，請求查閱、更正或刪除本人資訊。請附上玩家 ID。</li>
<li>支援請求經玩家 ID 與紀錄核對；涉及購買紀錄的刪除請求會轉交給購買驗證處理方。</li>
</ul>`,
    },
    {
      id: 'guests',
      num: '7',
      h: '訪客與離線',
      html: `<ul class="tight">
<li>訪客可離線以純本機訪客遊玩，不會顯示為已註冊雲帳號。</li>
<li>後台註冊失敗或版本未設定登入，遊玩都會繼續。未設定登入的版本不嘗試註冊，也不報錯。</li>
<li>登入、雲存檔、殿堂、出勤領取、商店與購買驗證需要網路連線。</li>
</ul>`,
    },
    {
      id: 'analytics',
      num: '8',
      h: '分析',
      html: `<ul class="tight">
<li>玩法分析是可選的。首次開始遊戲時會詢問，未經同意不會傳送任何內容。你可以隨時在設定中開啟或關閉，拒絕不會影響遊戲和獎勵。</li>
<li>同意後，遊戲會傳送遊玩方式的紀錄：開啟遊戲，以及是否為當天、當週、當月首次開啟；選擇的英雄、遺物和強化；到達的夜晚和地點；單局的時長、分數和結果；首次同意的日期，以及 1 天、7 天、30 天後是否回來；應用程式版本、裝置類型（如 Android、iOS）、語言和時間。</li>
<li>不會傳送姓名、玩家 ID、帳號、電子郵件、購買紀錄、廣告識別碼或裝置識別碼。紀錄只帶有每次啟動遊戲和每局開始時重新產生的臨時編號。</li>
<li>紀錄保存在 Convex（<a href="${LINKS.convexPrivacy}">隱私權政策</a>）提供的美國伺服器上，90 天後刪除。建立連線時 Convex 會處理你的 IP 位址，但不會存入遊戲紀錄。</li>
<li>僅用於找出並改善遊戲中過難的地方，不用於廣告或追蹤，也不會出售。</li>
<li>關閉後，會立即刪除尚未傳送的紀錄和裝置上保存的分析資訊。已傳送的紀錄無法對應到個人，因此不能單獨找出刪除，會在 90 天後刪除。</li>
</ul>`,
    },
    {
      id: 'purchases',
      num: '9',
      h: '購買',
      html: `<ul class="tight">
<li>商店收據經 <a href="${LINKS.iapkitDocs}">IAPKit 購買驗證服務</a>核驗。核驗會傳送商店與商品資訊，以及收據或權杖(Apple 簽章 JWS 或 Google 購買權杖)。</li>
<li>其驗證紀錄可能保留交易與訂單識別碼、商店回應、請求 IP、驗證結果與處理時間。處理用於權益授予、恢復與撤銷、退款、防詐欺與去重、診斷及服務統計。</li>
<li>為服務統計，IAPKit 可能向 Mixpanel 傳送專案首次有效收據事件與商店種類；該事件不含購買權杖、交易 ID 與 IP。Convex 提供 IAPKit 的基礎設施。相關政策：<a href="${LINKS.iapkitPrivacy}">IAPKit</a>、<a href="${LINKS.convexPrivacy}">Convex</a>、<a href="${LINKS.mixpanelPrivacy}">Mixpanel</a>。上述第三方服務統計獨立於遊戲的可選玩法分析；後者須在設定中啟用才會運作。</li>
<li>應用程式與開發者不會收到付款卡資訊或商店帳號密碼。金鑰、簽章與購買權杖不出現在紀錄或錯誤訊息中。</li>
<li>商店側的購買處理遵循各商店自己的政策：<a href="${LINKS.applePrivacy}">Apple</a>、<a href="${LINKS.googlePrivacy}">Google</a>。</li>
</ul>`,
    },
    {
      id: 'support-requests',
      num: '10',
      h: '支援請求的處理',
      html: `<ul class="tight">
<li>寫信聯絡支援時，為解決請求，會與郵件服務提供方共同處理您的信箱地址、留言內容及您主動添加的附件。</li>
<li>支援請求僅在解決請求與履行法定義務所需期間保留。</li>
<li>涉及購買時，支援只索取定位紀錄所需的最少訂單資訊，從不索取完整收據、密碼或驗證碼。</li>
<li>提供方為恢復、退款、防詐欺、統計、會計與法定義務，在必要範圍內保留驗證紀錄；不承諾統一的到期刪除。</li>
<li>法律要求保留的紀錄可以繼續保留；涉及處理方所持紀錄的請求可以轉交處理方。</li>
<li>支援請求與上述核驗可能在您所在國家之外處理。</li>
</ul>`,
    },
    {
      id: 'changes',
      num: '11',
      h: '政策變更',
      html: `<p>資訊處理方式變化時，本頁會更新。</p>
<p>生效日期：2026年12月26日</p>`,
    },
  ],

  supportTitle: '支援 — 月光烽火',
  supportLede: '購買、帳號、存檔與殿堂的協助。',
  supportSections: [
    {
      id: 'contact',
      num: '1',
      h: '聯絡我們',
      html: `<ul class="tight">
<li>請把玩家 ID(<code>MB-</code>&#8230;，顯示在遊戲帳號畫面中)、裝置型號和遇到的問題寄到 <a href="${mailto}">${SUPPORT_EMAIL}</a>。</li>
<li>不要傳送密碼、購買權杖或驗證碼。</li>
<li>Bug 也可以回報到 <a href="${LINKS.issues}">GitHub Issues</a>。</li>
</ul>`,
    },
    {
      id: 'restore',
      num: '2',
      h: '恢復購買',
      html: `<ul class="tight">
<li>用購買時的 Apple 或 Google Play 帳號，點商店最下方的「恢復購買」。</li>
<li>已使用的繼續金幣不能恢復。</li>
<li>只登入遊戲不會恢復購買。</li>
</ul>`,
    },
    {
      id: 'saves',
      num: '3',
      h: '存檔',
      html: `<ul class="tight">
<li>訪客進度只保存在本機，重裝或更換裝置後會遺失。</li>
<li>用 Google 或 Apple 登入後，可以在其他裝置上找回存檔與殿堂紀錄。</li>
<li>本機與雲端的存檔不同時，遊戲會詢問使用哪一個。</li>
</ul>`,
    },
    {
      id: 'refunds',
      num: '4',
      h: '退款',
      html: `<ul class="tight">
<li>在 Apple 購買：<a href="${LINKS.appleRefund}">回報問題</a></li>
<li>在 Google Play 購買：<a href="${LINKS.googleRefund}">退款協助</a></li>
<li>退款後只會移除該商品。</li>
</ul>`,
    },
    {
      id: 'offline',
      num: '5',
      h: '離線',
      html: `<ul class="tight">
<li>遊戲可以離線遊玩。</li>
<li>購買、登入、雲存檔與殿堂需要連線。</li>
</ul>`,
    },
  ],

  termsTitle: '使用條款 — 月光烽火',
  termsLede: '與遊戲中顯示的使用條款一致。',

  footerContact: '聯絡',
  footerRights: '\u00a9 2026 Hyo Jang, Hyo Dev',
};
