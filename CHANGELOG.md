# Changes

## 0.1.3 · GitHub alpha · 17 December 2026

- Package PromptLine under the MIT licence with public author credit, an installation guide and a SHA-256 checksum.
- Update the built-in help and package listing for the alpha. The Lua API and saved settings are unchanged from 0.1.2.
- Verify the upgrade from 0.1.2 and both installation orders of the independent host example on the [tested Windows builds](docs/VERIFICATION.md).

## 0.1.2 · Private alpha · 17 December 2026

- Hosts can hide the prefix while retaining the editor, check its visibility, and render a reading immediately. A compact, hidden, failed or unavailable prompt never counts as a full reading.
- Release the dock when the named host is removed. Preserve readiness across early connection changes and ignore callbacks from replaced triggers.
- Keep the last working detection rule when Mudlet refuses a replacement. Preserve inaccessible settings.
- Verify more editing cases, upgrades, font changes, Geyser takeover and the Compact menu in isolated clients. Test both installation orders with the public host example.
- Keep scrollback visible. A [trigger-order test](docs/VERIFICATION.md#why-scrollback-stays-visible) showed a later reader could lose its prompt.

## 0.1.1 · Private alpha · 17 December 2026

- Support literal sections with optional foreground and background colours, plus a measured compact prompt for narrow layouts.
- Let a host switch between fixed and scripted prompts with `handle.setPrompt` while the command remains editable.
- Reuse a matching saved bottom margin on restart and respect external changes to the editor’s maximum height.
- Add a two-launch test, [host screenshots](README.md#use-promptline-from-a-ui) and [repository checks](docs/PACKAGING.md).

## 0.1.0 · Private alpha · 17 December 2026

- Display a marked game prompt, coloured text or a Lua value beside native input.
- Preview a whole-line rule with decimal fields. Keep all console output visible.
- Save per-profile preferences and offer an optional dark style.
- Allow a host UI to supply bounds and prompt content through an explicit handoff.
- Require a placement-capable Mudlet build. See [verification](docs/VERIFICATION.md) for limitations.
