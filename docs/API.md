# PromptLine · Lua 5.1

Use `PromptLine.setPrompt` to change the prefix in standalone mode. If your UI manages the space around the editor, [hand off placement](#hand-off-placement) instead. Keep your script outside the installed package so it survives upgrades.

## Replace the display

This profile script shows the last accepted game prompt in cyan. Until one arrives, it shows `Waiting >`. The player chooses when to enable the display with `promptline on`.

```lua
local function configure()
  local p = PromptLine
  if type(p) ~= "table" or type(p.status) ~= "function" or type(p.setPrompt) ~= "function" then return end
  local status = p.status()
  if not status.ready or status.placement == "host" then return end

  p.setPrompt(function(snapshot)
    return {full = {{text = snapshot.text or "Waiting >", fg = "cyan"}}}
  end)
end

registerNamedEventHandler("MyDisplay", "setup", "PromptLine.Ready", configure)
configure()
```

### Load order

The handler covers a later install or reinstall. The direct call covers an existing installation. Use a unique owner name when adapting the example. Running the script again replaces its named handler. `status().ready` means the API is available. `status().active` tells you whether the editor is docked.

### Rendering and updates

The callback receives a fresh table with `text` (the last accepted plain prompt or nil), `connected` (boolean) and `source` (`script` or `host`). It never gets a command. The example treats server text literally. In a tagged string, use `PromptLine.escape(s)` to double literal less-than signs and check the combined value against the 512-byte limit.

Return promptly, with no layout or refresh calls inside the callback. Exceptions and invalid values show `>` with one warning per failure episode. When a reading changes, update your own state and call `PromptLine.refresh()`. Several requests in the same event turn share a redraw. See [event.lua](../examples/event.lua) for a complete example that listens for `MyGame.Health` and skips unchanged readings.

For a TinyFugue-style workflow, the [Lua examples](../README.md#use-a-lua-script) cover fixed prefixes, clock substitutions and status variables. PromptLine has no interpreter or script importer.

## Switch or remove a script

Only one standalone provider can supply the prompt. A later `setPrompt` replaces it. To retire an example, disable or remove its source script first. To stop its callbacks in the current session, run just the matching Lua below. Use your own registration names if you changed them.

| Script | Cleanup in this session |
| --- | --- |
| Display above | `deleteNamedEventHandler("MyDisplay", "setup")` |
| [Health](../examples/event.lua) | `deleteNamedEventHandler("ExampleHealth", "hp")`<br>`deleteNamedEventHandler("ExampleHealth", "ready")` |
| [Clock](../examples/clock.lua) | `deleteNamedEventHandler("ExampleClock", "ready")` |
| [Party](../examples/party.lua) | `deleteNamedTimer("ExampleParty", "update")` if the five-second timer is still pending |
| [Fixed text](../examples/literal.lua) | No callbacks to remove. The text is saved. |

If that example still supplies the standalone prompt, set a replacement or use `promptline game`. The command clears both the script provider and any saved literal, and keeps the match rule. `promptline off` only releases the dock. A UI should release its own [handle](#hand-off-placement) when it shuts down.

## Full and compact prompts

Use the same prompt format for standalone scripts and hosted displays. Each redraw measures the full version first. If it would crowd the editor, PromptLine tries the optional compact version, then `>`. Widening the layout restores the full version. Extremely narrow layouts release placement.

```lua
local hp = 18
PromptLine.setPrompt(function()
  local member = {text="2:" .. hp .. "%", fg="white", bg="#93343c"}
  return {
    full = {{text="Party <A>", fg="cyan"}, "  ", member, "  3:42% >"},
    compact = {member, " >"}
  }
end)
-- When your script changes hp, call PromptLine.refresh().
```

- A prompt can be a tagged string or a table with `full` and optional `compact`. Each version can be a tagged string or a list of 1–32 sections in order, starting at index 1. Limit each version to one line and 512 UTF-8 bytes of text.
- A section is a literal string or `{text="…", fg="cyan", bg="#112233"}`. Both colours are optional. Use a [palette name](../README.md#choose-a-prompt) or `#RRGGBB`. **All section text is literal**, including `<A>` and `<red>`. Pass untrusted values here without calling `escape`.
- Use plain tables without extra fields or metatables. Both versions must be valid. A bad static update returns `nil, reason` and preserves the previous prompt. An invalid callback result follows the same fallback and recovery rules as a thrown error.
- Read `status().variant` after redraw for `full`, `compact`, `fallback`, `hidden` (host only) or nil when released. `shortened` indicates a width constraint. `failed` indicates a provider problem. `PromptLine.PromptChanged` fires when the displayed prompt changes, including when a resize changes the visible text.

## Operations

Call these functions on `PromptLine`. For example, `PromptLine.command("status")` runs the same code as the `promptline status` alias. Changes usually return `true` on acceptance or `nil, reason`. Check status after deferred rendering.

| Call | Effect |
| --- | --- |
| `enable()`, `disable()` | Acquire or release the native line. Remember the choice on success. |
| `status()` | Return a copy with version, ready, active, connected, placement, source, style, scrollback, match, matched, variant, shortened, failed, reason and storage. No raw text. |
| `setPrompt(string)` | Store a literal in the [colour format](../README.md#choose-a-prompt). |
| `setPrompt(table)` | Take a snapshot of a structured prompt for this session. Later edits to the table have no effect. Pass it again to update. |
| `setPrompt(function)` | Use a runtime provider. On reload the previous literal or game prompt applies until registration. |
| `refresh()` | Queue a redraw of the active display. Hosted UIs should use their own `handle.refresh()`. |
| `resetPrompt()` | Clear both overrides. The match rule stays in effect. |
| `setMatch(rule)` | Preview a whole-line match, clearing the last sample on success. A rejected rule or failed registration preserves the active detector. Pass nil to restore marker detection. |
| `setScrollback("keep")` | Retain all output. `"hide"` returns a refusal in this alpha. |
| `setStyle("custom")`, `setStyle("default")` | Select the opt-in theme or give back the original stylesheet if still owned. |
| `reset()` | Release and reset schema 1 settings and overrides. Newer or invalid files stay intact. |

A rule uses at most 128 UTF-8 bytes with `^` and `$` at its ends. Use literal text and separated `%d+` fields. Include fixed non-space text. A decimal run consumes all consecutive digits. No other operators, percent escapes, parentheses, stars, plus signs, questions or embedded anchors. Incoming lines containing `?` are ignored. Try `^HP %d+/%d+ >$`. A mark of “matched” means at least one match since capture started, the rule changed or the connection changed.

Events are `PromptLine.Ready` (before saved activation), `PromptLine.Enabled`, `PromptLine.PromptChanged` and `PromptLine.Disabled` (second handler argument is the reason). The first successful render may report a change before Enabled. Re-register providers on Ready and check readiness for the opposite load order. Defer layout changes requested from event handlers.

## Hand off placement

The [UI example](../examples/host.lua) returns a function. Put the `attachInput` function in your UI’s layout script and omit the final `return attachInput` when pasting it there. Supply pixel offsets `ui.left`, `ui.right`, `ui.top` and bottom bar height `ui.bar`. Initialise `ui.inputHeight` to zero. Your `ui.layout()` reserves `ui.bar + ui.inputHeight` at the bottom. The fields `ui.caption` and `ui.packageName` are optional.

1. Check for `PromptLine.attach` and `PromptLine.status().ready` when your UI loads and on `PromptLine.Ready`. Availability lets you offer the option to the player.
2. When the player selects PromptLine, release the UI’s own placement and call `local handle, reason = attachInput(ui)`. This calls `PromptLine.attach(options)` with the options below. If unavailable or refused, keep a normal footer and the UI’s own layout.
3. Keep the handle for this attachment. Call `handle.refresh()` when a sidebar or reading changes. Call `handle.detach()` when switching layouts or shutting down.
4. On `PromptLine.Disabled` discard the handle. Leave placement released until the player requests it again.

| Option | Contract |
| --- | --- |
| `bounds()` | Return left, top, width and height in main-window pixels after subtracting sidebars and status bar, **before** deducting editor height. |
| `reserve(h)` | Reserve actual editor height once in the host layout. Zero means release. Do not place the editor from here. Return false or raise an error to reject the reservation. |
| `prompt` | Provide a string, structured prompt, false, or a function of `snapshot` returning one of those values. Hosted mode runs no detector. The host receives `snapshot.text == nil`. |
| `packageName` | Optional. Give the exact installed host package name for cleanup on uninstall. Also call `handle.detach()` on shutdown. |
| `style` | Optional `"default"` or `"custom"`. Host settings leave standalone preferences alone. |

Return `false` from the provider, pass `prompt=false` on attach, or call `handle.setPrompt(false)` to hide only the prefix. The editor keeps its full rectangle, height reporting and wrapping. Supply a normal prompt to show it again. A missing return is a provider error. The false value is specific to hosted prompts.

- `handle.refresh()` schedules a redraw when data or bounds change. `handle.setPrompt(value)` replaces the host provider and queues the same deferred redraw. All host values are temporary.
- `handle.visible()` checks ownership, Mudlet’s label visibility and the displayed text. It can be true for shortened or fallback text, or for an earlier reading while a redraw is pending. A stale handle returns false.
- `handle.render()` cancels a queued redraw, evaluates the provider and lays out the current reading immediately. Use it when the result matters to the current event. Avoid changing ownership or calling it recursively from a callback.

| Return from `handle.render()` | Meaning |
| --- | --- |
| `true, "full"` | Mudlet reports a visible label with the complete current prompt. |
| `false, "compact"` or `false, "fallback"` | A shorter value or `>` is visible. Check `status().failed` for provider errors. |
| `false, "hidden"` | The host explicitly hid the prefix. |
| `nil, reason` | The handle is stale or busy, placement failed, or visibility could not be verified. |

Keep the console record whenever the first result is falsy. A full render confirms display only. It cannot identify a game prompt or guarantee that deleting a line will preserve other readers. [The ordering test](VERIFICATION.md#why-scrollback-stays-visible) shows why PromptLine keeps all console output.

## Implementation and persistence

`promptline.json` sets version and module order. The builder joins core, text, settings, placement, API and lifecycle in one private scope. The label is measured separately from the editor. Geometry, border and stylesheet comparisons guard cleanup. A connection change cancels pending updates and clears the sample. No server text is interpreted as code.

Profile-local `PromptLine.settings.json` holds `schema=1`, `enabled`, `style` and optional `text` and `rule`. Two optional pixel values, `base` and `reserved`, record the original bottom border and last standalone editor height. On saved activation the package reuses this space only when the line is free and the current border equals their sum. Other values become the new baseline. Disabling clears the pair.

Writes stage to `.new` and retain `.previous` during replacement. A missing primary can recover from the backup. Check `status().storage` if an in-memory change did not persist.
