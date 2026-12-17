# Working on PromptLine

Use Python 3.11+ and a matching-architecture Lua 5.1 shared library. Set `PROMPTLINE_LUA51` to its absolute path if discovery fails. Windows can use Mudlet’s `lua51.dll`. Ubuntu can use `liblua5.1-0`. From the project root run `python tools/verify.py` without Python optimisation. It compiles Python and runs the same three steps as CI.

```
python tools/build.py build
python tools/build.py test
python tools/build.py check
```

The local standard-library packer controls the ZIP entries, timestamps, metadata and script order directly. No Java tools are needed. `promptline.json` is the version and order authority. The tests execute the script extracted from the archive and the examples in a fake profile. Edit Lua in `src`. Use UTF-8 and LF. Keep the runtime independent, event-driven and free of command handling beyond the single package alias. The icon is checked in. Regenerate with `python assets/draw.py` using Pillow 11.3.0.

## Client lab

On Windows x64 install Pillow 11.3.0 for the test runner. The stable test copies installed `Mudlet_64_/app-5.1.2`. Verify the [PTB snapshot hash](docs/VERIFICATION.md) and extract its ZIP payload under `.lab/ptb` so `lib/native/Mudlet PTB.exe` exists there. Use trusted binaries and an ordinary local folder. Never link the lab to a working client. Use a fresh lab when changing binaries.

Run `python tools/verify.py --clients` to rebuild and test stable, restart, PTB, host integration, appearance, editing and trigger ordering in sequence. For one scenario use `python -X utf8 tests/lab.py editing` or substitute its name. Each scenario creates a new profile on a private desktop and stops its child process. The restart test opens its own saved profile twice. Test servers bind only to loopback. Keep the generated profiles, captures and binaries private. Run only one lab at a time.

Additional verification flags are optional and independent. Supply only trusted archives. Installing a package executes its Lua in the test client.

| Flag for `tools/verify.py` | Purpose |
| --- | --- |
| `--compact` | Use keyboard messages to select Toolbox → Compact input line in the pinned English Windows PTB. The runner checks the selected row against the reviewed pixels at 100% scale before pressing Enter. On a different theme, language or scale, test this manually. |
| `--upgrade PATH` | Upgrade from a previous PromptLine archive saved outside `dist`. |

Run `python -X utf8 tests/lab.py host` to test the [public example](examples/host.lua) on its own. The lab installs it as a temporary XML package before and after PromptLine in separate profiles. No third-party UI or game data is needed. See the [verification report](docs/VERIFICATION.md) for the results.

## Review and release

See the [Mudlet repository review](docs/PACKAGING.md) for examples, archive rules and the distinction between local checks and upstream validation.

Include a synthetic regression, compatibility notes, known gaps and evidence for the exact archive. Check the [API](docs/API.md), player guide and help together. Document material origins and actual AI assistance. Keep private profiles, local builds and credentials out of Git.

The [GitHub alpha](docs/RELEASE.md) includes `PromptLine.mpackage` and `PromptLine.sha256`. Check the digest from the download directory with `sha256sum -c PromptLine.sha256` or compare `Get-FileHash .\PromptLine.mpackage -Algorithm SHA256` with the checksum on Windows. The [MIT licence](LICENSE) covers original project material.

Submission to the Mudlet package repository requires separate review and approval. See [publication and rollback](docs/PLAN.md#publication-and-rollback-runbook). Keep prior builds for recovery. Use `promptline off` or Compact input line, uninstall and reinstall the previous tested package if necessary.
