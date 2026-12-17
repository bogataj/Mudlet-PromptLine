# PromptLine · standalone Mudlet package plan

**Implementation plan · 13 December 2026 · Local verification update 17 December 2026**

**Current decision** · Release [0.1.3](RELEASE.md) as a GitHub prerelease for compatible test builds. The [verification report](VERIFICATION.md) records current behaviour and gaps. Test the [host contract](API.md#hand-off-placement) using the public example. PromptLine retains all console output because [a synchronous deletion affected a later reader](VERIFICATION.md#why-scrollback-stays-visible). Upstream validation and submission remain deferred.

Read [the shared instructions](../AGENTS.md) and [implementation checklist](../START-HERE.md) alongside this plan. This document describes intended behaviour. Verify each feature before claiming support.

Build a small, independent package that puts a read-only prompt immediately before the cursor in Mudlet's real command line. A player can use it without writing Lua. A scripter can replace the prompt completely. The first public test should establish whether a package meets players' needs across games. Use disposable profiles without modifying the client or any other project.

**First deliverable** · An installable `PromptLine.mpackage`, an isolated mock game and a short recording showing a coloured prompt changing mid-command. Prove that the command stays intact, that the game receives only the intended bytes and that removing the package restores the profile.

| For a decision about… | Start here |
| --- | --- |
| Player experience and minimum Mudlet build | [Scope](#1-what-players-should-experience) and [compatibility](#2-establish-the-compatibility-boundary) |
| How to develop the package | [Commands and API](#3-player-commands-and-lua-contract) and [implementation](#4-implementation-work) |
| How to contribute and what to ship | [Official checks](#5-packaging-and-contribution-checklist) and [deliverables](#6-repository-and-build-deliverables) |
| When to invite testers and publish | [Verification](#7-verification-matrix) and [milestones](#8-milestones-and-release-decisions) |

## 1. What players should experience

A player types only `look` in the following example.

```text
[HP 820/900  SP 72/100] > look
```

If HP changes while the player edits, the prefix updates. The caret, selection, editing history and completion continue to belong to Mudlet. Home and Ctrl+A affect only the editable text. Enter uses the player's existing aliases, command separator, echo, history and post-send selection preferences. The prefix never enters the editable buffer, outgoing data or command history.

- **Default appearance.** Inherit the profile's look and font as closely as the API allows. Leave the input stylesheet, command highlighting and placeholder alone. Offer an optional coordinated style with explicit reset.
- **Game prompt.** Mirror a recognised single-line prompt in plain text. Keep every line in the main console. A player can replace the prefix with a simple `>` and still use game data elsewhere.
- **Personal prompt.** Accept fixed text or the result of a Lua function, including colours. This works even on games without prompt markers. A script can refresh it on a timer or on any game-specific event.
- **Easy exit.** One local command restores the normal footer. Mudlet's Compact input line control remains an independent way out. Explain the floating Find bar and Ctrl+F or Cmd+F in the quick start.
- **Boundaries.** No client changes, TinyFugue interpreter, script importer, game-specific parser, automatic commands, protocol negotiation, second input field, recent-command panel, split history display, custom history, or dependency on another package. Defer a settings window, multiline *prompts*, arbitrary floating placement, and replaying prompts beside past commands. Multiline *command editing* is essential from day one.

Credit TinyFugue users for the workflow, Morquin for the placement API, tobfon for the related experiment and Vadi for suggesting the package trial. Describe this as an independent implementation. Do not copy code or assets from those projects or imply endorsement.

## 2. Establish the compatibility boundary

[Placement PR #13227](https://github.com/Mudlet/Mudlet/pull/13227) merged on 8 December 2026. The [5.1.2 release](https://github.com/Mudlet/Mudlet/releases/tag/Mudlet-5.1.2) dates from 26 November and the installed copy lacked placement. The earlier prototype used a development build at [fc0a84d](https://github.com/Mudlet/Mudlet/commit/fc0a84d8a5adcdcafe5611f212848d1024449911). Record the exact working public test build (PTB), platform and date before inviting testers. Never infer support from a version string alone.

| Capability | Check and behavior |
| --- | --- |
| Native placement | Require `setMainCommandLineGeometry`, `getMainCommandLineGeometry` and `resetMainCommandLineGeometry`. Test movement and height events on each advertised build. |
| Layout | Check main window, border and font getters, bottom border setter, Geyser label, rendered size measurement and handler cleanup. Fail before mutating anything when required functionality is missing. |
| Game prompt | Use Mudlet's [prompt triggers](https://wiki.mudlet.org/w/Manual:Mudlet_Object_Functions#tempPromptTrigger) for Go Ahead (GA) or End of Record (EOR). A game may use neither. Offer explicit matching or a custom prefix. |
| Colour and style | Test colour extraction in isolation. Fall back to escaped plain text if unsafe. Only offer input styling when both stylesheet read and write work. |
| Unsupported builds | Install quietly apart from one compatibility message. Keep help and status available. No placement, capture, suppression, style or border changes. Provide the tested build link and uninstall instructions. |

Reproduce each claim in a fresh profile without any other package before advertising it. Use [Mudlet's official downloads](https://www.mudlet.org/download/) for the PTB pilot so testers can participate without compiling a client.

## 3. Player commands and Lua contract

Use one anchored, namespaced alias for `promptline` with an optional argument tail, routed to functions. Never claim `prompt`, `input`, `pl` or another game's commands. Handle unknown subcommands locally. Only an explicit help request prints the full page. All changes provide a one-line confirmation or a corrective message.

| Proposed command | Result |
| --- | --- |
| `promptline`, `promptline status` | Show effective state, source, placement, scrollback setting and any reason for suspension. |
| `promptline help` | Give a three-step start, examples and recovery instructions. |
| `promptline on` | Opt into docking. Start with `>` while waiting for a recognised game prompt. Preserve scrolling text by default. |
| `promptline off` | Stop capture first, restore owned UI changes, remember preferences. |
| `promptline game` | Clear the custom display override and show the detected prompt again. |
| `promptline text <green>Ready<reset> >` | Set a literal coloured prefix. Treat remaining text as data. |
| `promptline match <pattern>`, `promptline match clear` | Preview a whole-line pattern for non-GA games or narrow a GA match. Clear returns to marker detection. |
| `promptline keep`, `promptline hide` | Keep all prompts. The hide command explains why removal is unavailable on the tested build. |
| `promptline style default`, `promptline style custom` | Restore the previous look or select the opt-in theme. |
| `promptline reset` | Disable, clear stored package preferences and runtime overrides, retain user scripts. |

**First install.** Show one brief introduction, including the compatibility result and `promptline on` / `promptline off`. Stay inactive until enabled. On later loads restore the player's choice silently when placement is free. Preserve every line of game output across reconnects.

**Proposed public surface.** One global table, `PromptLine`. Keep helpers local. Methods return success or `nil, reason` for invalid requests. Document callback invocation, allowed results, escaping, lifetime and error behavior before freezing v1.

- `enable()`, `disable()`, `status()`, `reset()` and `command(text)` are the same operations used by aliases. Return a copy from `status()`, without command text or captured prompts.
- `setPrompt(value)` selects a tagged string, structured prompt or trusted Lua callback. `resetPrompt()` returns to game mode. `refresh()` schedules one update. `setStyle("custom")` opts into a theme and `setStyle("default")` restores the previous owned style.
- `setMatch(patternOrNil)` and `setScrollback("keep"|"hide")` use the same validation as the commands. Hiding returns a refusal.
- `attach(options)` hands placement to PromptLine for one host. The returned handle provides deferred refresh, immediate rendering, visibility, prompt replacement and detach. Hosted prompts can hide the prefix with `false`. See the [API guide](API.md).
- Expose `PromptLine.Ready`, `PromptLine.Enabled`, `PromptLine.Disabled(reason)` and `PromptLine.PromptChanged` via `raiseEvent`. Use a ready check plus a named event for either load order. Emit changes once after a successful update, without broadcasting raw input or server text.
- Give the callback a read-only-by-copy snapshot with `text` (last accepted plain prompt or nil), `source` and connection state. No typed command. Games supply their own stats through the user's scripts. Provide an escaping helper for untrusted text embedded in a coloured result.

Example for the planned API, saved as a separate user script so package upgrades preserve it. Here `myHP` stands for a value supplied by the player's own trigger.

```lua
local function configurePrompt()
  PromptLine.setPrompt(function()
    local hp = tonumber(myHP)
    if not hp then return "> " end
    local colour = hp < 100 and "<red>" or "<green>"
    return colour .. "HP " .. hp .. "<reset> > "
  end)
end

registerNamedEventHandler("MyInlinePrompt", "configure", "PromptLine.Ready", configurePrompt)
if PromptLine and PromptLine.status().ready then configurePrompt() end
```

After updating the value, the user's trigger calls `if PromptLine then PromptLine.refresh() end`. The user enables docking separately. Include tested examples for a simple literal, a conditional colour, a clock, a user-supplied game event and a package integration. No example should require sending anything to a game.

## 4. Implementation work

### A. Keep placement independent from content

1. Build a minimal Lua 5.1 package with a label and the real command line. Use the [native geometry interface and tests](https://github.com/Mudlet/Mudlet/blob/development/src/mudlet-lua/tests/MainCommandLineGeometry_spec.lua) as the reference. Choose one geometry writer. Use a uniquely named Geyser label and direct geometry calls in the first version. Do not add a competing Geyser.MainCommandLine owner.
2. Check for an existing placement before acquiring the line. If occupied, stay inactive and explain the conflict. Record the current borders and stylesheet. Read the actual window size, subtract left and right borders and anchor above the original bottom border. Add only the current input height to that border. Never accumulate it on each resize.
3. Compute width using the rendered label's size hint and the current font. Disable Qt's default label indent, match first-row padding and test the baseline with `> dasd`. Preserve Unicode, trailing space and colours. Reserve typing room first, collapse long prompts to `>`, then hide the label or release placement if too narrow. Keep the original in scrollback whenever shortening would lose information.
4. Place with `setMainCommandLineGeometry("main", x, y, width, height, maxHeight)`. Keep the bottom fixed during wrapping. On `sysMainCommandLineHeightChanged` use the actual height to reposition the label at the first row and update reserved space. Respect height limits. Recalculate on resize, font, scale and layout changes. Coalesce bursts, cache unchanged measurements and guard nested events when the footer disappears.
5. On outside movement or reset, release ownership. Check geometry during resize because the footer can return before the move event. Never retake the line on the next resize. If another package changes the border or stylesheet, avoid writing back stale values. Only reset geometry still owned. Test failure halfway through activation as carefully as success.
6. Keep the default style untouched. In custom mode validate font and colour values and test focus, inactive selection, spellcheck, contrast and multiline padding. Keep essential information available without colour, mouse hover or visual alignment.

### B. Recognise prompts without losing game output

- Model the **detector**, **display override** and **scrollback policy** separately. A prompt marker ends a record. It does not establish that the text is an ordinary status prompt. Login names, passwords, character creation, menus, pagers and confirmations can all be marked.
- Begin in mirror mode. Reject empty, partial, excessively long or mixed output records. Avoid guessing from a trailing `>`. For custom matching, validate a bounded, anchored pattern against preview samples, reject empty matches and keep the last good configuration on errors. Use a single active detection path per line. Prefer a simple literal or narrow pattern. Document unsupported unterminated records.
- Keep all output visible. The [ordering test](VERIFICATION.md#why-scrollback-stays-visible) shows that even synchronous deletion can break another script’s trigger. Keep that reproduction available when evaluating future client capabilities. Never delete lines on a timer.
- Evaluate [Mudlet's colour helpers](https://github.com/Mudlet/Mudlet/blob/development/src/mudlet-lua/lua/GUIUtils.lua) on a fresh profile. They can change the console selection. Test selection preservation and cost before enabling them. Preserve verified foreground and background runs where possible. Render server characters literally, including angle brackets, entity-like strings and markup-looking text. Never interpret game text as HTML, Lua, a link or a command.
- For custom strings and callback results, document a small validated subset of Mudlet-style colour tags such as `<green>` and `<reset>`. Provide explicit RGB support and escaping tests. Format through safe text spans. Do not promise full ANSI or arbitrary rich text. Reject multiline or oversized results, catch errors with `pcall`, guard recursive refresh, fall back to `>`, keep output visible, and issue one deferred diagnostic per failure episode.
- Never inspect, modify or resend the command buffer. Avoid send-request hooks, global function overrides, simulated keystrokes, outgoing filters and command re-echo. No polling loop, telemetry, dynamic code evaluation or bundled updater.

### C. Lifecycle, storage and integration

- Initialise once on profile load or the matching `sysInstallPackage`. Publish readiness after the API is usable. Scope `sysUninstallPackage` to this package. Track IDs or use named handlers and timers. Separate persistent controls from resources active only while enabled. Remove every owned alias, trigger, handler, label, deferred update and global on uninstall. Invalidate callbacks from earlier sessions.
- Store only schema-versioned preferences under `getMudletHomeDir() .. "/PromptLine.settings.json"` outside the installed package folder. Use a validated data-only format and safe replacement. Handle missing, corrupt and newer settings without overwriting unknown data. Never save callback code, captured lines, credentials or command history. Keep literal preferences and rules local. Explain retention and `promptline reset` before uninstall.
- An optional callback is registered afresh by the player's separate script. Verify hot reinstall, reload and both script orders. Clear captured state on reconnect. An external reset should leave the player in control across restarts.
- **Host integration.** Decline placement when another UI owns the dock. The host supplies bounds, reserves space and provides display values. PromptLine alone places the native input after explicit handoff. Test both installation orders and external takeover with a synthetic host. Keep game-specific behaviour and host-specific tests in the consuming project.
- **Optional dependency.** PromptLine has no package dependencies. Consumers check availability at runtime, support either load order and offer the ordinary footer when PromptLine is absent. Never install another package silently.
- Keep the new repository independent. Port only reviewed, reusable behaviour with permission. Exclude private game knowledge, fixtures based on real play, profiles, credentials, bridge addresses, private paths and screenshots containing conversations.

## 5. Packaging and contribution checklist

See the [17 December repository review](PACKAGING.md) for submission routes, examples and the local archive checks.

The following sources were checked on 13 December 2026. Recheck them at submission, especially the [repository validation workflow](https://github.com/Mudlet/mudlet-package-repository/blob/main/.github/workflows/validate-mpackage.yml). The [reviewed repository revision](https://github.com/Mudlet/mudlet-package-repository/tree/3491ab4c6544dcfed627aef9f94ed58b0791c98c) records the baseline.

| Authority | Action |
| --- | --- |
| [Package repository submission instructions](https://github.com/Mudlet/mudlet-package-repository#submit-a-package) and validation workflow | For a normal first PR add only `packages/PromptLine.mpackage` to the package repository. Keep source, screenshots, checksum and notes in the project repository or release. Leave the index to CI. Use a regular ZIP with ordinary files, no symlinks, simple filename and root `config.lua`. |
| [Metadata parser](https://github.com/Mudlet/mudlet-package-repository/blob/main/upload-site/app/lib/packageParser.ts) and [upload code](https://github.com/Mudlet/mudlet-package-repository/blob/main/upload-site/app/api/upload/route.ts) | Emit all six workflow fields below as nonempty plain assignments with spaces around `=`. Use double quotes or Lua long strings. Keep metadata small, with no executable logic. Match the package name and author exactly across updates. |
| [Package index](https://packages.mudlet.org/packages) | No case-insensitive PromptLine entry found on review. Recheck the index, open PRs, installed names and alias conflicts before release. The validator rejects a case-insensitive duplicate name with a different author. This check does not reserve the name. |
| [Repository review checks](https://github.com/Mudlet/mudlet-package-repository/blob/main/.github/workflows/validate-mpackage.yml) | Scan the complete archive. The workflow flags `os.exec` matches, `lfs.rmdir` and new or changed occurrences of `sysDataSendRequest` for manual review. This design needs none of them. Inspect any finding and explain it to reviewers. |
| [Mudlet Packages manual](https://wiki.mudlet.org/w/Manual:Mudlet_Packages) and [indexer](https://github.com/Mudlet/mudlet-package-repository/blob/main/reindex.lua) | Provide an original 512 × 512 PNG icon, one-line title, Markdown description, examples and a screenshot. The icon size is recommended. The indexer looks under `.mudlet/Icon/`. No required third-party packages. |
| [Best practices](https://wiki.mudlet.org/w/Manual:Best_Practices#Package_and_Module_best_practices) | Namespaced API, local variables, reusable functions, event-based extensions, installation help, unique responsive widgets, tracked temporary registrations, forward-slash paths, complete removal and repository updates. Keep features independently switchable. Use existing fonts. Bundle and license any custom font if later required. |
| [UI philosophy](https://github.com/Mudlet/Mudlet/blob/development/UI-design-philosophy.md) and [community conduct](https://github.com/Mudlet/Mudlet/blob/development/docs/CODE_OF_CONDUCT.md) | Make basic use simple, advanced options discoverable, instructions accessible and discussions constructive. Keep player strings together for future translation. Ask permission before quoting testers. |

### Release metadata and archive

The package name is `PromptLine` and the author is `bogataj`. Keep the stable archive filename `PromptLine.mpackage`. Review [promptline.json](../promptline.json) as the single source for the version, creation timestamp and listing text. The builder emits the six required fields and the icon name in `config.lua`. Inspect the generated file after any metadata change.

Include the tested build link, verified limitations, scrollback default, support link and current screenshot in final copy. Preview the actual rendering in both the Package Manager and website. Keep the uncompressed config and icon individually below the website's [2 MiB metadata budget](https://github.com/Mudlet/mudlet-package-repository/blob/main/upload-site/app/lib/packageArchive.ts).

```text
PromptLine.mpackage
├── config.lua
├── PromptLine.xml
├── .mudlet/Icon/PromptLine.png
└── LICENSE
```

### Scope of contribution rules

[Mudlet's core contribution guide](https://github.com/Mudlet/Mudlet/blob/development/docs/CONTRIBUTING.md) covers contributions to the client. Adopt focused changes, human review and testing, traceable licences and honest AI attribution in the standalone project. Record assistance using the actual tool and model in the `Assisted-by: AGENT_NAME:MODEL_VERSION` format when applicable. An agent must never add a human's `Signed-off-by` trailer. Keep a credit and licence inventory for code, artwork and examples. See the [MIT licence](../LICENSE) and [credits](../CREDITS.md).

If the pilot reveals a missing API, prepare a minimal reproduction, the affected build, expected and actual results and anonymised evidence. Discuss a focused fix only after maintainer approval. Keep any client contribution separate from the package submission.

## 6. Repository and build deliverables

Keep the implementation in this standalone **PromptLine** project. Use Lua 5.1 and Mudlet's bundled APIs. The [local builder](../tools/build.py) produces the ordered XML, config and reproducible ZIP directly. Run [local verification](../CONTRIBUTING.md) after changes. Players only need the archive.

| Deliverable | Contents |
| --- | --- |
| Source and build | Project manifest, ordered Lua files for lifecycle, settings, detection, formatting, rendering, placement, API and commands, original icon source and export, one documented build command and ignored build output. |
| Test tools | Plain Lua tests with Mudlet stubs, synthetic transcripts, loopback Telnet fixture, disposable-profile runner, package validator, accessibility and platform checklist. No production connection details. |
| Player docs | README with before/after screenshots, alt text, compatibility table, install/upgrade/uninstall, first minute, simple and scripted use, recovery, privacy, troubleshooting and support. Built-in help and metadata use the same examples. |
| Developer docs | API signatures, events and load order, error results, supported colours and matching rules, layout ownership, settings schema, architecture, example adapter, migration guide from the TinyFugue workflow with original Lua equivalents. |
| Project stewardship | LICENSE, credits, CHANGELOG, CONTRIBUTING, conduct and security contact, issue template requesting a sanitised reproduction, PR template with test evidence, maintainer release and rollback checklist. |
| CI and release | On pushes to `main` and on pull requests, run Lua 5.1 syntax, lint, unit tests, package build, XML parse and archive validation. Check script order, duplicate names, metadata consistency, icon path, missing assets, unsafe paths, privacy and unexpected files. Attach the tested artefact and SHA-256 digest. Keep publishing a separate action. |

## 7. Verification matrix

Use a fresh isolated profile and a mock game restricted to loopback. Compare baseline and enabled runs under identical Mudlet settings. Run the actual archive through Package Manager installation. Simulated lines alone cannot validate a real Telnet marker, keyboard focus, native history or Enter.

| Test area | Evidence required to pass |
| --- | --- |
| Command integrity | Type and submit normal commands, aliases, empty input, command separators, paste and multiline text. Compare received bytes, command echo and history with baseline. Check tab completion, undo, Home, Ctrl+A, spellcheck, selection after submit and password masking using dummy data. No prefix, duplicates or lost keys. |
| Live updates | Change a short prompt to a long one with text selected mid-command. Exercise repeated updates, manual refresh, callback failure and recovery. Confirm editing location and selection survive. No recursion, stale label or diagnostic flood. |
| Detection | GA, EOR, no marker, custom pattern, split packets, repeated prompts, blank records, text plus prompt, fake prompts in chat, pager, login, password, menu, reconnect and character switch. Only an explicitly confirmed full prompt may disappear. Check transcript, logs and other triggers in both orders. |
| Formatting | Plain colour, multicolour, ANSI-derived runs, literal HTML and colour-like server text, Unicode, CJK, combining marks, emoji, trailing spaces, invalid patterns, wrong return types and excessive lengths. No markup execution or damaged selection. |
| Layout | Windows, macOS and Linux on identified builds. Light/dark profiles, existing stylesheet, multiple fonts, 100/125/150/200% scaling where available, narrow windows, sidebars, MultiView, Find, fullscreen and wrapped commands. Capture aligned first rows, maximum height and recovery after shrinking. |
| Coexistence | Empty profile, Mudlet starter UI, Geyser placement, synthetic host with footer and dock, custom bottom panel, external move, reset and Compact toggle. Reverse load order. Verify no ownership fight or overwritten settings. Explicitly document incompatible combinations. |
| Lifecycle | Unsupported build, install mid-session, restart, reload, upgrades, corrupt and future settings, reset, interrupted placement and ten install/enable/disable/uninstall cycles. Compare resource counts, border, stylesheet and footer against baseline. No stale handlers or timers. |
| Accessibility and performance | Keyboard-only setup and exit, high contrast and screen-reader test with scrollback retained. Replay a synthetic burst of 1,000 prompts, record timings and placement count against baseline. Unchanged prompts must not trigger repeated placement. Check responsiveness on a real keyboard. |

For every supported combination record the exact build, OS, profile contents, steps, result, reviewer and evidence. Mark untested combinations explicitly. A passing headless test cannot establish visual alignment, accessibility or native text editing. Treat lost commands, hidden questions, privacy leaks, broken cleanup and inaccessible recovery as release blockers. Downgrade unproven optional features to safe defaults and disclose them.

## 8. Milestones and release decisions

The thresholds below are project proposals. Mudlet's repository does not prescribe a pilot size or require a stable-client release before testing.

| Stage | Work and exit condition |
| --- | --- |
| **0 · Feasibility** | Confirm a downloadable PTB with the API. Build the disposable profile and mock game first. Demonstrate a changing prefix while editing, correct data on the wire, clean exit and safe handling of a GA-marked login question. Record any API gaps immediately. |
| **0.1 · GitHub alpha** | Produce the first archive with help, status, on/off, measured native docking, game mirroring, fixed and scripted prefixes, colours, explicit refresh and cleanup. Pass command integrity, lifecycle and unsupported-build tests in a clean profile. |
| **0.2 · Cross-game beta** | Verify previewed pattern matching, persisted preferences, optional style and diagnostics. Keep scrollback unless a safe solution passes the full ordering matrix. Deliver illustrated setup, API examples and a feedback form. Only advertise features that passed their gates. |
| **0.3 · Community pilot** | With maintainer approval, share a tagged prerelease with TinyFugue users, new Mudlet users and UI authors. Target at least two unrelated games, one with markers and one without, plus a clean and a heavily customised profile. Ask for Windows, Linux and macOS results. |
| **1.0 · Repository release** | Verify a stable release with the placement API before broad distribution. While support is PTB-only, keep the beta clearly labelled. Do not promise a specific future Mudlet version. Freeze the tested API, clear blockers, review public materials, check licence and credit, and submit the exact reviewed archive. |
| **After release** | Review reports from players and UI authors. Publish fixes through the appropriate channel and keep a working fallback for existing users. |

### Pilot brief and feedback

Use the [five-minute exercise](../README.md#five-minute-exercise) in a disposable profile. Send a synthetic character question and status updates over loopback while the tester types `look`. Confirm that the prefix updates, every line stays visible and Enter delivers exactly the same bytes as the baseline. Recall the command, switch to a scripted prefix, then disable and remove the package. Compare the footer, borders, style and registered handlers with the original profile. Repeat without markers using a whole-line match.

Collect voluntary reports with the package version, Mudlet build, operating system, prompt markers, relevant UI packages and a synthetic reproduction. Record what worked unaided and what felt different from normal editing. Keep private data out of reports.

- **Keep the package approach** if players can set up and remove it, editing remains native, and the feature works across distinct games. Continue polishing examples and compatibility.
- **Improve the package** for confusing setup, missing formatting options or game-specific matching problems. Offer focused Lua recipes for people porting scripts.
- **Request a small upstream change** only for a reproducible API limit, such as a demonstrated inability to preserve other triggers while hiding a confirmed line. Include the smallest failing script and the user impact. Avoid proposing a complete client feature before that evidence exists.

### Publication and rollback runbook

1. Recheck official guidance, public identity, name availability, licence, support links and minimum tested build. Review the diff, installation text, built-in help, examples, changelog, screenshots and archive contents. Complete human testing and sign-off where applicable.
2. Build from the reviewed revision. Validate the final archive, install it in a fresh profile, upgrade from the previous release, remove it and record checksums and test results. Retain the previous known-good archive. Confirm that docs, tag and metadata agree.
3. For an approved GitHub prerelease, tag the reviewed revision and attach the verified archive and checksum. Only after separate approval for a registry release, submit the tested bytes once through the [upload site](https://packages.mudlet.org/upload) or a fork and PR against the [package repository](https://github.com/Mudlet/mudlet-package-repository). Prefer a manual PR for the first submission to include compatibility, tests and review notes. Monitor checks and address feedback. Consider [Trusted Publishing](https://github.com/Mudlet/mudlet-package-repository/blob/main/TRUSTED-PUBLISHING.md) later.
4. After indexing, confirm the listing, image, version, help and download. In a separate profile test `mpkg update`, `mpkg search PromptLine`, `mpkg show PromptLine`, `mpkg install PromptLine` and `mpkg remove PromptLine`. Check the graphical Package Manager too. Advertise the repository command only once it works.
5. For a regression, advise `promptline off`, the Compact input line control or removal through Package Manager. Explain how to reinstall the previous tested archive while preserving settings. For a published defect, notify maintainers, issue a higher patch version with the correction or reverted behaviour, retest upgrade and removal, and update the change log. Never overwrite another package's placement during recovery.

**Current stage** · GitHub alpha for compatible test builds. Registry validation, submission and invitations are separate future decisions.
