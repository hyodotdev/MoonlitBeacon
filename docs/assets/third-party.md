# Third-party assets and licenses

This records every external asset this game uses and its license.
When you add an asset, update this document and the
[asset manifest](./manifest.md) together.

## Engine

| Item | Detail |
| --- | --- |
| Name | Godot Engine 4.7.1 |
| Author | Juan Linietsky, Ariel Manzur, Godot Engine contributors |
| License | MIT License |
| Link | https://godotengine.org |

Games made with Godot must include the engine's MIT license notice.
The credits screen and the itch.io page description provide
the full license text or a link.

## Store integration

| Item | Detail |
| --- | --- |
| Name | godot-iap 3.6.1 |
| Author | OpenIAP contributors |
| License | MIT License |
| Source | https://github.com/hyodotdev/openiap/releases/tag/godot-iap-3.6.1 |
| Scope | Product query, purchase, and restore for Android Play Billing and iOS StoreKit 2 |
| Status | ✅ in use (10 items in the Moonlit Store: 7 non-consumable, 3 consumable) |

The plugin's original license is kept with `apps/game/addons/godot-iap/LICENSE`
and the iOS distribution `vendor/godot-iap-ios/LICENSE`. It is not an
external **art asset**, so it is not in the asset manifest.

The Android AAR is taken byte-for-byte from the official 3.6.1 release.
Provenance, hashes, and the small GDScript integration patch are recorded in
`vendor/godot-iap-android/README.md` and `vendor/godot-iap/README.md`.

## Updates over the air

| Item | Detail |
| --- | --- |
| Name | Godot Code Push 0.1.0 |
| Author | hyochan |
| License | Apache License 2.0 |
| Source | https://github.com/hyodotdev/godot-code-push (not public yet) |
| Scope | Downloads, checks and runs a newer game pack |
| Status | Off in the store app: `[code_push]` in `project.godot` is empty. Used by the test app in [`scripts/ota/`](../../scripts/ota/README.md) |

The addon's license is kept with `apps/game/addons/code_push/LICENSE`. It is not an art asset, so it is not in
the asset manifest.

## Graphics · music · SFX

| Item | Detail |
| --- | --- |
| Name | Ninja Adventure - Asset Pack |
| Author | Pixel-Boy, AAA |
| License | CC0 1.0 Universal (Public Domain Dedication) |
| Credit required | no (recommended) |
| Source | https://pixel-boy.itch.io/ninja-adventure-asset-pack |
| Scope | Left from the first 2D versions. Nothing in the game refers to them any more |
| Status | ⬜ archived, not in use (71 files / about 11.3MB, excluding `.import`) |

## 3D models

| Item | Detail |
| --- | --- |
| Name | Models of the heroes, spirits, guardians and buildings |
| Author | Hyo Dev, created with [Meshy](https://www.meshy.ai/) from the project's own paintings |
| License | Models made on Meshy's free plan are [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); models made on a paid plan belong to the account that made them |
| Credit required | yes on the free plan, so the credit is always shown |
| Source | https://help.meshy.ai/en/articles/10137554-what-is-the-ownership-of-the-generated-models |
| Scope | `apps/game/assets/custom/models/`, except `plants/`, which our own scripts grow. Changed: fewer triangles, weapons hung in the hand |
| Status | ✅ in use |

## Input icons

| Item | Detail |
| --- | --- |
| Name | Input Prompts Pixel |
| Author | Kenney |
| License | CC0 1.0 Universal |
| Credit required | no (recommended) |
| Source | https://kenney.nl/assets/input-prompts-pixel |
| Scope | Touch stick, tap, and Back icons (control-guide screen). WASD and arrows are for development test hints |
| Status | ⬜ not in use (empty folder only. Credits do not list the icons either) |

## UI SFX

| Item | Detail |
| --- | --- |
| Name | UI Audio |
| Author | Kenney |
| License | CC0 1.0 Universal |
| Source | https://kenney.nl/assets/ui-audio |
| Scope | One title confirm sound (`ui_confirm.ogg`) |
| Status | ⬜ archived, not in use (title-screen confirm sound of the first 2D version) |

## Collision · hit SFX

| Item | Detail |
| --- | --- |
| Name | Impact Sounds |
| Author | Kenney |
| License | CC0 1.0 Universal |
| Source | https://kenney.nl/assets/impact-sounds |
| Scope | Player hit, collision, guardian appear, beacon impact |
| Status | ⬜ not in use (beacons and hits use original sounds) |

## Fonts

| Item | Detail |
| --- | --- |
| Name | Hakgyoansim Chilpanjiugae (학교안심 칠판지우개) Bold + Noto Sans CJK SC |
| Author | KERIS and Heumm Design / Google, Adobe and Noto CJK contributors |
| License | SIL Open Font License 1.1, both |
| Credit required | yes (OFL notice) |
| Source | https://copyright.keris.or.kr/ / https://github.com/notofonts/noto-cjk |
| Scope | All UI text. Noto is the CJK glyph and player-name fallback the hand lacks |
| Status | ✅ in use (as `MoonlitBeaconHand.ttf`, set 16% larger; `.tres` files keep the old Galmuri filenames) |

## Credits-screen copy

```text
Engine
  Godot Engine 4.7
  MIT License

Art and UI
  Moonlit Beacon · Original assets
  3D models created with Meshy

Music and sound
  Moonlit Beacon · Original music and sounds

Font
  학교안심 칠판지우개 · KERIS
  Noto Sans CJK SC · Google
  SIL Open Font License 1.1

Store integration
  godot-iap 3.6.1
  OpenIAP contributors · MIT License

Made by
  Hyo Dev
```

In-game credits (`ROWS` in `credits_panel.gd`) and the itch.io page
(`notes/release/store-page.md`) must match this copy. **Edit all three
together.**

## License texts

Copies of the license texts live in `apps/game/docs/licenses/` and each
plugin distribution folder.
We keep the three texts used from the start (`OFL-1.1.txt`, `CC0-1.0.txt`,
`GODOT-MIT.txt`) plus `NOTO-OFL-1.1.txt` added for shipping
internationalization.
Do not postpone license records.
