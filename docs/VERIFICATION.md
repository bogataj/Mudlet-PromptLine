# PromptLine 0.1.3 · GitHub alpha verification

17 December 2026 · Windows NT 10.0.26300 x64 · CPython 3.13.5 · Lua 5.1 from Mudlet · Automated checks and screenshot review by Codex. Human review pending.

**Local suite passed.** The archive `dist/PromptLine.mpackage` is 37,351 bytes. Its SHA-256 matches `dist/PromptLine.sha256`.

`ec7c47999c2905d4ce6c1a28d17e6c8905a9c771b7062e8e775726cc8682d1d8`

## Reproduce

See [build prerequisites and lab setup](../CONTRIBUTING.md). Run `python tools/verify.py` for an independent build, Lua checks and archive verification. The full Windows run used a saved copy of the previous PromptLine archive for the upgrade test.

```text
python tools/verify.py --clients --compact --upgrade .lab/PromptLine-0.1.2.mpackage
```

The runner executes `python tools/build.py build`, `test` and `check`, followed by isolated `python -X utf8 tests/lab.py` scenarios. The archived bytes remained unchanged throughout the run. A second build from a clean source export produced identical bytes. The local suite excludes GitHub Actions, remote lint and upstream validation. See the [package repository review](PACKAGING.md).

## Profile scripts

