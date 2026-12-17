## PromptLine 0.1.3 alpha

Put a read-only prompt beside Mudlet’s native command line. Mirror a simple game prompt, choose coloured text or supply a Lua callback. A UI can reserve space and switch between full, compact and hidden prompts. PromptLine keeps all console output visible.

**Requires native command line placement.** Tested on Windows x64 PTB `5.1.0-ptb-2026-12-15-ed4ada3`. Stable 5.1.2 lacks the API. Linux, macOS, physical keyboard and accessibility checks are still pending.

1. Download `PromptLine.mpackage` and verify it against `PromptLine.sha256`.
2. In a disposable profile, use **Package Manager → Install** and select the package.
3. Type `promptline on` and then `promptline text <green>Ready<reset> >`. Type `promptline off` to restore the normal footer.

For an upgrade from 0.1.2, keep the old archive, remove the old package and install the new one. Preferences survive removal. Run `promptline reset` before uninstalling to clear them.

SHA-256 for `PromptLine.mpackage`

```text
ec7c47999c2905d4ce6c1a28d17e6c8905a9c771b7062e8e775726cc8682d1d8
```

[Player guide](https://github.com/bogataj/Mudlet-PromptLine/blob/v0.1.3/README.md) · [Lua API](https://github.com/bogataj/Mudlet-PromptLine/blob/v0.1.3/docs/API.md) · [Verification](https://github.com/bogataj/Mudlet-PromptLine/blob/v0.1.3/docs/VERIFICATION.md)
