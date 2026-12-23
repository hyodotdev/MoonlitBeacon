# 이야기용 3D 모델 — 한 번에 만들 묶음

`5-0-0-story.md`에 필요한 새 모델 전부. Meshy는 다른 곳에서 쓰는 중이라 **사용자가 비었다고 말할 때 한 번에** 돌린다.
그때까지 Meshy 탭을 열지 않는다.

- 있는 것을 다시 쓴다: 영웅 여섯, 루미, 정령 일곱, 수호자 여섯(색으로 열둘), 소품 스물.
- 새로 만든다: **서른다섯**. 사람 모양 열은 뼈대까지, 큰 수호자 여섯은 뼈대 없이 셰이더로 움직인다(지금 수호자와 같다).
- 크레딧: 지난번 46개와 뼈대 7개에 1,060을 썼다. 같은 비율이면 이번은 **900 안팎**이다. 시작하기 전에 잔액부터 본다.
- 작은 단서(편지, 가위, 댕기, 장부 쪽)는 수첩의 그림이면 충분해서 모델로 만들지 않는다.

## 돌리는 순서

1. 잔액과 요금제 확인. 모자라면 멈추고 사용자에게 묻는다. 크레딧을 사지 않는다.
2. 그림 한 장에 모델 하나, 색칠 켜고 연달아 주문한다(일괄 탭에는 색칠이 없다).
3. 열 개씩 내려받는다. 서명된 주소라 한 번에 열 개가 한계다.
4. 사람 모양 열에 뼈대와 동작: 대기, 걷기, 달리기, 놀람, 앉기, 손 흔들기.
5. 다 받으면 Meshy 탭을 닫고 바로 알린다. 가볍게 줄이기와 검사는 Blender에서 한다.

## 준비된 그림

