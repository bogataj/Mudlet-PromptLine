# PromptLine for Mudlet

**PromptLine is an unofficial Lua package for [Mudlet](https://www.mudlet.org/), the open-source MUD client.** It shows a read-only prompt beside the command you’re typing in Mudlet’s own editor.

This repository exists solely to develop, document and distribute PromptLine. [bogataj](https://github.com/bogataj) maintains the package independently of the [Mudlet project](https://github.com/Mudlet/Mudlet).

**[Download PromptLine 0.1.3 alpha](https://github.com/bogataj/Mudlet-PromptLine/releases/tag/v0.1.3)** · [Install and try it](#first-minute) · [Watch the demo](docs/demo.gif) · [Lua examples](#use-a-lua-script) · [UI integration](#use-promptline-from-a-ui) · [Troubleshooting](#compatibility-and-recovery)

Use a [Mudlet Public Test Build](https://www.mudlet.org/download/) with native command line placement. Windows stable 5.1.2 lacks this API. See [official Mudlet resources](#official-mudlet-resources).

## Why PromptLine?

Mudlet already lets Lua scripts place a label beside the native command line. We [tested this with Lua and Geyser alone](docs/VERIFICATION.md#comparison-with-stock-mudlet). Mudlet handles editing, history and completion.

With PromptLine, you can mirror a simple game prompt or choose a coloured prefix [without writing Lua](#first-minute). PromptLine remembers your preferences, measures the prefix and leaves room to type. Scripts and UIs can [supply full and compact versions](docs/API.md#full-and-compact-prompts) and let PromptLine switch between them as the available space changes.

| Before | While typing |
| --- | --- |
| ![The normal Mudlet input and footer in a test profile](docs/before.png) | ![Party member two has 18 percent health. The editable command still reads lo.](docs/party.png) |

In the [short demo](docs/demo.gif), a fictional party member’s health drops from 85% to 18% as the player types `look`. The draft stays intact. [Try it offline](#five-minute-exercise) or use your own script to supply live values. PromptLine never sends a command and keeps all game output in scrollback.

## First minute

Download [PromptLine.mpackage](https://github.com/bogataj/Mudlet-PromptLine/releases/download/v0.1.3/PromptLine.mpackage) and compare its [SHA-256 checksum](https://github.com/bogataj/Mudlet-PromptLine/releases/download/v0.1.3/PromptLine.sha256) with the [test report](docs/VERIFICATION.md). To build from source, see [Contributing](CONTRIBUTING.md).

You can try this offline. Start with a fresh test profile and leave any other input dock off.

1. In Mudlet’s **Package Manager**, choose **Install** and select `PromptLine.mpackage`. A new installation leaves the footer in place.
2. Enter `promptline on`. Look for `>` at the left of the input.
3. Enter `promptline text <green>Ready<reset> >`. Type a few characters after the green `Ready`. Clear the draft and the prefix stays in place.
4. Enter `promptline game` to clear the saved text and return to the game prompt. Offline you’ll see `>`.

**To stop**, enter `promptline off`. This restores the footer and keeps your prompt choices. **Toolbox → Compact input line** also releases the dock. Use `promptline on` to try another example.

`promptline help` lists the commands. `promptline status` shows the display source, placement, style and detection state. For the floating Find bar use Ctrl+F on Windows or Linux, Cmd+F on macOS.

## Choose a prompt

| I want to… | Type |
| --- | --- |
| Show a simple marker | `promptline text >` |
| Show coloured text | `promptline text <cyan>Scout<reset> >` |
| Clear the current override and show game text | `promptline game` |
| Recognise a line such as `Energy 42 >` | `promptline match ^Energy %d+ >$` |
| Return to Telnet prompt markers | `promptline match clear` |
| Try a dark input theme | `promptline style custom` |
| Restore the previous style | `promptline style default` |
| Keep all output | `promptline keep` |
| Turn off and clear saved choices | `promptline reset` |

**Game mode** starts with `>`. It mirrors a simple marked prompt such as `HP 85/100 >` in plain text. Some games send a Telnet Go Ahead or End of Record after *questions* too. PromptLine accepts only `>` or numeric HP, MP, SP or MV pairs followed by `>`. Other records stay in the console and leave the last accepted prompt alone. PromptLine keeps scrollback because [deleting a prompt can prevent another trigger from reading it](docs/VERIFICATION.md#why-scrollback-stays-visible). `promptline hide` explains this limitation.

**No marked prompts?** Choose `promptline game`, then set a whole-line match. Surround the exact line with `^` and `$`. Replace each changing number with `%d+` and keep the spacing exact. Wait for another line and check `promptline status`. The rule replaces marker detection until cleared. It also works on complete lines without markers. A fixed or scripted prompt works offline.

**Colours** apply to personal prompts. Use `<green>`, `<red>`, `<blue>`, `<cyan>`, `<white>`, `<yellow>`, `<orange>`, `<purple>` or `<#RRGGBB>`. Use `<reset>` to end a colour and `<<` for a literal less-than sign. Keep the entire value on one line within 512 UTF-8 bytes.

## Use a Lua script

Pick **one** example. With `promptline on`, paste it into a new script in Mudlet’s script editor, outside the PromptLine package. Save the script to run it. The examples are separate from the download.

| Example | What to expect | When it runs |
| --- | --- | --- |
| [Fixed text](examples/literal.lua) | A green `Ready` | Run once, then remove the script. PromptLine saves the text. |
| [Local clock](examples/clock.lua) | The time in hours and minutes | Keep the script enabled. It samples the clock on redraw, with no background timer. |
| [Health event](examples/event.lua) | Starts at `HP 100%` and turns red at 30% or below | Keep the script enabled. Run `raiseEvent("MyGame.Health", 18)` in Lua to try an update. |
| [Party demo](examples/party.lua) | Four fictional readings, or just member two in a narrow window | Run once per demonstration. Running it again restarts the five-second timer. |

The clock and health scripts register themselves again when PromptLine loads. See [how to switch or remove a script](docs/API.md#switch-or-remove-a-script) and [how to supply full and compact prompts](docs/API.md#full-and-compact-prompts).

### Five-minute exercise

Run [party.lua](examples/party.lua) as above. Start typing `lo` immediately. After five seconds, member two changes from 85% to 18% and turns red. Finish `look`. With a local test server, submit and recall it with Up. Offline, clear the draft. Remove the example script, then enter `promptline game` and `promptline off`.

## Use PromptLine from a UI

The [host example](examples/host.lua) lets a UI choose the available space and prompt content. PromptLine places the real editor and reports how tall it grows as the player types. No game or UI package is required for standalone use.

| Party overview | Wider sidebar |
| --- | --- |
| ![A synthetic UI shows the full party prompt and the draft lo.](docs/host-full.png) | ![The expanded sidebar leaves room for a compact 2:18% prompt. The same lo remains editable.](docs/host-compact.png) |

Scripts can [provide full and compact versions](docs/API.md#full-and-compact-prompts). PromptLine measures them and keeps room to type. A UI can also [hide just the prefix](docs/API.md#hand-off-placement) while the editor stays docked. The screenshots use a test UI with fictional data.

If your UI supports PromptLine, use its own layout controls to hand over the input. If you already enabled standalone mode, type `promptline off` first. The host can listen for `PromptLine.Ready` and check `PromptLine.status().ready` to support either installation order. See the [host API](docs/API.md#hand-off-placement) for the full contract.

## Compatibility and recovery

| Client | Result |
| --- | --- |
| Windows x64 PTB `5.1.0-ptb-2026-12-15-ed4ada3` | Docking tested with a loopback game. [Exact snapshot](https://make.mudlet.org/snapshots/3a48a7/Mudlet-5.1.0-ptb-2026-12-15-ed4ada3-windows-64.exe) |
| Windows x64 stable 5.1.2 | Missing native placement. Help and status work. The footer stays put. |
| Other builds, Linux and macOS | Untested. Support depends on the available functions. |

- **Input occupied** means another UI owns placement. Release that dock first or use its normal footer. Avoid another UI that continuously rewrites the bottom border.
- **Only `>` appears** while waiting for a match, when a script fails or when a prefix would crowd out typing. Check status and widen the window. Very narrow layouts release the dock. Type `promptline on` to retry.
- **Missing function** means this client cannot provide the requested feature. Use the tested PTB or leave the package off.
- **Settings warning** means changes may be temporary. Preserve the file and check write permissions and version before trying again.

[Report an issue](https://github.com/bogataj/Mudlet-PromptLine/issues/new/choose) with the build, platform, expected behaviour and a synthetic example. Never post real game logs, passwords or profiles. Follow the [security guidance](SECURITY.md) for sensitive issues.

## Privacy, updates and removal

Enablement, style, literal text and match rule are saved in `PromptLine.settings.json` under the profile directory. While docked, PromptLine also remembers the original bottom border and reserved height so a restart can reuse the space. Keep secrets out of literals and rules. PromptLine saves no commands, matched lines, scripted prompts or functions. Mudlet’s own command history and logging settings still apply.

For an upgrade, keep the previous archive, remove the package through Package Manager and install the new one. Settings survive removal. A previously enabled profile can resume docking. For a clean removal run `promptline reset` first, then uninstall. Unreadable or newer settings are preserved. User scripts live separately and must be disabled separately.

## Official Mudlet resources

- **Mudlet client** · [Website](https://www.mudlet.org/) · [Downloads and Public Test Builds](https://www.mudlet.org/download/) · [Source code on GitHub](https://github.com/Mudlet/Mudlet)
- **Mudlet packages** · [Installation guide](https://wiki.mudlet.org/w/Manual:Mudlet_Packages) · [Package directory](https://packages.mudlet.org/packages) · [Package repository on GitHub](https://github.com/Mudlet/mudlet-package-repository)

Thanks to the Mudlet team and to Morquin for the [command line placement API in Mudlet PR #13227](https://github.com/Mudlet/Mudlet/pull/13227). It lets PromptLine position the native editor while Mudlet handles typing, completion and history.

The PromptLine alpha is available through [this repository’s releases](https://github.com/bogataj/Mudlet-PromptLine/releases). It has not been submitted to Mudlet’s package directory.

[MIT licence](LICENSE) · [Credits](CREDITS.md) · [Building and testing](CONTRIBUTING.md) · [Security](SECURITY.md)
