# PromptLine · GitHub alpha

**17 December 2026** · The standalone 0.1.3 package is built in `dist/PromptLine.mpackage`. Read [AGENTS.md](AGENTS.md), the [plan](docs/PLAN.md), [player guide](README.md), [API guide](docs/API.md) and [verification report](docs/VERIFICATION.md) before continuing. The report has the exact commands, client builds, digest and evidence. [Watch the demo](docs/demo.gif).

**Latest** · [0.1.3](docs/RELEASE.md) packages the tested host API under the [MIT licence](LICENSE) with bogataj as author. The [host test](docs/VERIFICATION.md#host-integration) installs the public example in both orders and checks that the editor survives changes while typing. The upgrade test starts with 0.1.2.

**Next** · Run the [human checks](docs/VERIFICATION.md#open-checks-before-broad-testing) in disposable profiles. Verify physical keyboard focus and editing, accessibility, interactive shutdown and hosted layouts. Recheck on the first compatible stable build and other platforms. Reproduce the local suite with `python tools/verify.py` and [optional client flags](CONTRIBUTING.md#client-lab).

**Scope** · Keep all output visible. The [ordering test](docs/VERIFICATION.md#why-scrollback-stays-visible) reproduced lost input to a later trigger. Keep other projects and live profiles untouched. The GitHub alpha includes the package and SHA-256 checksum. Registry validation, submission and invitations require separate approval. See [packaging](docs/PACKAGING.md).

## 1. Prove the editor survives a changing prompt

- [x] Inspect available tools and the workspace. Keep existing work. Select a pinned build tool. Prefer Muddler when practical. A portable deterministic builder producing equivalent Mudlet XML and ZIP contents is acceptable. Document prerequisites, setup and one command each for build, tests and archive validation. Keep dependencies minimal and outputs ignored.
- [x] Produce a loadable `PromptLine.mpackage` with `config.lua`, `PromptLine.xml` and a single script group. Set up Lua 5.1 syntax checks, a stubbed test harness and an archive inspection test. Read the actual packaged scripts back and check load order and syntax. Keep each milestone installable.
- [x] Locate an isolated compatible [official PTB](https://www.mudlet.org/download/) and record its version and platform. Check [the merged placement API](https://github.com/Mudlet/Mudlet/pull/13227) and [upstream geometry tests](https://github.com/Mudlet/Mudlet/blob/development/src/mudlet-lua/tests/MainCommandLineGeometry_spec.lua). Use a separate profile root and a loopback-only fake Telnet server with an ephemeral port. Do not connect test tooling to an existing Mudlet session.
- [x] Implement brief install help, `promptline status|help|on|off`, capability checks, a plain `> ` label and safe cleanup. An unsupported or occupied profile retains normal input. Keep all game output visible.
- [ ] Change the label from `> ` to a longer coloured value as the tester edits a partially typed word. Check position, selection and typing. Compare the resulting bytes at the fake server with a baseline without the package. Verify real Enter, recall, completion, native echo and Compact reset by keyboard. Uninstall mid-session and compare the profile with its original state.

### Placement details worth checking early

Use `getMainCommandLineGeometry()` to detect placement. Call `setMainCommandLineGeometry("main", x, y, width, height, maxHeight)` for the native editor. Call `resetMainCommandLineGeometry()` only while still the owner. Measure a separate Geyser label with `getLabelSizeHint`. Match the main font and account for Qt label indent, frame and padding. Start with `qproperty-indent: 0` and compare the baseline of `> dasd` across fonts and scale factors. Keep enough width to type. A short prompt is preferable to a hidden cursor.

Read `getMainWindowSize()` and `getBorderSizes()` before taking space. In standalone mode reserve the original bottom border plus the current editor height. Re-read dimensions after the first placement hides the footer. Coalesce nested resize calls and skip unchanged geometry. Track `sysMainCommandLineHeightChanged` for the actual height and `sysMainCommandLineMoved` for an external reset or takeover. The footer may return during resize before the move event. Test these cases with a fake event sequence as well as a client.

## 2. Finish the standalone alpha

- [x] Implement the public functions, events and command defaults from [the contract](docs/PLAN.md#3-player-commands-and-lua-contract). Game mirroring, fixed text and a Lua callback are independent of hiding. Test markup escaping, Unicode and malformed values, provider failures and refresh recursion. Re-render on relevant events only.
- [x] Demonstrate a scripted party prompt such as `[1:100% 2:85% 3:42% 4:98%] > ` using synthetic values. Change one percentage while typing. The package knows nothing about party parsing, targeting or what the player types after the prompt.
- [x] Add GA/EOR tests for questions, split packets and repeated status records. Never hide anything in the alpha. Use a plain text fallback when colour recovery affects console selection. Test no-marker games with fixed and scripted display.
- [x] Test restart, reload, reconnect, failed activation, foreign placement, uninstall and reinstall. Ensure one active handler per purpose. Prepare a quick start, examples and a short demonstration using dummy data. Document outstanding manual tests honestly.

## 3. Prove optional UI integration

Use the public example as a synthetic host. Integration details for a specific UI belong in its own project.

| Responsibility | Standalone | Hosted |
| --- | --- | --- |
| Available rectangle and bottom border | PromptLine reads the window and reserves space | Host provides bounds and reserves space, including input height |
| Native placement, label and wrapping | PromptLine | PromptLine after an explicit handoff |
| Content | Detected or personal prompt | Host string, structured prompt or callback with an explicit refresh when data changes |
| Scrollback | Keep by default | Host handles its existing game-specific rules, PromptLine leaves output alone |
| Removing or disabling | Restore only owned changes | Release placement, report zero reserved height to host and remove callbacks |

- [x] Provide a documented way to attach, update bounds, report actual height and detach. Consider returning an ownership handle so callbacks from a previous host cannot move a new owner's line. Do not let host options overwrite standalone preferences.
- [x] Exercise both load orders in stubs, foreign placement, changing sidebars, multiline expansion, a failing provider, native reset, host shutdown and package removal. Prevent duplicate geometry writers, prompt suppression or feedback loops.
- [x] Verify the actual Toolbox → Compact input line action by menu key messages with standalone and hosted displays. Physical keyboard review remains open.
- [x] Test both installation orders of the host example, refusal of a second owner, package removal, reinstallation and standalone fallback.

## 4. Prepare the release and broader tests

- [x] Implement profile settings, optional styling, pattern preview and the safe keep-only policy. Record a synthetic reproduction of the trigger-order limitation. Reconsider suppression only with new evidence.
- [x] Prepare the player guide, API guide, examples, compatibility table, migration notes, troubleshooting, demonstration assets and contributor documentation. Add original artwork, CI, packaging checks and [release notes](docs/RELEASE.md).
- [ ] Complete the [verification matrix](docs/PLAN.md#7-verification-matrix), including the outstanding manual and cross-platform checks.
- [x] Verify a clean build from this project alone, inspect the archive and record its SHA-256. Record stub and loopback results separately from manual checks. Leave unavailable builds and platforms marked untested. Follow [the release plan](docs/PLAN.md#8-milestones-and-release-decisions) for a future approved pilot and stable submission.

## Handoff after each session

Record the current stage, completed work and next unblocked action. Include the build, test and validation commands that actually ran, the artifact location, verification results and remaining risks. Never include a live bridge token or private profile data. Keep the checklist in sync so the next agent can resume without reconstructing the session.