On 17 December 2026, `python tools/verify.py --clients` passed with the updated [examples](../README.md#use-a-lua-script) and the unchanged 0.1.3 archive. The Lua 5.1 suite ran 424 runtime checks and 22 example checks plus assertions. It covered a package reinstall, ignored duplicate and invalid health readings, and checked that a pending party update and a health event left a hosted display alone.

Run `python -X utf8 tests/lab.py scripts` to repeat the [offline scenario](../tests/scripts.lua) on Windows x64 PTB `5.1.0-ptb-2026-12-15-ed4ada3`. The health script loaded before the package and showed 82% on activation. Reloading it after installation kept two named handlers and showed 18% in red after an event. The clock and literal examples displayed the time and `Ready`. Running the party demo twice left one timer. The label changed from 85% to 18% and the timer registration disappeared. Reset and uninstall restored the footer and original border. See [host integration](#host-integration) for the fifth example.

## Comparison with stock Mudlet

On 17 December 2026, a separate comparison used four fresh profiles on Windows x64 PTB `5.1.0-ptb-2026-12-15-ed4ada3`. Each started with zero installed packages. A loopback server sent `HP 85/100 >`, `Choose a door?` and `HP 18/100 >`, each followed by Telnet Go Ahead. The harness typed `lo` after the first reading and finished `look` after the second.

| Setup | What happened while typing |
| --- | --- |
| Default input | The readings stayed in the console. No prefix appeared beside the draft. |
| [Mudlet placeholder](https://github.com/Mudlet/Mudlet/pull/13250) set to `HP 85/100 >` | The hint disappeared when typing began. |
| Stock Lua with [`Geyser.MainCommandLine`](https://wiki.mudlet.org/w/Area_51#Geyser.MainCommandLine.2C_PR_.2313227_merged), `Geyser.Label` and `tempPromptTrigger` | A short script matched the HP format and updated a coloured label in a fixed 170 px space beside `lo`. |
| [Published 0.1.3 archive](https://github.com/bogataj/Mudlet-PromptLine/releases/tag/v0.1.3) with `promptline on` | PromptLine mirrored both readings in plain text beside `lo` and measured the prefix at 140 px in this profile. |

Both inline displays kept the first reading through the question. All four profiles retained the console lines, sent exactly `look\r\n` once and recalled `look` with Up. The harness used Windows key messages. Physical keyboard checks remain open.

The Lua example reproduced the live inline display using Mudlet alone. PromptLine packages that behaviour with player commands, per-profile preferences, automatic sizing and [layout controls for other UIs](#host-integration).

## Archive and standalone results

- **Archive** passed Lua 5.1 compilation of all components and the extracted script, metadata, icon, XML order, file allowlist, content checks, rebuild comparison and checksum verification. Five invalid metadata fixtures were rejected.
- **Stubs** passed 424 explicit checks plus assertions and five examples. Coverage includes untrusted markup, malformed UTF-8, section validation, detection changes and failed registration, provider errors, recursion, coalescing, partial placement, style and border ownership, hidden or replaced labels, stale handles, both load orders and cleanup. Settings tests covered failed writes, backup recovery, inaccessible files, malformed and newer data. In the final Windows run 1,000 identical status records took 3 ms and caused zero extra placements. This measures the Lua test harness only.
- **Stable 5.1.2** accepted the baseline command and Up recall. The package reported missing `setMainCommandLineGeometry`, refused activation and uninstalled. Bottom border unchanged.
- **[Official PTB](https://make.mudlet.org/snapshots/3a48a7/Mudlet-5.1.0-ptb-2026-12-15-ed4ada3-windows-64.exe)** `5.1.0-ptb-2026-12-15-ed4ada3`. Download SHA-256 `52ff0b5396bbb296d19841f429e5a8a0965a505fee77e34eb91b4dcba026f16d`. Tests used a private desktop and disposable portable profiles, either offline or connected to an ephemeral loopback server. No existing game session or credentials.
- **PTB** passed GA question retention, plain mirroring of a coloured HP prompt, negotiated EOR, split GA, an unmarked line under a custom rule, disconnection and reconnection. Key messages typed `lo`, changed prompt widths and health values, finished `look` and submitted it. Baseline and active application bytes combined were exactly `look\r\nlook\r\n`. Native reset, foreign placement refusal, theme and border restoration, removal while enabled, alias routing and ten additional install/enable/disable/remove cycles passed.
- **Editing** compared the same sequence before and after docking. Left-arrow insertion, Home, End, replacing selected text across a redraw, echo, Up recall, Tab completion of a supplied suggestion, local alias handling, empty input, command separators and programmatically inserted multiline text passed. With Telnet echo negotiation a four-character dummy value showed four masking dots in each capture. Application data matched byte for byte, 38 bytes per run.
- **Appearance** passed with a light console. Zooming from 14 to 19 points grew the prefix from 96 to 128 pixels and editor height from 32 to 39 pixels. The draft survived. A Geyser main command line took over. PromptLine released the dock, restored the prior stylesheet and border and stayed released after the new owner was removed.
- **Compact** passed in standalone and synthetic hosted modes. The runner opened Toolbox, navigated to the reviewed Compact input line row and activated it with key messages. The native footer and original border returned, the label disappeared, the draft `dasd` stayed intact and the detached handle became inactive. Separately, changing `compactInputLine` via `setConfig` did **not** release placement on this PTB.
- **Restart** used two offline processes and one disposable saved profile. A 13-pixel pre-existing border, enabled state, custom style, rule and literal survived with a single editor reservation. The temporary scripted override did not persist. Reset restored 13 pixels. The runner terminates the first child after saving.
- **Upgrade** from 0.1.2 (SHA-256 `e517506442ae5299295c4a4c19232a2b1b07bdfefc2985a1b6e814924b0a2bc5`) passed. Uninstall, install, restoration of saved preferences, invalidation of the old API, reset and removal all ran offline.
- **Synthetic host** passed with a sidebar and status bar. Reducing the available width from 520 to 365 pixels changed the [full display](host-full.png) to the [compact display](host-compact.png) with `lo` intact. A three-line command grew the reservation and survived a provider error. Switching to a literal recovered. Detach, native reset and uninstall while attached all returned zero height to the host. A previous handle could no longer update the display.

The [before](before.png), [typing](party.png), [removed](removed.png) and [demo](demo.gif) captures illustrate the PTB scenario using synthetic data. The two synthetic host screenshots matched the earlier captures byte for byte.

## Why scrollback stays visible

Run `python -X utf8 tests/lab.py ordering`. The [test-only reproduction](../tests/ordering.lua) registers exact-match readers around a synchronous deletion. The loopback server sends a neighbouring question, then `HP 42/100 >` followed by GA. Both readers saw the same original record with PromptLine active. The fixture cleared the window and repeated the same input with the deletion enabled.

The earlier reader saw the record again. The later reader did **not** see the original record after `deleteLine()`. The question remained visible. A full label and exact match therefore cannot guarantee that another script will see the same game output. The shipping package contains no deletion call. `promptline hide` refuses the request. This finding applies to the tested PTB.

## Host integration

Run `python -X utf8 tests/lab.py host`. The [lab scenario](../tests/host.lua) installs the [public example](../examples/host.lua) as a temporary XML package in two fresh profiles, once before PromptLine and once after it. Both orders passed. No external UI was required.

The fixture confirmed that a second owner was refused. It checked the native label text, colour, visibility, alignment and reserved height. Narrowing the available space switched to the compact prompt. Hiding the prefix freed the entire width for editing. A replacement callback restored a full prompt. The draft remained `lo` through these changes. The loopback server received exactly `look\r\nlook\r\n` per profile for baseline and hosted submission together.

Removing PromptLine released the reservation and invalidated the handle. Reinstallation allowed the host to attach on Ready. Removing the host released the editor and left PromptLine available for standalone use.

## Open checks before broad testing

- [ ] In another disposable profile, compare physical keyboard focus, caret movement, selection, undo, paste, completion, spellcheck, echo, history, separators, multiline input and dummy password masking with the ordinary footer. Exercise both Compact and `promptline off`.
- [ ] Inspect hosted layouts for visual overlap and legibility. Test Find, fullscreen, MultiView, more fonts and scale factors, high contrast, keyboard-only setup and a screen reader.
- [ ] Check normal interactive shutdown, crash recovery, long-session resource counts and other UI combinations. No real login, live game, game-specific parser or server-side behaviour was required or tested.
- [ ] Test a stable client with the placement API, Linux and macOS. Defer game-colour extraction unless console selection is preserved. Keep all scrollback.
- [ ] Review the [complete matrix](PLAN.md#7-verification-matrix), support path and artwork for broad distribution. Recheck the upstream workflow, name availability and parser before any separately authorised submission.
