# PromptLine · Lua 5.1

The alpha uses one table, `PromptLine`. Scripts run inside the profile and should live outside the installed package. The alias passes its tail to `PromptLine.command("status")`. Operations usually return `true` on acceptance or `nil, reason`. Check status after deferred rendering. Enabling is a separate player choice.

## Replace the display

```lua
local function configure()
  PromptLine.setPrompt(function(snapshot)
    local text = snapshot.text or "Waiting"
    return "<cyan>" .. (PromptLine.escape(text) or "Ready") .. "<reset> >"
  end)
end
registerNamedEventHandler("MyDisplay", "setup", "PromptLine.Ready", configure)
if PromptLine and PromptLine.status().ready then configure() end
```

Use one provider. A callback receives a fresh table with `text` (last accepted plain prompt or nil), `connected` (boolean) and `source` (`script` or `host`). It never gets a command. Treat server data as untrusted. `escape(s)` doubles literal less-than signs for the colour formatter. Check the combined value against the 512-byte limit. Return promptly, with no layout or refresh calls. Exceptions and invalid values show `>` with one warning per failure episode. Update your own state, then call `PromptLine.refresh()`. Multiple requests in the same event turn share a redraw.

For a TinyFugue-style workflow, map a fixed prefix to [literal.lua](../examples/literal.lua), time substitutions to [clock.lua](../examples/clock.lua), and status variables to [event.lua](../examples/event.lua). Raise `raiseEvent("MyGame.Health", 18)` from your own trigger to try the last one. The [party demo](../examples/party.lua) uses a single five-second timer. Scripts own their timers and registrations. No interpreter or importer is included.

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

| Call | Effect |
| --- | --- |
| `enable()`, `disable()` | Acquire or release the native line. Remember the choice on success. |
| `status()` | Return a copy with version, ready, active, connected, placement, source, style, scrollback, match, matched, variant, shortened, failed, reason and storage. No raw text. |
| `setPrompt(string)` | Store a literal in the [colour format](../README.md#choose-a-prompt). |
| `setPrompt(table)` | Take a snapshot of a structured prompt for this session. Later edits to the table have no effect. Pass it again to update. |
| `setPrompt(function)` | Use a runtime provider. On reload the previous literal or game prompt applies until registration. |
| `resetPrompt()` | Clear both overrides. The match rule stays in effect. |
| `setMatch(rule)` | Preview a whole-line match, clearing the last sample on success. A rejected rule or failed registration preserves the active detector. Pass nil to restore marker detection. |
| `setScrollback("keep")` | Retain all output. `"hide"` returns a refusal in this alpha. |
| `setStyle("custom")`, `setStyle("default")` | Select the opt-in theme or give back the original stylesheet if still owned. |
| `reset()` | Release and reset schema 1 settings and overrides. Newer or invalid files stay intact. |

A rule uses at most 128 UTF-8 bytes with `^` and `$` at its ends. Use literal text and separated `%d+` fields. Include fixed non-space text. A decimal run consumes all consecutive digits. No other operators, percent escapes, parentheses, stars, plus signs, questions or embedded anchors. Incoming lines containing `?` are ignored. Try `^HP %d+/%d+ >$`. A mark of “matched” means at least one match since capture started, the rule changed or the connection changed.

Events are `PromptLine.Ready` (before saved activation), `PromptLine.Enabled`, `PromptLine.PromptChanged` and `PromptLine.Disabled` (second handler argument is the reason). The first successful render may report a change before Enabled. Re-register providers on Ready and check readiness for the opposite load order. Defer layout changes requested from event handlers.

## Hand off placement

See [host.lua](../examples/host.lua). On explicit handoff check availability and readiness, release the UI’s own placement and call `local handle, reason = PromptLine.attach(options)`. If unavailable or refused, keep a normal footer and the UI’s own layout. A handle belongs to one attachment. Drop it on Disabled. Never retake placement automatically after the user exits.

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
