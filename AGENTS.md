# PromptLine working instructions

Read this file first. It is the shared instruction file for coding agents. Keep the Claude and Copilot entry points pointing here. Read [START-HERE.md](START-HERE.md) for the implementation sequence and [the product and release plan](docs/PLAN.md) for commands, API, verification and distribution. The maintainer's latest decisions take priority. Update the relevant document when a decision changes.

## Goal

Build an independent, game-neutral Lua 5.1 package for Mudlet. Render a read-only prompt immediately before the cursor in the **real main command line**. The player can use a detected game prompt, fixed coloured text or a dynamic Lua callback. A prompt change while typing must leave the editable command, caret, selection, history, completion and focus intact. Work on this package within this folder. No other repository or previous chat is required.

When asked to build, inspect existing work and proceed to working code, tests, a locally installable archive and documentation. Do not spend the first session rewriting the plan. Track progress and evidence in START-HERE.md or a linked test report. Continue independent work when a platform or client is unavailable. State what could not be verified.

## Decisions already made

- Use PromptLine as the package name, `PromptLine` as the sole public Lua namespace and `promptline` as the command. The package author is bogataj. Original project material uses the MIT licence. Treat GitHub prereleases and submissions to the Mudlet package repository as separate decisions.
- Develop now against the merged placement API on a compatible official Public Test Build (PTB). No custom Mudlet changes. Check capabilities at runtime. Verify the first stable Mudlet build that includes them before general release. Do not assume its version number.
- Keep Mudlet's appearance by default. A theme is opt-in. The native footer and Compact input line control must stay usable as an escape route.
- The initial display is one prompt alongside native input. Support wrapping and multiline **commands**. Exclude the recent-command panel, split history, editable prefix, TinyFugue interpreter, script importer, game-specific parser and game actions. Party values and shortcuts belong to player scripts or game UIs.
- Support independent installation. Keep this repository and its tests independent of particular consumers. Document the host API with generic examples and exercise it using a synthetic host. Keep consumer-specific commands, tests and integration instructions in the consuming project. Do not modify or depend on other projects, bundle another package, install a dependency silently or require a running game.
- Installation shows short instructions. Activation is opt-in. Keep all scrollback visible. If a capability is missing, provide a precise status and safe exit.

## Engineering rules

1. Place the input with Mudlet's native geometry API. Render a uniquely named, measured label beside it. Never prepend text to the input, read typed commands for display, intercept outgoing sends, replace global functions, use a second editor, bind Enter, change echo settings or emulate history. The runtime package sends no game commands.
2. Keep detection, formatting, rendering, placement, persistence and host integration separable. Use local functions, one public table and thin aliases calling ordinary functions. Keep the project load order explicit. Use a single anchored command alias with a word boundary. Keep errors concise and full help on demand.
3. Only one owner can place the line. Decline an occupied line. Guard nested moves and resize events. Yield on external movement or Compact reset and stay released until explicitly re-enabled. Only undo changes this instance still owns. Unwind partial failures too.
4. Treat incoming text as untrusted display data. Escape markup. Validate colour tokens and length. Run only a function registered by trusted Lua, with a snapshot and protected call. Guard recursion, recover from errors and rate-limit diagnostics. Never evaluate captured text or a settings string as code.
5. GA and EOR indicate record boundaries. They can mark a password question or menu. Mirror only accepted prompts. Preserve the output for other triggers. The ordering test rules out deletion in this release. Never delete an earlier line by timer.
6. Name or track every temporary alias, event handler, trigger, timer and widget. Make installation, reload, reconnect, disable, reset and uninstall idempotent. Cancel stale callbacks. Remove resources on uninstall without touching other scripts. No persistent polling or telemetry.
7. Save validated non-executable preferences per profile outside the package directory. Preserve unknown newer data. Never retain commands, credentials, captured prompts or executable callbacks. External scripts can register again on readiness. Keep test profiles, secrets, bridge URLs and real transcripts out of source, logs and releases.
8. Use UTF-8, LF, final newlines and portable paths. Keep generated XML and archives reproducible from source. In Windows scripts use explicit LF writes. Keep build tools out of the player runtime. A plain Lua 5.1 syntax check and tests must cover all shipped scripts.

## Test and release discipline

Use disposable, isolated profiles and synthetic fixtures. A live profile may already be connected. Do not attach to it, share its profile directory, change its portable marker or install into it. A mock game binds only to loopback. Only the harness drives test input. Verify the target endpoint before sending test data. Synthetic trigger tests and scripted command submission cannot prove keyboard, password, focus, history or visual behaviour.

After code changes run the documented build, automated tests and archive checks. Initially create those commands and document them in the project. Test the actual archive in a clean compatible client, and test the unsupported path. Log exact versions, commands, results and manual gaps. Leave cross-platform checks pending until exercised. Avoid committing test output with local paths or personal data.

Keep public help, examples and screenshots consistent with the implemented version. Use independent code and original assets. Review licensing and attribution, including any AI assistance. Never sign on behalf of the maintainer. Check the current official package workflow before submission. Keep local builds separate from publication. Only publish, upload, open PRs, push, message others or change another project with explicit maintainer authorisation.
