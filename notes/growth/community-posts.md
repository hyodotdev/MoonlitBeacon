# Community posts, drafts

Written 2026-12-31 at the user's word. **Nothing here has been posted.** Each post needs the user's yes on its own,
and is best sent from the user's own account, in their own words.

Before the first one: 5.4.0 has to be public on the App Store as well. One place at a time, two days apart, and
somebody has to be there to answer on the first evening.

| Order | Where | Rules read | What to know |
| --- | --- | --- | --- |
| 1 | [루리웹 앱/인디 추천 홍보](https://bbs.ruliweb.com/community/board/300034) | 2026-12-31, no written posting rules found | titles there start with a tag such as `[개발자 홍보]` or `[자작]`; that is habit, not a rule |
| 2 | [GeekNews, Show](https://news.hada.io/guidelines) | 2026-12-31 | own work goes under Show only; title `이름 - 핵심 기능`, no slogans in it; no YouTube link; a new account has to wait; the same project cannot come back soon, not even with a big update; do not ask friends for votes |
| 3 | 디시인사이드 인디게임 개발 갤러리 | **not read**, the page refused | has a pinned rule notice from April 2026 and a `홍보` tag; read it first, it may say something about AI |
| 4 | r/playmygame | **not read** | optional: the user left Reddit out in September. An older notice asks for a free, playable game and a description |

Left out: the Godot forum and r/godot. Both are arguing about games made with AI, and the first question there
would be about that and not about the game.

Links that tell where somebody came from (Google Play only; the App Store needs a campaign token from the console):

| Place | Google Play |
| --- | --- |
| 루리웹 | `https://play.google.com/store/apps/details?id=com.crossplatformkorea.moonlitbeacon&referrer=utm_source%3Druliweb%26utm_medium%3Dcommunity` |
| GeekNews | `https://play.google.com/store/apps/details?id=com.crossplatformkorea.moonlitbeacon&referrer=utm_source%3Dgeeknews%26utm_medium%3Dcommunity` |
| 디시 | `https://play.google.com/store/apps/details?id=com.crossplatformkorea.moonlitbeacon&referrer=utm_source%3Ddcinside%26utm_medium%3Dcommunity` |
| Reddit | `https://play.google.com/store/apps/details?id=com.crossplatformkorea.moonlitbeacon&referrer=utm_source%3Dreddit%26utm_medium%3Dcommunity` |
| YouTube Shorts | `https://play.google.com/store/apps/details?id=com.crossplatformkorea.moonlitbeacon&referrer=utm_source%3Dyoutube%26utm_medium%3Dshorts` |

App Store, everywhere: `https://apps.apple.com/app/id6796293839`

---

## 1. 루리웹

**제목:** [개발자 홍보] 한 손으로 탄 피하는 서바이벌 게임 만들었습니다 (안드로이드/iOS, 무료)

> 안녕하세요, 혼자 게임 만들고 있습니다.
>
> 달빛 봉화라고, 밤길 돌아다니면서 꺼진 봉화에 불 붙이는 게임이에요. 공격은 알아서 나가고 저는 피하기만 하면
> 됩니다. 엄지 하나로 돼요.
>
> 뱀서류인데 탄이 꽤 많이 날아옵니다. 그 사이로 비집고 다니는 맛으로 만들었어요. 싸우다 보면 칼이 주위를 도는데,
> 부딪혀서 써 버려도 되고 여섯 개 모아서 한 방에 터뜨려도 됩니다.
>
> 무료이고 인터넷 없이도 됩니다. 기본 캐릭터로 끝까지 갈 수 있고, 다른 캐릭터 다섯은 사야 써요.
> 그림이랑 모델 만들 때 AI 도구를 많이 썼습니다.
>
> 해 보시고 어디서 막혔는지, 어디서 껐는지 알려 주시면 제일 도움이 됩니다. 욕도 괜찮아요.
>
> 안드로이드: (루리웹 링크)
> 아이폰: (App Store 링크)

첨부: 영상 1(탄 피하기) 하나만.

## 2. GeekNews (Show)

**제목:** 달빛 봉화 - Godot로 만든 오픈소스 모바일 탄막 서바이벌 게임

**주소:** `https://github.com/hyodotdev/MoonlitBeacon`

> 혼자 만들고 있는 모바일 게임입니다. 코드와 그림, 소리까지 전부 저장소에 있고 AGPL-3.0입니다.
>
> - Godot 4.7, GDScript. 규칙은 2D로 돌리고 화면만 3D로 보여 줍니다. 덕분에 판정 테스트를 화면 없이 돌릴 수
>   있습니다.
> - 게임을 직접 플레이하는 봇이 있습니다. 밸런스를 바꾸면 같은 시드로 전후를 돌려서 분당 맞은 횟수나 죽은 횟수를
>   비교합니다.
> - 코드는 Claude Code와 Codex로 많이 짰고, 3D 모델은 Meshy, 그림은 이미지 모델로 만들었습니다. AI가 만든 티가
>   나는 걸 걷어내는 데 시간이 제일 많이 들었습니다. 무엇을 왜 버렸는지는 notes/workflow/upgrade-log.md에
>   적어 두었습니다.
> - 인앱 결제는 godot-iap로 붙였습니다. 붙이는 방법을 볼 예제로도 쓸 수 있습니다.
>
> 게임은 무료이고 가입 없이 바로 할 수 있습니다. 추가 캐릭터 다섯만 유료입니다.
>
> Google Play: (GeekNews 링크)
> App Store: (App Store 링크)

영상 링크는 넣지 않는다(Show에서 유튜브 링크를 받지 않음).

## 3. 디시인사이드 인디게임 개발 갤러리

공지를 먼저 읽고, AI로 만든 게임을 받지 않는다고 되어 있으면 올리지 않는다.

**제목:** 혼자 만든 탄막 서바이벌 피드백 좀

> 공격은 자동이고 피하기만 하면 되는 모바일 게임임. 고도로 만들었고 소스도 깃헙에 다 있음.
> 첫 판이 불친절하다고 해서 이번에 싹 고쳤는데 처음 하는 사람이 어디서 헤매는지 모르겠음.
> 첫 판만 해 보고 어디서 끊겼는지 말해 주면 고맙겠음. AI 많이 썼음.
> (디시 링크) (App Store 링크)

첨부: 영상 2(칼 모아 터뜨리기).

## 4. r/playmygame, only if the user wants Reddit after all

**Title:** Moonlit Beacon: a one-thumb bullet-hell survivor where the attacks are automatic and you just dodge (Android/iOS, free)

> I make this on my own. You walk an old road at night and light the beacons again. The hero fights alone, your thumb
> only moves, and there are a lot of bullets to slip through.
>
> Swords start circling you as you fight. Let them get used up on whoever runs into you, or save six and drop them all
> at once.
>
> Free, works offline, no sign-up. The first hero plays the whole game; five more are paid. The source is on GitHub.
> I used AI tools for much of the code and art.
>
> What I would love to know: where did you get stuck in your first run, and when did you put it down?
>
> (Reddit link) (App Store link)

---

## The three clips

15 seconds, 1080×1920, filmed from 5.4.0 with `apps/game/tools/film_play.tscn`. The files are not in the repository.

| Clip | What it shows | Title for Shorts |
| --- | --- | --- |
| 1 | an owl guardian lets loose and the hero slips through | 이 사이로 지나가야 해요 |
| 2 | swords gather round the hero, then all fall at once; then the fans of another hero | 칼이 여섯 개 모이면 |
| 3 | rabbits pound rice on the moon, the heroes walk to the beacon below | 달에서는 토끼가 떡방아를 찧어요 |
