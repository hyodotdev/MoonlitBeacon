# Store-page copy

Release copy for Google Play, App Store, and itch.io is managed in one place.
Pass the length check below before pasting into a console.

```bash
node scripts/check-store-metadata.mjs
```

Record confirmed public support information in this document. Do not guess
seller address or legal confirmations. If any `TODO` below remains, hold
store-review submit.

## itch.io file info

| Item | Value |
| --- | --- |
| Title | 달빛 봉화 (Moonlit Beacon) |
| Version | 5.0.0 |
| Platform | Android (arm64-v8a, Android 7.0+) |
| File | `MoonlitBeacon-5.0.0.apk` |
| Category | Action · Arcade |
| Tags | `3d`, `top-down`, `survivor`, `roguelite`, `mobile`, `godot` |
| Price | Free |

Upload steps are in [checklist](./checklist.md) section 9.

## Google Play · App Store base metadata

As of 2026-07-30, Google Play allows 30 characters for the app name, 80 for
the short description, and 4,000 for the full description. App Store allows
30 characters each for app name and subtitle, 170 for promotional text,
4,000 for description, and 100 bytes for keywords. The source of the short
fields is [`store-localizations.csv`](./store-localizations.csv). Recheck
official limits at
[Google Play app settings](https://support.google.com/googleplay/android-developer/answer/9859152)
and
[App Store platform version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information).

| Item | Korean (`ko`) | English (`en-US`) |
| --- | --- | --- |
| App name | 달빛 봉화 | Moonlit Beacon |
| Google Play short description | 유물을 모아 무기를 키우고 봉화 셋을 밝혀 변화하는 수호자에 맞서세요 | Power up with relics, light three beacons, and face a changing Guardian |
| App Store subtitle | 봉화를 밝히는 무한 생존 액션 | Relic-powered survival |
| App Store promotional text | 나리가 사라졌고, 봉화를 끈 이는 우리 마을에 있습니다. 봉화를 밝히고 수호자를 잠재우며 서른 밤의 비밀을 풀어 보세요. 그다음 길은 끝이 없습니다. | Nari is gone and someone in our village put out the beacons. Light the road, lull the Guardians and solve thirty nights, then go on without end. |
| App Store keywords | 서바이벌,로그라이트,동화풍,액션,봉화,수호자,클라우드 | survival,roguelite,3d,action,beacon,guardian,cloud |

| Item | Japanese (`ja`) | Simplified Chinese (`zh-Hans`) | Traditional Chinese (`zh-Hant`) |
| --- | --- | --- | --- |
| App name | 月明かりの烽火 | 月光烽火 | 月光烽火 |
| Google Play short description | 遺物で武器を育て、三つの烽火を灯し、変化する守護者に挑もう | 收集遗物强化武器，点燃三座烽火，迎战不断变化的守护者 | 收集遺物強化武器，點燃三座烽火，迎戰不斷變化的守護者 |
| App Store subtitle | 烽火を灯すエンドレスサバイバル | 点燃烽火的无尽生存动作 | 點燃烽火的無盡生存動作 |
| App Store promotional text | ナリが消え、烽火を消した者はこの村にいる。烽火を灯し、守護者を眠らせ、三十夜の謎を解こう。その先の道に終わりはない。 | 娜莉不见了，熄灭烽火的人就在村里。点亮烽火，让守护者安睡，解开三十夜的谜。之后的路没有尽头。 | 娜莉不見了，熄滅烽火的人就在村裡。點亮烽火，讓守護者安睡，解開三十夜的謎。之後的路沒有盡頭。 |
| App Store keywords | サバイバル,ローグライト,3D,アクション,烽火,クラウド | 生存,类幸存者,3D,动作,烽火,守护者,云存档 | 生存,類倖存者,3D,動作,烽火,守護者,雲存檔 |

| Shared item | Value |
| --- | --- |
| Category | Games · Action |
| Ads | None |
| Account | Guest entry everywhere; Google/Apple sign-in where configured |
| In-app purchases | 7 non-consumables (permanent, restorable) + 3 consumable Continue Coins |
| Public ladder intro | Hall best board per player ID · local top 10 stays on-device |

Finished screenshots still show only the local ladder until a recapture is
authorized. Copy describes the Hall best board from the shipped code path
(`cloud_hall.gd` + `gate_hall_panel.gd`): one row per player ID with hero
and score, plus the on-device local top 10. Confirm `firebase.cfg`
inclusion and privacy answers against the actual submit build, and do not
market online competition or analytics in copy or images: optional
analytics stays disabled in the submit configuration.

### Values the actual seller fills before submit

- [x] Privacy-policy URL —
      `https://moonlitbeacon.hyo.dev/{locale}/privacy`
- [x] Customer-support URL —
      `https://moonlitbeacon.hyo.dev/{locale}/support`
- [x] Customer-support email — `hyo@hyo.dev`
- [x] After public URLs are locked, run `configure-store-contact.mjs`
      dry-run and an explicit apply so Korean, English, Japanese, Simplified
      Chinese, and Traditional Chinese links in game settings each open a
      real page.
      The site value is an HTTPS origin with no path, and the App Store
      manifest uses the same `MOONLIT_PUBLIC_SITE_URL` ·
      `MOONLIT_SUPPORT_EMAIL` pair.
- [x] App Review contact — Hyo Jang · phone in the password manager ·
      `hyo@hyo.dev`. Do not commit the phone number.
- [ ] Seller name/address and per-country legal notices — App Store Connect
      currently shows non-trader. Do not mark this item done or submit for
      review until the actual selling party finally confirms DSA status and
      per-country display duties.
- [x] App Store copyright — `2026 Hyo Jang`
- [ ] Re-audit Google Play Data safety answers for 4.0.0 accounts — this
      submit collects more than purchase-verification data even with
      analytics off: Firebase sign-in (anonymous guest plus configured
      Google/Apple), the public player ID, private account-to-ID
      ownership, checkpoint saves, Hall entries, and existing purchase
      verification. Audit collected/provider-processed data separately
      from publicly displayed fields (Hall rows show ID, hero, and score
      only). Email/profile processing follows SDK scopes and final native
      consent/build evidence — never assume it absent. Do not record
      final label answers here; the selling party sets them after the
      audit. Optional gameplay analytics stays a separate default-off
      feature whose shipped config must be inspected; its 90-day TTL
      never applies to account checkpoints.
- [ ] Re-audit App Store App Privacy labels for 4.0.0 accounts — same
      scope as the Data safety item above: account, save, Hall, and
      purchase-verification data are in play, and gameplay/account data
      must not be declared unlinked. Email/profile linkage follows SDK
      scopes and final native consent/build evidence. Do not record
      final label answers here; the selling party sets them after the
      audit. Analytics-purpose labels are added only if a later build
      turns protected analytics collection on.
- [ ] Before enabling protected analytics collection, disclose in the
      5-language privacy policy: optional consent, allowed event categories,
      anonymous play metrics excluding permanent IDs/names/purchase IDs, max
      200-item · 14-day offline queue, 90-day server TTL, and local deletion
      on withdraw.
- [ ] Deploy `firestore.rules` · `firestore.indexes.json` · TTL remotely.
      Schema checks on public create alone do not stop spam/cost attacks, so
      inject a release `firebase.cfg` with `ingestion_hardened=true` only
      after verifying App Check enforcement + valid tokens, or an
      authenticated quota collection proxy. Do not submit an analytics-
      enabled build until actual consent/deny/withdraw requests are
      confirmed on the later Android and iOS builds that first turn
      protected analytics on.

The App Store release manifest and Google Play local input manifest are work
products that only confirm readiness and integrity of copy, images, and
files. They do not prove DSA status, mainland-China game approval and sales-
region choice, contract/tax/privacy legal answers, or console
upload/submit/review completion.
Those items are recorded separately from the actual selling party's
confirmation and each console's remote state.

## Short blurb

```text
유물을 모아 무기를 키우고 봉화 셋을 밝혀 변화하는 수호자에 맞서세요
```

```text
Power up with relics, light three beacons, and face a changing Guardian
```

## Korean description

```text
등불마을의 신호지기 나리가 사라진 지 사흘. 남은 것은 쪽지 한 장뿐입니다. 길을 밝혀 두고, 주전자는 식지 않게 지켜 주세요.

한 순환에 봉화 셋을 밝혀 그녀의 길을 되찾으세요. 봉화마다 그 장소의 기억 — 오솔길 리본, 풀잎 풍경, 주전자, 눈 속 종, 종이배, 돌무지 렌즈 — 가 한 줄로 깨어납니다.
정령을 쓰러뜨리고, 그들이 남긴 달불씨와 유물로 무기를 키우세요.
봉화 셋을 밝히면 그 지형의 수호자가 깨어납니다. 수호자를 쓰러뜨려 전리품을 얻고,
현재 기록을 정산해 귀환할지 더 거센 다음 순환으로 들어갈지 직접 고르세요.
두 번째 순환부터 문은 두 갈래로 열립니다. 두 달빛 문이 가는 곳을 알려 주면,
길은 당신이 고릅니다.

밤 전체가 작은 3D 세계입니다. 길과 강, 등불 사이에서 영웅·정령·수호자를 만나세요.

■ 조작
우하단 대시 버튼을 제외한 화면 어디든 누르면 이동 스틱이 그 자리에 생깁니다.
공격은 가까운 정령을 향해 자동으로 나갑니다. 위험할 때 우하단 버튼을 눌러
걷던 방향으로 대시하세요.

■ 전투와 성장
정령이 남긴 불씨 열 개를 모으면 6.5초 동안 월광이 각성해 모든 무기가 강해집니다.
처치가 쌓여 레벨이 오르면 유물 셋 중 하나를 고릅니다. 같은 유물을 다시 골라
베기, 월륜, 달빛 고리와 파문을 계속 강화할 수 있습니다.
같은 공격 경로의 서로 다른 효과 두 종류를 모으면 먼저 공명이 열려 대시 뒤 다음
공격 한 번이 달라집니다. 더 투자하면 추적 유성우, 360도 만월참, 대시 경로를 베는
월영무로 진화합니다. 카드와 HUD가 각 경로의 남은 재료를 알려 줍니다.
순환이 쌓일수록 새 스킬 아홉 가지가 열립니다. 수호자와 정령은 느린
탄막을 뿌립니다. 그 사이를 헤치며 나아가세요.
다쳤을 때는 달빛 이슬로 회복하고, 맞아서 떨어뜨린 폭죽은 다시 주워 되찾으세요.
일반 이슬은 전장 전체에서 12초에 한 번만 떨어집니다. 하트가 한 칸이고 전장에
이슬이 없을 때 정예를 쓰러뜨리면 구제 이슬 하나가 보장됩니다.

■ 길 밖의 즐거움
지형마다 길에서 벗어난 곳에 무언가가 있습니다. 달 상자, 이빨을 드러내고 달아나는
상자, 하트를 바치면 유물을 주는 제단, 물약 수레, 그리고 쫓아가 잡는 달토끼.
맞기 직전에 대시하면 달걸음으로 밤이 느려지고 다음 공격이 강해집니다.

■ 봉화와 수호자
봉화 곁에 1.3초 서 있으면 불을 어떻게 붙일지 고릅니다. 얌전히 붙이면 싸움 없이 바로
켜지고, 활활 피우면 6.5초 동안 몰려오는 정령을 막는 대신 폭죽과 불씨를 받습니다.
한 순환의 봉화 셋을 모두 활활 피우면 수호자 전리품을 두 단계 받습니다.
앞의 두 봉화는 월광을 채우고 다음 지형으로 가는 달빛 문을 엽니다. 추격대를 뚫고
다음 지형으로 오가세요. 세 번째 봉화는 지형마다 다른 수호자를 부릅니다.
수호자를 쓰러뜨리면 세 공격 경로 중 하나를 강화하고 체력이 한 칸 회복됩니다.
봉화를 켤 때마다 밤은 푸른 새벽과 여명을 지나 낮으로 밝아집니다.

■ 이야기
「달이 지는 까닭」, 열 막 서른 밤. 나리는 사흘 전 쪽지 한 장을 남기고 사라졌고, 봉화를
끈 이는 우리 마을 안에 있습니다. 수호자를 하나 잠재울 때마다 이야기가 한 밤 나아가고,
밤마다 물음이 하나 남습니다. 지금 고른 영웅도 용의자입니다. 쓰러져도 지나온 밤은 남고,
막이 끝날 때마다 다음 판을 돕는 작은 힘이 열립니다. 서른 밤 뒤에는 잊힌 길의 이야기가
끝없이 이어집니다. 모든 대화는 건너뛸 수 있고 연대기에서 다시 읽을 수 있습니다.

■ 기록과 다음 판
수호자 뒤마다 점수와 조각을 정산해 귀환하거나 다음 순환을 고릅니다. 8순환 귀환은
정식 승리이며, 원하면 지도 밖 잊힌 길을 찾아 계속할 수 있습니다. 그곳에서는 심층을
세고, 지형마다 징조가 걸리고, 수호자는 새로운 변이를 얻습니다. 밤은 끝없이 거세지고
한 순환을 더 닫을 때마다 점수도 더 크게 오릅니다.
완료한 순환, 밝힌 봉화, 생존 시간, 레벨과 처치로 점수와 S~D 랭크를 계산합니다.
죽어도 달빛 조각을 얻어 영구 은혜 6종을 올릴 수 있습니다. 달빛 제단에서는 3D
영웅 6명의 고유한 색과 공격 연출을 미리 볼 수 있습니다.
관문에서는 저장된 이야기를 영웅·유물·성장과 함께 이어하고, 계정의 클라우드
사본에 닿을 때는 어느 쪽을 쓸지 먼저 보여 주고 고릅니다. 전당은 플레이어
ID마다 최고 영웅과 점수를 한 줄로 보여 주며, 최고 기록과 로컬 상위 10개는
기기에 남습니다.

■ 언어
한국어, 영어, 일본어, 중국어 간체와 번체를 지원합니다. 설정에서 그 자리에서
바꿉니다.

■ 선택형 인앱 구매
스토어 배포본에는 한 번 구매하면 영구히 소유하고 복원할 수 있는 선택형 인앱 구매
7종이 있습니다. 달빛 후원자, 영웅 5명의 개별 해금, 봉화 색상 꾸러미입니다. 유료 영웅은
각자 다른 색·투사체·충돌 연출과 플레이 감각을 주는 균형형 대안입니다. 가격 차이는
캐릭터 디자인과 연출 스타일 차이이며 전투력 등급이 아닙니다. 무료 달빛 파수꾼만으로
모든 지형·수호자·순환을 플레이할 수 있습니다. 봉화 색상은 전투 수치에 영향이 없습니다.
소모성 이어하기 코인은 1개·5개·10개 묶음입니다. 코인 하나를 쓰면 쓰러진 자리에서
점수·레벨·유물을 유지하고 이어가며, 사용한 코인은 복원되지 않습니다. 검증과 consume
처리가 끝나면 같은 묶음을 다시 살 수 있습니다.

기본 플레이와 로컬 기록은 게스트로 오프라인에서도 동작합니다. 스토어 상품 조회,
구매와 구매 검증, 로그인과 클라우드 저장, 전당에는 인터넷 연결이 필요합니다.
게스트 입장은 언제나 가능하고, Google/Apple 로그인은 준비된 기기에서만
보입니다. 광고는 없습니다.
```

## English description

```text
Nari, signal keeper of Lantern Hollow, has been gone for three days. Light the road — and keep the kettle warm.

Light three beacons a Wave to take back her trail across six places. Each beacon restores its place's memory — ribbons, chimes, kettle, bell, boat, lens — with one line. Grow weapons with embers and relics, wake that Guardian, then cash out or face a fiercer Wave. From Wave 2 each gate is a fork: two gates name their destinations.

■ Controls
Touch anywhere except the bottom-right dash button and a movement stick appears there.
Attacks target nearby spirits automatically. Press Dash to burst where you move.

■ Combat and growth
Collect ten spirit embers to awaken Moonfire for 6.5 seconds and empower every weapon.
Scatter spirits to level up and choose one of three relics. Stack the same relic to grow
slash, discs, orbiting rings, and ripples.
Two effects on one route unlock Resonance; invest further for homing Starfall, 360-degree
Full Moon, or Moon Dance along your dash.
Nine skills join the level-up cards as the Waves pass. Weave through slow, readable
bullets.
Moon Dew heals; a core knocked loose can be reclaimed. Dew shares a 12-second cooldown;
at one heart, an elite guarantees one rescue Dew when none is on the field.

■ Off the road
Every region hides something: a moon chest, a chest with teeth, an altar that trades a
heart for a relic, a potion cart, and a moon rabbit to chase. Dash just before a blow for a Moonstep: the night slows and your
next strike is a heavy one.

■ Beacons and the Guardian
Stand by a beacon for 1.3 seconds, then light it gently or make it roar. A roaring fire
must be held for 6.5 seconds and pays in fireworks and embers. Three of them earn two
Guardian tiers. The first two beacons open Moon Gates; the third summons the Guardian.
Defeat it for one of three routes and one heart. Each Wave starts in a rotated region.

■ Story
"Why the Moon Sets": thirty nights in ten acts. Whoever put out the beacons lives in our
own village. Each Guardian you lull is one night of the
story, each night leaves a question, and the hero you play is a suspect too. Nights stay
yours when you fall. After the thirtieth, the Forgotten Road tells new tales without end.

■ Records and the next run
After each Guardian, cash out or continue. Wave 8 is a formal victory; past the map
the count is Depth, with omens, new mutations and a night that never stops getting harder;
each Wave pays more than the last.
Completed Waves, lit beacons, survival time, level, and spirits scattered set score and
S–D rank. Every run grants Moon Shards for six permanent boons. Moonlit Shrine lets you
preview six 3D heroes with distinct colors and attack effects.
The gate resumes your saved checkpoint. With a cloud account your best hero and score
join the Hall under your player ID; the local top 10 stays on the device.

■ Language
Korean, English, Japanese, Simplified Chinese, and Traditional Chinese.
Switch language in Settings without restarting.

■ Optional in-app purchases
Store builds include seven optional, restorable non-consumable purchases: Moonlit
Supporter, five individually unlocked heroes, and Lantern Colors. Paid heroes are
balanced sidegrades with distinct character art, projectile colors, motion, and impact
effects. Price differences reflect visual style, not combat power tiers. The free
Moonlit Warden can play every region, Guardian, and Wave. Lantern Colors is cosmetic.
Three consumable Continue Coin packs grant 1, 5, or 10 coins. Spending one resumes at
the spot where you fell while keeping score, level, and relics. Spent coins are not
restored, and each pack can be purchased again after verification and consumption.

Core play and local records work offline as a guest. Loading store products,
purchasing, purchase verification, sign-in, cloud saves, and the Hall require
an internet connection. Guest entry is always available; Google/Apple sign-in
appears only where configured. There are no ads.
```

## Japanese description

```text
灯の里の信号守りナリが消えて三日。残されたのは書き置き一枚だけ。道を灯して、やかんは冷まさないでください。

一巡に三つの烽火を灯して彼女の足跡を取り戻しましょう。烽火ごとにその場所の記憶 — 小道のリボン、草むらの風鈴、やかん、雪の下の鐘、紙の舟、石積みのレンズ — が一言で目覚めます。
精霊を倒し、残された月の火種と遺物で武器を育てましょう。
三つの烽火を灯すと、その地域の守護者が目覚めます。守護者を倒して戦利品を受け取り、
現在の記録を精算して帰還するか、より激しい次の巡へ進むかを選びましょう。
二巡目からは門が二つに分かれます。二つの月の門が行き先を示し、進む道は
あなたが選びます。

夜がまるごと小さな3Dの世界に。道と川と灯りのあいだで、英雄・精霊・守護者が待っています。

■ 操作
右下のダッシュボタン以外なら、画面のどこに触れてもその場所に移動スティックが
現れます。攻撃は近くの精霊へ自動で放たれます。危険な時は右下のボタンを押し、
移動方向へダッシュしてください。

■ 戦闘と成長
月の火種を10個集めると、6.5秒間「月光覚醒」が発動し、すべての武器が強化されます。
撃破でレベルを上げ、三つの遺物から一つを選択。同じ遺物を重ねれば、斬撃、月輪、
月光の輪と波紋を段階的に強くできます。
同じ攻撃経路で異なる効果を二つ集めると、まず共鳴が開き、ダッシュ後の次の攻撃が
一度だけ変化します。さらに育てると、追尾する流星雨、360度を斬る満月斬り、
ダッシュの軌跡を斬る月影舞へ進化します。
巡を重ねるほど、新しいスキル九つが開きます。守護者と精霊は遅い弾を放ちます。
その弾幕の間を縫って進みましょう。
傷ついた時は月露で回復し、被弾で落とした花火はすぐなら拾い直せます。
通常の月露は戦場全体で12秒のドロップ間隔があります。残り体力が1で、戦場に
月露がない時だけ、精鋭を倒すと救済の月露が一つ確定します。

■ 道の外の楽しみ
どの地域にも、道をそれた場所に何かがあります。月の箱、牙をむいて逃げる箱、
ハートを捧げると遺物をくれる祭壇、薬の荷車、そして追いかけて捕まえる月うさぎ。
当たる直前にダッシュすると月渡り。夜が遅くなり、次の一撃が重くなります。

■ 烽火と守護者
烽火のそばに1.3秒立つと、火のつけ方を選べます。そっとつければすぐに灯り、大きく
燃やすと6.5秒守りきる代わりに花火と火種がもらえます。三つすべてに成功すると
守護者の戦利品が二段階になります。最初の二つは月の門を開き、三つ目は地域ごとに
異なる守護者を呼び出します。守護者を倒すと攻撃経路を一つ強化し、体力を1回復します。
巡ごとに開始地域と襲撃が変わり、敵はさらに強くなります。烽火を灯すたび、夜は
蒼い夜明けと暁を経て昼へ移り変わります。

■ 物語
「月がしずむわけ」、全十幕三十夜。ナリは書き置き一枚を残して消え、烽火を消した者は
この村の中にいる。守護者をひとり眠らせるたびに物語は一夜進み、夜ごとに謎がひとつ残る。
あなたが選んだ英雄も容疑者のひとり。倒れても越えた夜は消えず、幕が終わるたびに次の
挑戦を助ける小さな力が開く。三十夜のあとは、忘れられた道の物語が果てなく続く。

■ 記録と次の挑戦
守護者を倒すたびに、スコアと欠片を精算して帰還するか、次の巡へ進むかを選びます。
第8巡で帰還すると正式勝利となり、その後も望めば地図の外の忘れられた道へ進めます。
そこでは深層を数え、前兆がかかり、守護者は新たな変異を得ます。夜は果てなく激しくなり、
巡をひとつ越えるごとに得られる点も大きくなります。
巡の数、烽火、生存時間、レベル、撃破数からスコアとS〜Dランクを算出します。
倒れても月光の欠片を獲得し、六つの永続加護を強化できます。月光の祭壇では、
色と攻撃演出が異なる3Dの英雄六人を購入前に確認できます。
関門では英雄・遺物・成長とともに保存場所から再開できます。クラウドの
アカウント保存に届く時は、最良の英雄とスコアがプレイヤーIDとともに
殿堂の掲示板に並び、自己ベストとローカル上位10件は端末に保存されます。

■ 言語
韓国語、英語、日本語、簡体字中国語、繁体字中国語に対応。設定から再起動せずに
切り替えられます。

■ 任意のアプリ内購入
ストア版には、購入を復元できる任意の買い切り型アプリ内購入が7種類あります。
月明かりの支援者、英雄5人の個別解放、烽火カラーパックです。有料英雄は色・弾道・
着弾演出と遊び方が異なる性能均衡型の選択肢です。価格差はキャラクターデザインと
演出スタイルの差であり、強さの段階ではありません。無料の月光の番人だけで全地域、
守護者、巡を遊べます。烽火の色は戦闘性能を変えません。
消耗型のコンティニューコインは1枚・5枚・10枚の3種類です。1枚使うと、スコア・
レベル・遺物を維持して倒れた場所から再開できます。使用済みコインは復元されず、
検証と消費処理の完了後は同じ商品を再購入できます。

基本プレイとローカル記録はゲストとしてオフラインでも動作します。商品の読み込み、
購入、購入確認、ログイン、クラウド保存と殿堂にはインターネット接続が必要です。
ゲスト入場はいつでも可能で、Google/Appleログインは対応した端末にだけ
表示されます。広告はありません。
```

## Simplified Chinese description

```text
灯村的信号守望者娜莉已经三天不见，只留下一张字条。请点亮道路，别让炉上的水壶凉了。

每轮点亮三座烽火，找回她走过的路。每座烽火唤醒一处地方记忆 — 小径彩带、草丛风铃、水壶、雪下钟、纸船、石堆透镜 — 各留一句话。
击败精灵，用它们留下的月火种与遗物强化武器。
点燃三座烽火会唤醒当前区域的守护者。击败守护者取得战利品后，
选择结算当前记录返回，或前往更激烈的下一轮。从第二轮起，每道门都会分叉：
两扇月之门标出目的地，道路由你选择。

整个夜晚是一个小小的3D世界：在道路、河流与灯火之间，与英雄、精灵、守护者相遇。

■ 操作
触摸右下角冲刺按钮以外的任意位置，移动摇杆就会出现在那里。
攻击会自动瞄准附近的精灵。遇到危险时点击右下角按钮，向移动方向冲刺。

■ 战斗与成长
收集10个月火种，可让“月光觉醒”持续6.5秒并强化所有武器。
通过击败敌人升级，再从三件遗物中选择一件。重复选择相同遗物，
可以继续强化斩击、月轮、月光环与月光波纹。
在同一攻击路线收集两种不同效果，会先解锁共鸣，使冲刺后的下一次攻击变化一次。
继续投入后，可进化为追踪敌人的流星雨、360度满月斩，或沿冲刺轨迹斩击的月影舞。
随着轮次推进，九种新技能会在升级时出现。守护者与精灵会射出缓慢的子弹，
在弹幕中穿行。
受伤时可用月露恢复生命，被击中后掉落的烟花也能在限时内捡回。
普通月露在整个战场共享12秒掉落冷却。生命只剩1点且场上没有月露时，
击败精英才会保证掉落1个月露。

■ 大路之外
每片区域的路旁都藏着些什么：月亮宝箱、露出尖牙逃跑的箱子、献上一颗心换取遗物的祭坛、
药水推车，还有等你去追的月兔。
受击前一刻冲刺即可踏月，夜色变慢，下一击更重。

■ 烽火与守护者
在烽火旁站1.3秒，就能选择怎么点火。轻轻点燃马上就亮；烧得旺旺的要守住6.5秒，
但能得到烟花和火种。三座全部烧旺，守护者战利品会提升两级。
前两座开启月之门，第三座召唤区域守护者。击败后可强化一条攻击路线并恢复1点生命。
下一轮的起始区域与袭击会发生变化，敌人也会更加强大。
每点燃一座烽火，世界都会从夜晚经过蓝色黎明与破晓，逐渐亮至白昼。

■ 故事
《月亮为什么会落下》，十幕三十夜。娜莉留下一张字条便不见了，而熄灭烽火的人就在我们村里。每让一位守护者安睡，故事就前进一夜，每一夜都留下一个谜。你选的英雄也是嫌疑人。倒下也不会失去走过的夜晚，每一幕结束都会开启一份小小的力量。三十夜之后，被遗忘的路上还有讲不完的故事。

■ 记录与下一局
每次击败守护者后，可结算分数与碎片返回，或继续下一轮。第8轮返回是正式胜利，
也可以继续前往地图之外被遗忘的路。在那里以深度计数，每个区域带有一个预兆，
守护者会获得新的变异。夜晚会无止境地变得更加凶险，每多守住一轮，得分也越高。
完成轮数、点燃烽火、存活时间、等级与击败数将决定分数和S至D评级。
每局结束都会获得月光碎片，可升级六种永久祝福。月光祭坛可在购买前预览六名
3D英雄，他们拥有不同配色与攻击特效。
关口会带着英雄、遗物与成长从存档处继续。当云端账号可达时，最佳英雄与
分数会以玩家 ID 登上殿堂榜；个人最佳与本地前10名记录会保存在设备中。

■ 语言
支持韩语、英语、日语、简体中文和繁体中文，可在设置中即时切换，无需重启。

■ 可选内购
商店版本包含7项可选的一次性永久内购，均支持恢复购买：月光支持者、5名英雄的
单独解锁与烽火颜色包。付费英雄是平衡型替代玩法，拥有不同角色美术、弹道颜色、
运动与命中特效。价格差异代表视觉风格，不代表战斗力等级。免费的月光守望者可游玩
全部区域、守护者与轮次。烽火颜色只改变外观。
另有1枚、5枚和10枚三种消耗型继续游戏金币。每次使用一枚，可保留分数、等级与遗物，
从倒下之处继续。已使用的金币不可恢复；完成验证与消耗处理后可再次购买同一商品。

基础玩法与本地记录可以游客身份离线使用。加载商品、购买与购买验证、登录、
云存档与殿堂需要网络连接。游客入口始终可用，Google/Apple 登录只在已配置
的设备上显示。游戏没有广告。
```

## Traditional Chinese description

```text
燈村的信號守望者娜莉已經三天不見，只留下一張字條。請點亮道路，別讓爐上的水壺涼了。

每輪點亮三座烽火，找回她走過的路。每座烽火喚醒一處地方記憶 — 小徑綵帶、草叢風鈴、水壺、雪下鐘、紙船、石堆透鏡 — 各留一句話。
擊敗精靈，用它們留下的月火種與遺物強化武器。
點燃三座烽火會喚醒目前區域的守護者。擊敗守護者取得戰利品後，
選擇結算目前紀錄返回，或前往更激烈的下一輪。從第二輪起，每道門都會分叉：
兩扇月之門標出目的地，道路由你選擇。

整個夜晚是一個小小的3D世界：在道路、河流與燈火之間，與英雄、精靈、守護者相遇。

■ 操作
觸碰右下角衝刺按鈕以外的任意位置，移動搖桿就會出現在那裡。
攻擊會自動瞄準附近的精靈。遇到危險時點擊右下角按鈕，向移動方向衝刺。

■ 戰鬥與成長
收集10個月火種，可讓「月光覺醒」持續6.5秒並強化所有武器。
透過擊敗敵人升級，再從三件遺物中選擇一件。重複選擇相同遺物，
可以繼續強化斬擊、月輪、月光環與月光波紋。
在同一攻擊路線收集兩種不同效果，會先解鎖共鳴，使衝刺後的下一次攻擊變化一次。
繼續投入後，可進化為追蹤敵人的流星雨、360度滿月斬，或沿衝刺軌跡斬擊的月影舞。
隨著輪次推進，九種新技能會在升級時出現。守護者與精靈會射出緩慢的子彈，
在彈幕中穿行。
受傷時可用月露恢復生命，被擊中後掉落的煙花也能在限時內撿回。
普通月露在整個戰場共用12秒掉落冷卻。生命只剩1點且場上沒有月露時，
擊敗精英才會保證掉落1個月露。

■ 大路之外
每片區域的路旁都藏著些什麼：月亮寶箱、露出尖牙逃跑的箱子、獻上一顆心換取遺物的祭壇、
藥水推車，還有等你去追的月兔。
受擊前一刻衝刺即可踏月，夜色變慢，下一擊更重。

■ 烽火與守護者
在烽火旁站1.3秒，就能選擇怎麼點火。輕輕點燃馬上就亮；燒得旺旺的要守住6.5秒，
但能得到煙花和火種。三座全部燒旺，守護者戰利品會提升兩階。
前兩座開啟月之門，第三座召喚區域守護者。擊敗後可強化一條攻擊路線並恢復1點生命。
下一輪的起始區域與襲擊會發生變化，敵人也會更加強大。
每點燃一座烽火，世界都會從夜晚經過藍色黎明與破曉，逐漸亮至白晝。

■ 故事
《月亮為什麼會落下》，十幕三十夜。娜莉留下一張字條便不見了，而熄滅烽火的人就在我們村裡。每讓一位守護者安睡，故事就前進一夜，每一夜都留下一個謎。你選的英雄也是嫌疑人。倒下也不會失去走過的夜晚，每一幕結束都會開啟一份小小的力量。三十夜之後，被遺忘的路上還有講不完的故事。

■ 紀錄與下一局
每次擊敗守護者後，可結算分數與碎片返回，或繼續下一輪。第8輪返回是正式勝利，
也可以繼續前往地圖之外被遺忘的路。在那裡以深度計數，每個區域帶有一個預兆，
守護者會獲得新的變異。夜晚會無止境地變得更加兇險，每多守住一輪，得分也越高。
完成輪數、點燃烽火、存活時間、等級與擊敗數將決定分數和S至D評級。
每局結束都會獲得月光碎片，可升級六種永久祝福。月光祭壇可在購買前預覽六名
3D英雄，他們擁有不同配色與攻擊特效。
關口會帶著英雄、遺物與成長從存檔處繼續。當雲端帳號可達時，最佳英雄與
分數會以玩家 ID 登上殿堂榜；個人最佳與本機前10名紀錄會儲存在裝置中。

■ 語言
支援韓語、英語、日語、簡體中文和繁體中文，可在設定中即時切換，無須重新啟動。

■ 可選內購
商店版本包含7項可選的一次性永久內購，皆支援恢復購買：月光贊助者、5名英雄的
單獨解鎖與烽火顏色包。付費英雄是平衡型替代玩法，擁有不同角色美術、彈道顏色、
運動與命中特效。價格差異代表視覺風格，不代表戰鬥力等級。免費的月光守望者可遊玩
全部區域、守護者與輪次。烽火顏色只改變外觀。
另有1枚、5枚和10枚三種消耗型繼續遊戲金幣。每次使用一枚，可保留分數、等級與遺物，
從倒下之處繼續。已使用的金幣不可恢復；完成驗證與消耗處理後可再次購買同一商品。

基礎玩法與本機紀錄，訪客身分可離線使用。載入商品、購買與購買驗證、登入、
雲存檔與殿堂需要網路連線。訪客入口始終可用，Google/Apple 登入只在已設定
的裝置上顯示。遊戲沒有廣告。
```

### Last paragraph to swap on the itch.io direct-distribution APK

On itch.io, do not include the `Optional in-app purchases` section (and its
Korean counterpart) and the connection notes below it; replace that slot with
the paragraph below. Do not put this paragraph in Google Play or App Store
descriptions.

```text
itch.io에서 직접 배포하는 APK는 무료이며 광고와 결제가 없습니다.
게스트로 플레이하고, 기본 플레이와 로컬 기록은 오프라인에서도 동작합니다.

The APK distributed directly on itch.io is free and has no ads or purchases.
It plays as a guest; core play and local records work offline.
```

## Controls (on the page with a picture)

```text
화면을 눌러 이동  ·  우하단 버튼으로 대시  ·  공격은 자동
불씨로 월광 각성  ·  봉화 셋 뒤에는 수호자
Move: touch anywhere   ·   Dash: bottom-right button   ·   Attacks: automatic
```

## Screenshots

Google Play uses six shots per locale and device under
`builds/release/play/{en-US,ko-KR,ja-JP,zh-CN,zh-TW}/`
phone `screenshots` (1920×1080), `seven-inch-tablet` (1920×1080, 16:9),
`ten-inch-tablet` (2560×1440, 16:9). App Store uses six shots per device and
locale under
`builds/release/app-store/{en-US,ko,ja,zh-Hans,zh-Hant}/{iphone-6.5,ipad-13}/`.
For this submit with no physical iPhone proof, `iphone-6.5` is an
**Android-AVD-sourced marketing composite** of Pixel 10 AVD's 2424×1080
Android runtime, aspect preserved, not stretched.
`ipad-13` uses only physical iPad captures. Source, transform, and hashes of
both sets are recorded separately in
`builds/release/app-store/screenshot-provenance.json`.
Do not reuse finished shots that show an old free hero or debug UI.

| File | What |
| --- | --- |
| `01-moonlight-barrage.png` | Homing moonlight-missile barrage unfolding in a cycle-3 camp |
| `02-field-guardian.png` | Daytime field region Guardian and missile fight |
| `03-missile-core-drop.png` | Missile core dropped after a hit, plus reclaim guidance |
| `04-title.png` | Title with a lit beacon |
| `05-moonlit-shrine.png` | Shrine showing six heroes and permanent boons together |
| `06-hero-preview.png` | Paid-hero full body and dedicated presentation before select/purchase |

App Store IAP review screenshots for the 10 sale products use 10 shots under
`builds/release/app-store/iap-review/` that 1:1 match product IDs.
Each image is the real shop UI scrolled to that card; legacy `hero_bundle` is
excluded from new review images and the manifest.

The cover image is `builds/release/cover-630x500.jpg`.

:::tip To remake
Start the Pixel 10 AVD, then `pnpm store:capture-screenshots` actually
switches the five languages on the settings screen and captures title,
shrine, hero detail, late barrage, hit core, and Guardian in order. After
preparing physical iPad 5-locale proofs, run
`pnpm store:screenshots:app-store:android-pixel-avd` and
`pnpm check:store-screenshots:app-store`. Without an iPad, capture the
`ten-inch-tablet` target on the same AVD and run
`pnpm store:screenshots:app-store:android-avd` instead. Use default
`pnpm store:screenshots:app-store` only when both physical iPhone and iPad
are used.
:::

## Credits (page footer)

```text
Engine         Godot Engine 4.7.1 — MIT License
Art and UI     Moonlit Beacon — Original assets
3D models      Created with Meshy (https://www.meshy.ai/) from our own paintings
Music, sound   Ninja Adventure Asset Pack — Pixel-Boy and AAA — CC0
                Kenney UI Audio — Kenney — CC0
Font           Hakgyoansim Chilpanjiugae — KERIS — SIL Open Font License 1.1; Noto Sans CJK SC — Google — SIL Open Font License 1.1
Store SDK      godot-iap 3.6.1 — OpenIAP contributors — MIT License
Made by        Hyo Dev

Source and course: https://github.com/hyodotdev/MoonlitBeacon
```

## Google Play release notes — English (`en-US`)

```text
Moonlit Beacon 5.0.0

The whole night is now a small 3D world.

- All six places, the heroes, guardians and spirits built again in 3D
- A new story, "Why the Moon Sets": thirty nights, then tales without end. Your hero is a suspect.
- Weave through the shots: let them brush past and they fly back
- Fill the gauge and throw all your blades in one finisher
- Moon chests, altars, a potion cart and a moon rabbit off the road
- A small map, larger words, effects you can switch off
```

## Google Play release notes — Korean (`ko-KR`)

```text
달빛 봉화 5.0.0

지금까지 가장 큰 업데이트입니다. 밤 전체가 작은 3D 세계가 되었습니다.

- 여섯 지형을 3D로 모두 새로 만들었습니다. 길과 강이 있고 나무 뒤로도 걸을 수 있습니다.
- 새 이야기 「달이 지는 까닭」. 열 막 서른 밤, 그 뒤로도 끝없이 이어집니다. 지금 고른 영웅도 용의자입니다.
- 영웅 여섯, 수호자 열둘, 모든 정령이 3D로 움직입니다. 영웅은 무기를 손에 쥐고 싸웁니다.
- 길을 벗어날 이유가 생겼습니다. 달 상자, 이빨 달린 상자, 제단, 물약 수레, 그리고 달아나는 달토끼.
- 쏟아지는 탄을 요리조리 피하며 싸웁니다. 아슬아슬하게 스치면 탄을 되돌려 보내고, 맞기 직전에 대시하면 밤이 느려집니다.
- 싸울수록 칼과 부채, 별이 하나씩 모여 곁을 돕니다. 여섯이 차면 필살기로 한꺼번에 쏟아집니다. 영웅마다 다릅니다.
- 미니맵이 생겨 봉화와 다음 길이 바로 보입니다. 글자도 커졌습니다.
```

## Google Play release notes — Japanese (`ja-JP`)

```text
月明かりの烽火 5.0.0

これまでで最大のアップデート。夜がまるごと小さな3Dの世界になりました。

- 六つの土地をすべて3Dで作り直しました。道や川があり、木の後ろにも回れます。烽火も月の門もタイトルも新しくなりました。
- 新しい物語「月がしずむわけ」。全十幕三十夜、その先も果てなく続きます。選んだ英雄も容疑者です。
- 六人の英雄、十二体の守護者、すべての精霊が3Dで動きます。英雄は武器をしっかり手に握って戦います。
- 道をそれる楽しみ。月の箱、牙のある箱、祭壇、薬の荷車、そして逃げる月うさぎ。
- 降りそそぐ弾をすり抜けて戦います。ぎりぎりでかすめると弾を打ち返し、当たる直前にダッシュすると夜がゆっくりになります。
- 戦うほど剣や扇や星が集まってまわりを回り、六つそろうと必殺技で一気に降りそそぎます。技は英雄ごとに違います。
- ミニマップで烽火と次の道がすぐ見つかります。文字も大きくなり、画面効果と振動は設定で切れます。
```

## Google Play release notes — Simplified Chinese (`zh-CN`)

```text
月光烽火 5.0.0

迄今最大的更新：整个夜晚变成了一个小小的3D世界。

- 六片土地全部以3D重制，有道路和河流，还能走到树后。烽火、月之门和标题画面也焕然一新。
- 全新故事《月亮为什么会落下》：十幕三十夜，之后仍无尽延续。你选的英雄也是嫌疑人。
- 六位英雄、十二位守护者和所有精灵都以3D行动，英雄真正把武器握在手中战斗。
- 值得离开大路的理由：月亮宝箱、长牙的箱子、祭坛、药水推车，还有会逃跑的月兔。
- 在漫天子弹中闪来闪去地战斗。擦身而过能把子弹弹回去，被打中前一刻冲刺，夜晚会变慢。
- 越战越多的剑、扇子和星星围着你转，集齐六个就一口气砸出去。六位英雄的必杀技各不相同。
- 新增小地图，烽火和下一条路一眼就能看到。文字更大，屏幕效果和振动可在设置中关闭。
```

## Google Play release notes — Traditional Chinese (`zh-TW`)

```text
月光烽火 5.0.0

迄今最大的更新：整個夜晚變成了一個小小的3D世界。

- 六片土地全部以3D重製，有道路和河流，還能走到樹後。烽火、月之門和標題畫面也煥然一新。
- 全新故事《月亮為什麼會落下》：十幕三十夜，之後仍無盡延續。你選的英雄也是嫌疑人。
- 六位英雄、十二位守護者和所有精靈都以3D行動，英雄真正把武器握在手中戰鬥。
- 值得離開大路的理由：月亮寶箱、長牙的箱子、祭壇、藥水推車，還有會逃跑的月兔。
- 在漫天子彈中閃來閃去地戰鬥。擦身而過能把子彈彈回去，被打中前一刻衝刺，夜晚會變慢。
- 越戰越多的劍、扇子和星星圍著你轉，集齊六個就一口氣砸出去。六位英雄的必殺技各不相同。
- 新增小地圖，烽火和下一條路一眼就能看到。文字更大，畫面效果和震動可在設定中關閉。
```

## App Store What's New — English (`en-US`)

```text
Moonlit Beacon 5.0.0

The biggest update so far: the whole night is now a small 3D world.

- All six places built again in 3D, with roads, rivers and trees you can walk behind, and a new beacon, Moon Gate and title screen.
- A new story, "Why the Moon Sets": thirty nights in ten acts, then tales without end. The hero you play is a suspect.
- Six heroes, twelve guardians and every spirit are 3D figures now, and every hero fights weapon in hand.
- Something worth leaving the road for: moon chests, a chest with teeth, altars, a potion cart and a moon rabbit to chase.
- Weave through the shots while you fight. Let them brush past and they fly back at the spirits; dash just before a blow and the night slows down.
- Fight to fill the gauge and everything that circles your hero is thrown in one finisher, a different one for each of the six.
- A small map shows the beacons and the next road. Words are larger, and effects and vibration can be switched off.
```

## App Store What's New — Korean (`ko`)

```text
달빛 봉화 5.0.0

지금까지 가장 큰 업데이트입니다. 밤 전체가 작은 3D 세계가 되었습니다.

- 여섯 지형을 3D로 모두 새로 만들었습니다. 길과 강이 있고 나무 뒤로도 걸을 수 있습니다. 봉화와 달빛 문, 첫 화면도 새 모습입니다.
- 새 이야기 「달이 지는 까닭」. 열 막 서른 밤, 그 뒤로도 끝없이 이어집니다. 지금 고른 영웅도 용의자입니다.
- 영웅 여섯, 수호자 열둘, 모든 정령이 3D로 움직입니다. 영웅은 무기를 손에 쥐고 싸웁니다.
- 길을 벗어날 이유가 생겼습니다. 달 상자, 이빨 달린 상자, 제단, 물약 수레, 그리고 달아나는 달토끼.
- 쏟아지는 탄을 요리조리 피하며 싸웁니다. 아슬아슬하게 스치면 탄을 되돌려 보내고, 맞기 직전에 대시하면 밤이 느려집니다.
- 싸울수록 칼과 부채, 별이 하나씩 모여 곁을 돕니다. 여섯이 차면 필살기로 한꺼번에 쏟아집니다. 영웅마다 다릅니다.
- 미니맵이 생겨 봉화와 다음 길이 바로 보입니다. 글자도 커졌고, 화면 효과와 진동은 설정에서 끌 수 있습니다.
```

## App Store What's New — Japanese (`ja`)

```text
月明かりの烽火 5.0.0

これまでで最大のアップデート。夜がまるごと小さな3Dの世界になりました。

- 六つの土地をすべて3Dで作り直しました。道や川があり、木の後ろにも回れます。烽火も月の門もタイトルも新しくなりました。
- 新しい物語「月がしずむわけ」。全十幕三十夜、その先も果てなく続きます。選んだ英雄も容疑者です。
- 六人の英雄、十二体の守護者、すべての精霊が3Dで動きます。英雄は武器をしっかり手に握って戦います。
- 道をそれる楽しみ。月の箱、牙のある箱、祭壇、薬の荷車、そして逃げる月うさぎ。
- 降りそそぐ弾をすり抜けて戦います。ぎりぎりでかすめると弾を打ち返し、当たる直前にダッシュすると夜がゆっくりになります。
- 戦うほど剣や扇や星が集まってまわりを回り、六つそろうと必殺技で一気に降りそそぎます。技は英雄ごとに違います。
- ミニマップで烽火と次の道がすぐ見つかります。文字も大きくなり、画面効果と振動は設定で切れます。
```

## App Store What's New — Simplified Chinese (`zh-Hans`)

```text
月光烽火 5.0.0

迄今最大的更新：整个夜晚变成了一个小小的3D世界。

- 六片土地全部以3D重制，有道路和河流，还能走到树后。烽火、月之门和标题画面也焕然一新。
- 全新故事《月亮为什么会落下》：十幕三十夜，之后仍无尽延续。你选的英雄也是嫌疑人。
- 六位英雄、十二位守护者和所有精灵都以3D行动，英雄真正把武器握在手中战斗。
- 值得离开大路的理由：月亮宝箱、长牙的箱子、祭坛、药水推车，还有会逃跑的月兔。
- 在漫天子弹中闪来闪去地战斗。擦身而过能把子弹弹回去，被打中前一刻冲刺，夜晚会变慢。
- 越战越多的剑、扇子和星星围着你转，集齐六个就一口气砸出去。六位英雄的必杀技各不相同。
- 新增小地图，烽火和下一条路一眼就能看到。文字更大，屏幕效果和振动可在设置中关闭。
```

## App Store What's New — Traditional Chinese (`zh-Hant`)

```text
月光烽火 5.0.0

迄今最大的更新：整個夜晚變成了一個小小的3D世界。

- 六片土地全部以3D重製，有道路和河流，還能走到樹後。烽火、月之門和標題畫面也煥然一新。
- 全新故事《月亮為什麼會落下》：十幕三十夜，之後仍無盡延續。你選的英雄也是嫌疑人。
- 六位英雄、十二位守護者和所有精靈都以3D行動，英雄真正把武器握在手中戰鬥。
- 值得離開大路的理由：月亮寶箱、長牙的箱子、祭壇、藥水推車，還有會逃跑的月兔。
- 在漫天子彈中閃來閃去地戰鬥。擦身而過能把子彈彈回去，被打中前一刻衝刺，夜晚會變慢。
- 越戰越多的劍、扇子和星星圍著你轉，集齊六個就一口氣砸出去。六位英雄的必殺技各不相同。
- 新增小地圖，烽火和下一條路一眼就能看到。文字更大，畫面效果和震動可在設定中關閉。
```

## Bug reports

```text
버그를 찾으셨으면 GitHub Issues 로 알려 주세요.
https://github.com/hyodotdev/MoonlitBeacon/issues

기기 이름과 안드로이드 버전을 함께 적어 주시면 도움이 됩니다.
```

## Install notes (download description)


```text
itch.io 에서 받은 APK 는 플레이스토어를 거치지 않으므로
"출처를 알 수 없는 앱" 설치를 한 번 허용해야 합니다.

설정 ▸ 앱 ▸ 특별한 접근 권한 ▸ 알 수 없는 앱 설치
→ 파일 관리자(또는 브라우저)에 허용
```
