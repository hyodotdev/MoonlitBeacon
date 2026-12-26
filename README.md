# Moonlit Beacon

![Moonlit Beacon title screen](docs/screenshots/title.jpg)

**The lights have gone out along the old road, and somebody has to walk it.** Moonlit Beacon is a survivor action
game for phones: one thumb moves, the hero fights alone, and you decide where to run, what to pick up and when to
turn back.

[**Google Play**](https://play.google.com/store/apps/details?id=com.crossplatformkorea.moonlitbeacon) ·
[**App Store**](https://apps.apple.com/app/id6796293839) ·
English, 한국어, 日本語, 简体中文, 繁體中文

| Night Forest | Frost Pass |
| --- | --- |
| ![A hero with a ring of moonlight among spirits in the forest](docs/screenshots/night-forest.jpg) | ![The Beacon Keeper in the snow](docs/screenshots/night-frost.jpg) |
| **A finisher: raining swords** | **The guardian of the marsh** |
| ![Swords of light falling on spirits](docs/screenshots/finisher.jpg) | ![A huge toad guardian with its health bar](docs/screenshots/guardian-marsh.jpg) |

## The game

- **Light three beacons, then meet the guardian.** Light a beacon gently and walk on, or make it roar: hold off a raid
  for more loot. After the guardian, go home with what you have or take one more, harder round.
- **Dash at the last moment.** Slip out of a blow just before it lands and the night slows down around you.
- **Grow three ways.** Sixteen relics and nine skills feed the volley, the blade or the ring that circles you, and
  each way ends in an evolution of its own.
- **Leave the road.** A chest, a chest with teeth, a potion cart, a rabbit that will not be caught.
- **A story to follow.** Heroes and guardians talk, bicker and change their faces. Eight rounds bring it to its
  end, and behind it lies an endless road that never stops getting harder.

### Six heroes

![The six heroes](docs/screenshots/models-heroes.jpg)

| Hero | Weapon | How it fights |
| --- | --- | --- |
| Moonlit Warden | sword | wide cuts up close |
| Shadow Dancer | twin blades | the fastest cuts, and they knock small bullets out of the air |
| Beacon Keeper | lantern shotgun | a broad burst that falls off fast |
| Silver Moon Knight | heavy cannon | a slow shell, then a blast where it lands |
| Eclipse Mage | scythe | full circles, with a safe hole at the feet |
| Constellation Sage | piercing rifle | one long bolt through the whole line |

### Six places, six guardians

![The six guardians](docs/screenshots/models-guardians.jpg)

Night Forest, Moonlit Field, Abandoned Camp, Frost Pass, Mirewood Marsh and Moonlit Ruins. Each has its own raid and a
guardian that shows every attack before it lands. The whole rule book is in [The game](docs/game.md).

## Run it

You need [Godot 4.7.1 Standard](https://godotengine.org/download/archive/4.7.1-stable/), Node.js 20+ and `pnpm`. The
clone holds every model, picture and sound.

```bash
git clone https://github.com/hyodotdev/MoonlitBeacon.git
cd MoonlitBeacon
pnpm install
pnpm game:editor   # once, so that Godot imports the assets
pnpm game          # play; the mouse is your thumb
```

`scripts/godot.mjs` finds Godot on PATH or in the usual places. Set `GODOT_BIN` if it cannot.

| | |
| --- | --- |
| `pnpm verify` | every check that CI runs |
| `pnpm android:build`, then `pnpm android:run` | APK, installed and started on a phone or emulator |
| `pnpm ios:devices`, then `pnpm ios:run` | an attached iPhone or iPad; the simulator cannot run Godot 4.7.1 |

Build Android with these commands, not with `godot --export-debug`: they install the export template and keep Play
Billing out of the APK that is not for the store. More in [Setup](docs/setup.md).

## How it is built

The rules run in 2D and the picture is drawn in 3D. A hero, a spirit and a bullet are flat shapes that hit each other
on a plane; `scripts/stage/` reads their places and puts models, light and shadows there. The rules never ask the
picture anything, so a night can be played by a bot without a window, and that is how the game is tested.

| | |
| --- | --- |
| Engine | Godot 4.7.1 Standard, GDScript, Compatibility renderer |
| Screen | 808 × 360 landscape, a third of a Pixel 10, `canvas_items` + `expand` |
| Purchases | [godot-iap](https://github.com/hyodotdev/openiap/tree/main/libraries/godot-iap) 3.6.1 with [IAPKit](https://kit.openiap.dev); one-time products, no subscription |
| Version | 5.1.0 |

```text
apps/game/           the Godot project
  scripts/gameplay/    the night: beacons, waves, growth, records
  scripts/actors/      hero, spirits, guardians
  scripts/stage/       the 3D picture of that night
  scripts/ui/          screens
  scripts/iap/         purchases
  tests/  tools/       checks, the bot that plays, the cameras
apps/player-care/    privacy, Terms and support pages
services/analytics/  server for play statistics, only from players who agree
docs/                how the game works, and its assets
notes/               plans, release and growth records
stores/              pictures of the store pages
```

| Document | |
| --- | --- |
| [Setup](docs/setup.md) | how to run it, and why the settings are what they are |
| [The game](docs/game.md) | rules, numbers, scoring |
| [The rebuild](docs/rebuild.md) | why the first version was taken apart |
| [Assets](docs/assets/manifest.md) | every file in the game and where it comes from |
| [Monetize](docs/monetize.md) | what is sold, and what never should be |

## Made with AI

Most of this game was made with AI tools, and the source is open so that others can see how and borrow what helps.

| | |
| --- | --- |
| Code | written with coding agents such as Claude Code and Codex |
| Paintings and faces | generated with image models for this game |
| Heroes, spirits, guardians, buildings | turned into 3D with [Meshy](https://www.meshy.ai/) from those paintings, then reduced for phones |
| Music and sounds | no recordings and no music model: [a script](apps/game/tools/folk_band.py) computes every instrument |

If you want to make something like it, start here:

- [AGENTS.md](AGENTS.md): the rules the agents follow in this repository.
- [The rebuild](docs/rebuild.md): why the first version was not fun, what changed, and how 2D became 3D.
- [Prompts](docs/generation_prompts.md): the prompts behind the first hero drawings.
- [`loop-enhance`](.claude/skills/loop-enhance/SKILL.md): how an agent plays a round, looks at the pictures and fixes
  what looks wrong.
- [`play_bot.gd`](apps/game/tools/play_bot.gd): the bot that plays the game for those rounds.

## Purchases, as an example to read

The game is a shipping example of [godot-iap](https://openiap.dev/docs/setup/godot) with purchase verification.

What the code shows:

- Fetch products, purchase, verify the receipt with IAPKit, then finish the
  transaction (permanent unlocks) or consume it (continue coins) only after
  the entitlement is saved.
- Restore purchases, re-sync when the app resumes, and take back only a
  purchase the store and IAPKit report as refunded or revoked.
- Read purchases with `get_available_purchases_result()`, so a failed store
  query is never mistaken for "no purchases".

Start with `apps/game/scripts/iap/iap_store.gd` (the `Shop` autoload: catalog,
ledger, restore, refunds) and `godot_iap_backend.gd`, the only file that calls
godot-iap.

To run purchases in your own copy, change:

1. **Application id.** `com.crossplatformkorea.moonlitbeacon` is this game's
   store identity. Replace it everywhere (`git grep` finds each place);
   product IDs are built from `APP_ID` in `iap_store.gd`.
2. **Signing and team.** Store builds need your own Android upload keystore
   (`GODOT_ANDROID_KEYSTORE_RELEASE_*` in [`.env.example`](.env.example)).
   iOS builds sign with `MOONLIT_APPLE_TEAM_ID`, which defaults to this
   project's team.
3. **Store products.** Create the SKUs listed in
   [Monetize](docs/monetize.md) in App Store Connect and Play
   Console, or change the catalog in `iap_store.gd`.
4. **IAPKit key.** Set `IAPKIT_API_KEY` to your project's `openiap-kit_pk_…`
   publishable key; never ship an `openiap-kit_sk_…` key. Store exports write
   it to `apps/game/iapkit_publishable.cfg` and delete the file afterwards.
   Do not use `res://iapkit.cfg`: godot-iap 3.6 leaves it out of release
   exports.

How the pieces fit:

- `apps/game/addons/godot-iap/` is the official 3.6.1 addon plus three small
  patches, documented in [`vendor/godot-iap/README.md`](vendor/godot-iap/README.md).
  `pnpm test:godot-iap-vendor` checks them against the release.
- The iOS frameworks live in `vendor/godot-iap-ios/bin/`, outside `res://`,
  because desktop Godot 4.7 logs errors for an iOS-only extension. Every
  `pnpm ios:*` export copies them into the addon, puts the descriptor in the
  PCK, runs `fix_ios_embed.sh` to embed the frameworks in Xcode, and removes
  the copy again.
- The direct-distribution APK (itch.io) has no store SDK: `pnpm android:build`
  moves the Android plugin aside, and the `direct_distribution` feature keeps
  the shop off.

See also [Monetize](docs/monetize.md) and
[IAP store setup](notes/release/iap-store-setup.md).

## Contributing

Reports and pull requests are welcome: [CONTRIBUTING.md](CONTRIBUTING.md).

## Credits and license

The code is [MIT](LICENSE). Art, music, sounds and fonts keep their own licenses: see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and [third-party assets](docs/assets/third-party.md).

```text
Engine      Godot Engine 4.7.1 — MIT License
Art         Moonlit Beacon — original
Music       Moonlit Beacon — original
Sound       Moonlit Beacon — original
Archive     Ninja Adventure Asset Pack — Pixel-Boy and AAA — CC0
            Kenney UI Audio — Kenney — CC0
Fonts       Hakgyoansim Chilpanjiugae — KERIS — SIL Open Font License 1.1
            Noto Sans CJK SC — Google — SIL Open Font License 1.1
Store SDK   godot-iap 3.6.1 — OpenIAP contributors — MIT License
Made by     Hyo Dev
```
