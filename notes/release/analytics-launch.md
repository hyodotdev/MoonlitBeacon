# Turning game analytics on

Everything here is prepared and **nothing is on**: no server exists, the live privacy page says
analytics are off, and a build without `ingest_url` never asks a player and never sends.

Each step marked **yes** needs the owner's own go-ahead for that step. The order matters: the
policy and the store answers must describe the build that players receive.

## What the owner will see

`pnpm analytics:dashboard` writes `builds/analytics/index.html`: people a day, a week and a month,
by version and platform, the night where runs end, heroes, returns after 1, 7 and 30 days, and the
latest store numbers beside them. Only players who agreed are in it, and only from after the moment
they agreed. The question comes with the first start of the game, before the first run, so the first
run of a new player is in it. Whoever updates from an earlier version is asked at their next start.
Do not turn the question into a line of the policy: App Store guideline 5.1.1(ii) wants consent for
usage data even when it is anonymous, and an easy way to take it back.

People are counted without telling them apart. The game remembers, on the device only, the last day
it was opened, and marks the first open of a day, a week and a month. The marks add up.

## Steps

1. **yes** — Create a Convex team of its own on the **Free** plan, and in it a project. Why its own
   team: [`services/analytics/README.md`](../../services/analytics/README.md#what-it-protects-and-what-it-cannot).
   Keep the region US East; the policy text below names the United States. The command asks for the
   sign-in, the team and the project, and links this folder to it:

   ```bash
   pnpm --dir services/analytics exec convex dev --once --configure new --dev-deployment cloud
   ```

2. **yes** — Deploy. Nothing is collected yet, `INGEST_ENABLED` is unset.

   ```bash
   pnpm --dir services/analytics exec convex deploy
   ```

   Then cap it, so that a flood of requests stops this server for the day instead of using up the
   month (25,000 a day stays under the free million; 3,000 events need about 6,000):

   ```bash
   pnpm --dir services/analytics exec convex deployment usage-limits set --prod --metric functionCalls --window day --type disable --limit 25000
   ```

3. Check the live address: `503` for a good event, `404` for a `GET`.
4. **yes** — Open it, then check again: `200` for a good event, the same one again stored once,
   `400` for one with an extra field. Delete the test events in the Convex dashboard.

   ```bash
   pnpm --dir services/analytics exec convex env set INGEST_ENABLED true --prod
   ```

5. In `firebase.cfg` of the release build, outside the repository, next to the existing key:

   ```ini
   [analytics]
   enabled=true
   ingestion_hardened=true
   ingest_url="https://<deployment>.convex.site/v1/events"
   ```

6. On a real Android phone and a real iPhone, with the release candidate: no request before
   agreeing or after refusing, events after agreeing, none after withdrawing, and play without a
   connection goes on and is sent once later.
7. **yes** — Put the policy text below into the five files of `apps/player-care/content/`, section
   `analytics`, rebuild, check and deploy the player-care site.
8. **yes** — Change the store answers below and submit the build.
9. Afterwards close the unused way in: `analytics_events_v1` in `firestore.rules` still lets anyone
   create a document of the right shape. Set it to `allow create: if false`, change the "valid
   create" case in `tests/cloud-rules/` with it, and deploy the rules (**yes**).

**Turning it off** at any time, without a new build: `convex env remove INGEST_ENABLED --prod`. The
game then keeps at most 200 events for 14 days on the device and drops them.

## Privacy policy, section 8

`${LINKS.convexPrivacy}` is already defined in `content/shared.mjs`.

### ko

```html
<ul class="tight">
<li>게임플레이 분석은 선택입니다. 게임을 처음 시작할 때 묻고, 동의하지 않으면 아무것도 보내지 않습니다. 설정에서 언제든 켜거나 끌 수 있으며, 거절해도 게임과 보상은 달라지지 않습니다.</li>
<li>동의하면 게임을 어떻게 했는지를 보냅니다. 게임을 연 것과 그날·그 주·그달에 처음 연 것인지, 고른 영웅·유물·강화, 도달한 밤과 장소, 한 판의 길이·점수·결과, 처음 동의한 날과 그로부터 1일·7일·30일 뒤에 다시 왔는지, 앱 버전, 기기 종류(Android·iOS 등), 언어, 시각입니다.</li>
<li>이름, 플레이어 ID, 계정, 이메일, 구매 내역, 광고 식별자나 기기 식별자는 보내지 않습니다. 기록에는 게임을 켤 때와 한 판을 시작할 때마다 새로 만드는 임시 번호만 붙습니다.</li>
<li>기록은 Convex(<a href="${LINKS.convexPrivacy}">개인정보 처리방침</a>)가 제공하는 미국 소재 서버에 저장하고 90일 뒤에 지웁니다. 연결 과정에서 Convex가 IP 주소를 처리하지만, 게임 기록에는 저장하지 않습니다.</li>
<li>게임의 어려운 곳을 찾고 고치는 데에만 쓰며, 광고나 추적에 쓰지 않고 팔지 않습니다.</li>
<li>끄면 아직 보내지 않은 기록과 기기에 둔 분석 정보를 바로 지웁니다. 이미 보낸 기록은 누구의 것인지 알 수 없어 따로 찾아 지울 수 없고, 90일이 지나면 지워집니다.</li>
</ul>
```

### en

```html
<ul class="tight">
<li>Gameplay analytics are optional. The game asks when you first start it and sends nothing unless you agree. You can switch this on or off in Settings at any time, and refusing changes nothing about the game or its rewards.</li>
<li>If you agree, the game sends how it was played: that it was opened and whether that was the first time that day, week or month; the heroes, relics and upgrades chosen; the nights and places reached; the length, score and outcome of a run; the day you first agreed and whether you came back 1, 7 or 30 days later; the app version, the kind of device (such as Android or iOS), the language and the time.</li>
<li>It never sends your name, player ID, account, email, purchases, advertising ID or device ID. Records carry only temporary numbers, made anew each time the game starts and each time a run begins.</li>
<li>Records are stored on servers in the United States provided by Convex (<a href="${LINKS.convexPrivacy}">privacy policy</a>) and deleted after 90 days. Convex handles your IP address to make the connection; it is not stored with the game's records.</li>
<li>They are used only to find and fix the hard parts of the game. They are not used for advertising or tracking, and they are not sold.</li>
<li>Switching it off deletes unsent records and the analytics data kept on your device at once. Records already sent cannot be traced to you, so they cannot be picked out; they are deleted after 90 days.</li>
</ul>
```

### ja

```html
<ul class="tight">
<li>ゲームプレイ分析は任意です。最初にゲームを始めるときにお聞きし、同意しない限り何も送信しません。設定でいつでもオン・オフでき、断ってもゲームや報酬は変わりません。</li>
<li>同意すると、遊び方の記録を送信します。ゲームを開いたことと、それがその日・その週・その月の最初かどうか、選んだ英雄・遺物・強化、到達した夜と場所、1回の長さ・スコア・結果、最初に同意した日とその1日・7日・30日後に戻ったかどうか、アプリのバージョン、端末の種類（Android・iOSなど）、言語、時刻です。</li>
<li>名前、プレイヤーID、アカウント、メールアドレス、購入履歴、広告識別子、端末識別子は送信しません。記録には、ゲームの起動時と1回の開始時ごとに新しく作る一時的な番号だけが付きます。</li>
<li>記録はConvex（<a href="${LINKS.convexPrivacy}">プライバシーポリシー</a>）が提供する米国のサーバーに保存し、90日後に削除します。接続の際にConvexがIPアドレスを処理しますが、ゲームの記録には保存しません。</li>
<li>ゲームの難しい箇所を見つけて直すためだけに使い、広告や追跡には使わず、販売もしません。</li>
<li>オフにすると、未送信の記録と端末内の分析情報をすぐに削除します。送信済みの記録は誰のものか特定できないため個別に削除できず、90日後に削除されます。</li>
</ul>
```

### zh-Hans

```html
<ul class="tight">
<li>玩法分析是可选的。首次开始游戏时会询问，未经同意不会发送任何内容。你可以随时在设置中开启或关闭，拒绝不会影响游戏和奖励。</li>
<li>同意后，游戏会发送游玩方式的记录：打开游戏，以及是否为当天、当周、当月首次打开；选择的英雄、遗物和强化；到达的夜晚和地点；单局的时长、分数和结果；首次同意的日期，以及 1 天、7 天、30 天后是否回来；应用版本、设备类型（如 Android、iOS）、语言和时间。</li>
<li>不会发送姓名、玩家 ID、账号、邮箱、购买记录、广告标识符或设备标识符。记录只带有每次启动游戏和每局开始时重新生成的临时编号。</li>
<li>记录保存在 Convex（<a href="${LINKS.convexPrivacy}">隐私政策</a>）提供的美国服务器上，90 天后删除。建立连接时 Convex 会处理你的 IP 地址，但不会存入游戏记录。</li>
<li>仅用于找出并改进游戏中过难的地方，不用于广告或跟踪，也不会出售。</li>
<li>关闭后，会立即删除尚未发送的记录和设备上保存的分析信息。已发送的记录无法对应到个人，因此不能单独找出删除，会在 90 天后删除。</li>
</ul>
```

### zh-Hant

```html
<ul class="tight">
<li>玩法分析是可選的。首次開始遊戲時會詢問，未經同意不會傳送任何內容。你可以隨時在設定中開啟或關閉，拒絕不會影響遊戲和獎勵。</li>
<li>同意後，遊戲會傳送遊玩方式的紀錄：開啟遊戲，以及是否為當天、當週、當月首次開啟；選擇的英雄、遺物和強化；到達的夜晚和地點；單局的時長、分數和結果；首次同意的日期，以及 1 天、7 天、30 天後是否回來；應用程式版本、裝置類型（如 Android、iOS）、語言和時間。</li>
<li>不會傳送姓名、玩家 ID、帳號、電子郵件、購買紀錄、廣告識別碼或裝置識別碼。紀錄只帶有每次啟動遊戲和每局開始時重新產生的臨時編號。</li>
<li>紀錄保存在 Convex（<a href="${LINKS.convexPrivacy}">隱私權政策</a>）提供的美國伺服器上，90 天後刪除。建立連線時 Convex 會處理你的 IP 位址，但不會存入遊戲紀錄。</li>
<li>僅用於找出並改善遊戲中過難的地方，不用於廣告或追蹤，也不會出售。</li>
<li>關閉後，會立即刪除尚未傳送的紀錄和裝置上保存的分析資訊。已傳送的紀錄無法對應到個人，因此不能單獨找出刪除，會在 90 天後刪除。</li>
</ul>
```

## Store answers

Added to what is declared today, nothing removed. Compare with the live forms first: the wording of
the consoles changes.

**Google Play, Data safety**

| Data type | Collected | Shared | Processed ephemerally | Required | Purpose |
| --- | --- | --- | --- | --- | --- |
| App activity > App interactions | Yes | No | No | Optional | Analytics |
| App activity > Other actions (Google's example is gameplay) | Yes | No | No | Optional | Analytics, beside any purpose already declared |

Encrypted in transit: yes. Convex works for us as a service provider, which Google does not count
as sharing.

**App Store, App Privacy**

- Usage Data > Product Interaction: add the purpose **Analytics**. App Privacy takes one answer per
  data type on "linked to the user"; the cloud save already makes it linked, so that stays as it is.
  The analytics events themselves are not linked.
- Used for tracking: No. No App Tracking Transparency prompt.
