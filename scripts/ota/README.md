# Test app for code push

Builds a separate test app that gets game updates without a store, through the Godot Code Push addon in
`apps/game/addons/code_push/` and a [Codemagic Patch](https://github.com/codemagic-ci-cd/codemagic-patch) server
on this Mac. The store app, its saves and its data are untouched: the test app has its own ID
(`com.crossplatformkorea.moonlitbeacon.otatest`), and purchases and sign-in are left out.

The addon is a copy of `addons/code_push` from [godot-code-push](https://github.com/hyodotdev/godot-code-push),
which is not public yet. Change it there and copy it here again.

## In the store app

Code push is off. `[code_push]` in `project.godot` has no key, and without one the addon reads no update, runs
none and asks no server. `apps/game/tests/test_code_push.gd` fails when a key appears there.

Turning it on is a decision of its own. It needs a server that players can reach over HTTPS, a signing key kept
outside the repository, a look at the privacy page (the server sees each player's address), and a store update.

## Try it

You need Godot with its export templates, Xcode, Docker, and a clone of `codemagic-patch` with its dependencies
installed and `@codemagic/patch-shared` built. Android also needs the SDK, and `OTA_HOST=127.0.0.1` in front of every
command. For an iPhone that cannot find this Mac by name, put the Mac's Wi-Fi address in `OTA_HOST`.

```bash
export CODEMAGIC_PATCH_DIR=../codemagic-patch
node scripts/ota/ota.mjs server up                        # once; makes an app for each platform
node scripts/ota/ota.mjs build ios                        # or android
node scripts/ota/ota.mjs install ios
node scripts/ota/ota.mjs serve                            # keep it running in another terminal
node scripts/ota/ota.mjs publish ios "what it changes"    # after changing the game
node scripts/ota/ota.mjs revert ios                       # back to the app as installed
node scripts/ota/ota.mjs server down                      # keeps the server's data
```

Start the app to receive an update, close it fully, and start it again to run it. The line at the top of the
screen says which update runs. An iPhone must be on the same Wi-Fi as this Mac and asks once to use the local
network. Until someone presses Allow on the phone every check fails at once with `result 9` or `result 13`, and
nothing reaches `serve`; the switch is in Settings, Privacy & Security, Local Network. Android goes
through `adb reverse`, which `install` sets up; run `install` again after a reconnect.

The server has no real sign-in, so it only listens on this Mac. `serve` passes on published release files to the
phone and nothing else. The dashboard is at `http://localhost:8080`. The server names releases itself (v1, v2, ...),
and `revert` turns off every one of them.

## Break it on purpose

Add one or more of these after `build <platform>` or `publish <platform> <notes>`. Only the staged copy changes.

| Name | What it does |
| --- | --- |
| `attack-crash` | The app crashes when the hero strikes |
| `start-crash` | The app crashes before the title |
| `new-text` | The start prompt reads "Updated over the air" |
| `no-keys` | The update settings stay empty, as in the store app. For `build` only |

Build with `attack-crash` and publish without it to see an update fix a crash. Publish with `start-crash` to
see it rolled back after two failed starts. Build with `no-keys` over an app that has an update to see that the
store app would ignore it.

## What an update can carry

Scripts, scenes, art, sound, shaders and translations. The engine, native plugins, permissions,
`project.godot` and the addon itself need a store update. Make an update with the same Godot version as the
app it is for. The server remembers the engine of each app version and refuses an update from another one
("Fingerprint disagreement"), so a store build made with a new Godot needs a new version number.

Everything goes to `builds/ota/`, which is not in git, including the test signing key.