서른다섯 장이 다 있다. DevLogs 보관 폴더 `moonlitbeacon/claude/retained/story-model-refs-20261223T090352Z-1bfc2a80`에
`이름표.png`로 들어 있고, `_board.png`는 한눈에 보는 판이다. 하나씩 잘라 회색(#D9D9D9) 정사각형 가운데에 놓았으니 그대로 올리면 된다.
당산나무는 처음 그림의 지그재그 종이가 일본식이라 우리 금줄(곧은 흰 종이와 색 천)로 다시 그렸다.
첫 화덕의 등잔은 정확히 열 개다. 모델이 나오면 열 개인지 다시 센다.

## 목록

| 이름표 | 무엇 | 어디에 | 뼈대 |
| --- | --- | --- | --- |
| `nari` | 나리 | 15·21밤부터. 그믐이 입은 모습은 색과 그림자만 바꿔 쓴다 | 있음 |
| `geumeum` | 그믐 | 25밤부터, 후반 내내 | 있음 |
| `lumi_moon` | 달옷 루미 | 24·30밤, 후반 | 있음 |
| `sol` | 솔 할머니 | 22·29밤 | 있음 |
| `duri` | 두리 (도깨비) | 물약 수레, 6·14밤 | 있음 |
| `oki` | 옥이 (달토끼) | 20밤부터. 달아나는 토끼는 있는 모델 | 있음 |
| `child` | 길 잃은 아이 | 후반 부른 이, 마을 사람 | 있음 |
| `boatman` | 뱃사공 | 후반 부른 이 | 있음 |
| `ricecake` | 떡장수 | 7밤, 후반 부른 이 | 있음 |
| `postman` | 편지꾼 | 후반 부른 이 | 있음 |
| `g_jangseung` | 이름 먹는 장승 | 9밤 | 없음 |
| `g_lion` | 보름 사자 | 15밤 | 없음 |
| `g_imugi` | 연못 이무기 | 18밤 | 없음 |
| `g_haetae` | 첫 불 해태 | 24밤 | 없음 |
| `g_bulgae` | 달을 문 불개 | 27밤 | 없음 |
| `g_names` | 열 이름의 수호자 | 30밤 | 없음 |
| `s_lantern` | 청사초롱 정령 | 비밀의 숲 | 없음 |
| `s_post` | 꼬마 장승 | 비밀의 숲 | 없음 |
| `s_magpie` | 종이 까치 | 비밀의 숲, 후반 | 없음 |
| `p_thatch` | 초가집 | 마을 | 없음 |
| `p_lodge` | 등불 산장 | 산장 | 없음 |
| `p_dangsan` | 당산나무 | 22밤, 마을 | 없음 |
| `p_pavilion` | 정자 | 비밀의 숲 | 없음 |
| `p_totems` | 장승 한 쌍 | 비밀의 숲 입구 | 없음 |
| `p_sotdae` | 솟대 | 비밀의 숲 | 없음 |
| `p_cairn` | 돌탑 | 비밀의 숲 | 없음 |
| `p_mill` | 물레방아 | 마을 | 없음 |
| `p_tenth` | 열째 봉화 | 21·27·30밤 | 없음 |
| `p_skygate` | 하늘 문 | 27·30밤 | 없음 |
| `p_firsthearth` | 첫 화덕 | 24밤 | 없음 |
| `p_boat` | 나룻배 | 19밤, 후반 | 없음 |
| `p_mortar` | 떡방아 | 20밤, 후반 | 없음 |
| `p_kettle` | 주전자와 화로 | 1밤부터 | 없음 |
| `p_paperboat` | 종이배 | 19밤 | 없음 |
| `p_names` | 이름패 걸이 | 7·26·29밤 | 없음 |

## 원본 그림 주문서

그림 한 장에 둘에서 넷씩 그린 뒤 하나씩 잘라 쓴다. 자른 그림의 이름은 위 이름표와 같다.

### c1: nari, geumeum

> Create one 16:9 image. Reference sheet for image-to-3D modelling, hand-painted Korean folk-tale storybook style, cute chibi mini-game look, soft matte painted colours, clean chunky shapes, soft even front light, no cast shadow, no outline glow, no text, no labels, no frame. Flat plain light grey #D9D9D9 background. Each subject is complete, fully separate from the others with wide empty space between them, never overlapping, never cropped, seen from the front turned very slightly to the left, at eye level. Characters are three heads tall with a big head, small body, simple mitten-like hands, both arms held straight out and slightly down away from the body (A-pose), legs apart, EMPTY hands, hair in a few big solid clumps, no thin floating strands, no loose accessories. The image shows exactly two subjects side by side. (1) Nari, a brave young signal keeper girl, black bobbed hair with one short side braid tied with a coral ribbon, indigo and cream hanbok-style travelling jacket with short skirt over trousers, worn straw-and-cloth shoes, kind tired smile. (2) Geumeum, a small shy child made of night sky, round black moon mask-like face with two gentle pale eyes, soft ink-black hooded robe with a thin silver crescent hem, tiny pale hands, cute and lonely, not scary.

### c2: lumi_moon, sol

> Create one 16:9 image. Reference sheet for image-to-3D modelling, hand-painted Korean folk-tale storybook style, cute chibi mini-game look, soft matte painted colours, clean chunky shapes, soft even front light, no cast shadow, no outline glow, no text, no labels, no frame. Flat plain light grey #D9D9D9 background. Each subject is complete, fully separate from the others with wide empty space between them, never overlapping, never cropped, seen from the front turned very slightly to the left, at eye level. Characters are three heads tall with a big head, small body, simple mitten-like hands, both arms held straight out and slightly down away from the body (A-pose), legs apart, EMPTY hands, hair in a few big solid clumps, no thin floating strands, no loose accessories. The image shows exactly two subjects side by side. (1) Moon child: a small glowing round-cheeked child with short pale cream hair, a small crescent ornament on the head, layered pale gold and white hanbok like moonlight, bare feet, gentle smile. (2) Grandma Sol, a tiny very old village woman, silver bun with a wooden hairpin, moss green jacket and long plum skirt, quilted vest, wise warm squinting smile.

### c3: duri, oki

> Create one 16:9 image. Reference sheet for image-to-3D modelling, hand-painted Korean folk-tale storybook style, cute chibi mini-game look, soft matte painted colours, clean chunky shapes, soft even front light, no cast shadow, no outline glow, no text, no labels, no frame. Flat plain light grey #D9D9D9 background. Each subject is complete, fully separate from the others with wide empty space between them, never overlapping, never cropped, seen from the front turned very slightly to the left, at eye level. Characters are three heads tall with a big head, small body, simple mitten-like hands, both arms held straight out and slightly down away from the body (A-pose), legs apart, EMPTY hands, hair in a few big solid clumps, no thin floating strands, no loose accessories. The image shows exactly two subjects side by side. (1) Duri the dokkaebi, a chubby friendly Korean goblin merchant with one small horn, round blue-green face, messy tuft of hair, patchwork vest, wide striped trousers, big belly, sly grin. (2) Oki the moon rabbit standing on two legs like a person, round white rabbit with long upright thick ears, small navy work vest, orange scarf, cross determined face.

### c4: child, boatman

> Create one 16:9 image. Reference sheet for image-to-3D modelling, hand-painted Korean folk-tale storybook style, cute chibi mini-game look, soft matte painted colours, clean chunky shapes, soft even front light, no cast shadow, no outline glow, no text, no labels, no frame. Flat plain light grey #D9D9D9 background. Each subject is complete, fully separate from the others with wide empty space between them, never overlapping, never cropped, seen from the front turned very slightly to the left, at eye level. Characters are three heads tall with a big head, small body, simple mitten-like hands, both arms held straight out and slightly down away from the body (A-pose), legs apart, EMPTY hands, hair in a few big solid clumps, no thin floating strands, no loose accessories. The image shows exactly two subjects side by side. (1) A lost village child, bowl-cut hair, oversized yellow padded hanbok jacket, grey trousers, round worried eyes. (2) An old ferryman, short white beard, wide round straw hat, blue-grey rolled-up clothes, sturdy and calm.

### c5: ricecake, postman

> Create one 16:9 image. Reference sheet for image-to-3D modelling, hand-painted Korean folk-tale storybook style, cute chibi mini-game look, soft matte painted colours, clean chunky shapes, soft even front light, no cast shadow, no outline glow, no text, no labels, no frame. Flat plain light grey #D9D9D9 background. Each subject is complete, fully separate from the others with wide empty space between them, never overlapping, never cropped, seen from the front turned very slightly to the left, at eye level. Characters are three heads tall with a big head, small body, simple mitten-like hands, both arms held straight out and slightly down away from the body (A-pose), legs apart, EMPTY hands, hair in a few big solid clumps, no thin floating strands, no loose accessories. The image shows exactly two subjects side by side. (1) A plump cheerful rice cake seller woman, white head scarf, pink jacket and cream apron, rosy cheeks. (2) A lanky letter carrier youth, flat black felt hat, teal long coat, thick letter satchel strapped tightly to the chest.

### g1: g_jangseung, g_lion

> Create one 16:9 image. Reference sheet for image-to-3D modelling, hand-painted Korean folk-tale storybook style, cute chibi mini-game look, soft matte painted colours, clean chunky shapes, soft even front light, no cast shadow, no outline glow, no text, no labels, no frame. Flat plain light grey #D9D9D9 background. Each subject is complete, fully separate from the others with wide empty space between them, never overlapping, never cropped, seen from the front turned very slightly to the left, at eye level. Creatures are stocky, round and readable from far away, standing on all supports, mouths closed. The image shows exactly two subjects side by side. (1) Name-eating jangseung: a living Korean wooden totem pole guardian, thick carved log body with short root legs and two stubby branch arms, big carved bulging eyes and square teeth, moss and a straw rope round the waist. (2) Full-moon lion: a Korean Bukcheong lion-dance beast, huge round golden mask face with red nose, thick shaggy cream and orange mane made of big chunky rope clumps, four short legs.

### g2: g_imugi, g_haetae

> Create one 16:9 image. Reference sheet for image-to-3D modelling, hand-painted Korean folk-tale storybook style, cute chibi mini-game look, soft matte painted colours, clean chunky shapes, soft even front light, no cast shadow, no outline glow, no text, no labels, no frame. Flat plain light grey #D9D9D9 background. Each subject is complete, fully separate from the others with wide empty space between them, never overlapping, never cropped, seen from the front turned very slightly to the left, at eye level. Creatures are stocky, round and readable from far away. The image shows exactly two subjects side by side. (1) Pond imugi: a chubby young Korean water serpent coiled into a compact spiral base, teal scales in big plates, small fins and whisker stubs, holding a small round pale moon pearl on its forehead. (2) First-fire haetae: a Korean stone guardian beast sitting on four feet, grey carved granite with curly mane bumps, one small horn, bell on the chest, warm orange glow painted inside the cracks.

### g3: g_bulgae, g_names

> Create one 16:9 image. Reference sheet for image-to-3D modelling, hand-painted Korean folk-tale storybook style, cute chibi mini-game look, soft matte painted colours, clean chunky shapes, soft even front light, no cast shadow, no outline glow, no text, no labels, no frame. Flat plain light grey #D9D9D9 background. Each subject is complete, fully separate from the others with wide empty space between them, never overlapping, never cropped, seen from the front turned very slightly to the left, at eye level. Creatures are stocky, round and readable from far away. The image shows exactly two subjects side by side. (1) Moon-biting fire dog: a big fluffy charcoal shadow puppy with ember-orange paws and tail tip, holding a small glowing crescent moon piece in its mouth, stubborn and sad eyes. (2) Ten-names guardian: a tall gentle round spirit made of stacked wooden name plaques and paper lanterns, small stone feet, one big soft moon-like face in the middle.

### s1: s_lantern, s_post, s_magpie

> Create one 16:9 image. Reference sheet for image-to-3D modelling, hand-painted Korean folk-tale storybook style, cute chibi mini-game look, soft matte painted colours, clean chunky shapes, soft even front light, no cast shadow, no outline glow, no text, no labels, no frame. Flat plain light grey #D9D9D9 background. Each subject is complete, fully separate from the others with wide empty space between them, never overlapping, never cropped, seen from the front turned very slightly to the left, at eye level. Small floating creatures, simple and round. The image shows exactly three subjects side by side. (1) Cheongsachorong ghost: a red and blue Korean silk lantern with sleepy eyes and a small cloth tail. (2) A baby jangseung: a tiny wooden totem stump with big eyes hopping on two root feet. (3) A round paper magpie, folded thick paper wings held open, black and white with a teal tint.

### p1: p_thatch, p_lodge, p_dangsan, p_pavilion

> Create one 16:9 image. Reference sheet for image-to-3D modelling, hand-painted Korean folk-tale storybook style, cute chibi mini-game look, soft matte painted colours, clean chunky shapes, soft even front light, no cast shadow, no outline glow, no text, no labels, no frame. Flat plain light grey #D9D9D9 background. Each subject is complete, fully separate from the others with wide empty space between them, never overlapping, never cropped, seen from the front turned very slightly to the left, at eye level. Props are compact, chunky, on their own small ground patch-free base (no terrain, no grass disc). The image shows exactly four subjects in a 2 by 2 grid. (1) Korean thatched-roof cottage with round straw roof, clay walls and one warm lit paper window. (2) Lantern lodge: small Korean tiled-roof hall with curved eaves, wooden porch and hanging lanterns attached to the eaves. (3) Sacred old village zelkova tree with a very thick trunk, round solid leaf masses, a straw rope with white paper strips tied round the trunk. (4) Small open Korean wooden pavilion with four thick posts and a tiled roof.

### p2: p_totems, p_sotdae, p_cairn, p_mill

> Create one 16:9 image. Reference sheet for image-to-3D modelling, hand-painted Korean folk-tale storybook style, cute chibi mini-game look, soft matte painted colours, clean chunky shapes, soft even front light, no cast shadow, no outline glow, no text, no labels, no frame. Flat plain light grey #D9D9D9 background. Each subject is complete, fully separate from the others with wide empty space between them, never overlapping, never cropped, seen from the front turned very slightly to the left, at eye level. Props are compact and chunky, no terrain under them. The image shows exactly four subjects in a 2 by 2 grid. (1) A pair of carved wooden Korean jangseung totem poles joined by one straw rope. (2) A sotdae: three thick wooden poles tied together, each with a simple carved wooden duck on top. (3) A stacked stone wishing tower, rounded stones, small candle niche. (4) A small Korean watermill hut with a thick wooden wheel.

### p3: p_tenth, p_skygate, p_firsthearth, p_boat

> Create one 16:9 image. Reference sheet for image-to-3D modelling, hand-painted Korean folk-tale storybook style, cute chibi mini-game look, soft matte painted colours, clean chunky shapes, soft even front light, no cast shadow, no outline glow, no text, no labels, no frame. Flat plain light grey #D9D9D9 background. Each subject is complete, fully separate from the others with wide empty space between them, never overlapping, never cropped, seen from the front turned very slightly to the left, at eye level. Props are compact and chunky, no terrain under them. The image shows exactly four subjects in a 2 by 2 grid. (1) The tenth beacon: an old round Korean stone beacon chimney, half covered in ivy, a blank worn name plate, unlit. (2) A round moon gate of pale stone with cloud carvings, two thick wooden doors half open. (3) The first hearth: a large round clay and stone fire pit with ten small stone lamps around its rim. (4) A small wooden Korean ferry boat with one lantern post.

### p4: p_mortar, p_kettle, p_paperboat, p_names

> Create one 16:9 image. Reference sheet for image-to-3D modelling, hand-painted Korean folk-tale storybook style, cute chibi mini-game look, soft matte painted colours, clean chunky shapes, soft even front light, no cast shadow, no outline glow, no text, no labels, no frame. Flat plain light grey #D9D9D9 background. Each subject is complete, fully separate from the others with wide empty space between them, never overlapping, never cropped, seen from the front turned very slightly to the left, at eye level. Props are compact and chunky, no terrain under them. The image shows exactly four subjects in a 2 by 2 grid. (1) A big wooden rice cake mortar with two pestles resting inside. (2) A black iron kettle on a small clay stove with a warm ember glow. (3) A large folded paper boat with a tiny candle in the middle. (4) A wooden village notice stand hung with ten wooden name plates, one of them blank.
