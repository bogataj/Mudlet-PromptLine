# Where PromptLine fits in the Mudlet package repository

Reviewed 17 December 2026 for the [GitHub alpha](RELEASE.md). **Keep the Lua source, build tools, examples and tests here.** Publish the package and checksum as GitHub release assets. A future submission to the Mudlet package repository would contain one tested `PromptLine.mpackage`. Players can install it on its own and opt into a compatible UI later.

## What goes upstream

The [repository README](https://github.com/Mudlet/mudlet-package-repository#submit-a-package) describes the distribution process. Its `mpkg/` source and Muddler instructions are for developing the package manager itself. A separate package can use the Mudlet exporter, Muddler or a reproducible builder like ours. Mudlet documents the [ZIP and XML format](https://wiki.mudlet.org/w/Manual:Mudlet_Packages#Creating_A_Package_by_Hand).

| Route | What to do |
| --- | --- |
| First release, recommended | Fork the repository. Add only `packages/PromptLine.mpackage` and open one pull request. CI rebuilds the index. Keep separate screenshots, checksums and source files in this project. |
| [Website](https://packages.mudlet.org/upload) | Sign in and upload the same archive. The site checks it and opens a PR. Choose one route to avoid duplicate submissions. |
| [Trusted Publishing](https://github.com/Mudlet/mudlet-package-repository/blob/main/TRUSTED-PUBLISHING.md) | Optional for future releases. Maintainers first review a workflow registration. An authorised Actions run can then request a PR using OIDC. The service supplies the provenance file. Review still applies. |

Use the same package name, archive filename and approved author on updates. Increase the version and replace the existing archive. The [indexer](https://github.com/Mudlet/mudlet-package-repository/blob/main/reindex.lua) reads root `config.lua`, looks up the named icon under `.mudlet/Icon/` and derives upload time from Git history. Leave metadata as plain assignments without side effects.

## Design patterns in published packages

| Example inspected | Implication for PromptLine |
| --- | --- |
| [mudlet-base-ui](https://packages.mudlet.org/packages/mudlet-base-ui) has one command, adapts to small windows and yields to another UI. | Use `promptline` for local controls. Fit the prompt to the measured space and release the editor on external movement. |
| [GUIFlex](https://packages.mudlet.org/packages/guiflex) packages several Geyser scripts in one XML file alongside config and artwork. | Maintain separate Lua modules and generate one ordered runtime. No consumer needs our build tools. |
| [command-line-api](https://packages.mudlet.org/packages/command-line-api) is a small utility with an anchored alias and usage examples in its listing. | Put the first commands in the description. Explain the optional Lua API separately. |

[Mudlet's package best practices](https://wiki.mudlet.org/w/Manual:Best_Practices#Package_and_Module_best_practices) recommend a namespace, thin aliases, install help, events, portable paths and cleanup on uninstall. They are design guidance. Our one public table, private helpers, measured label and explicit [host handoff](API.md#hand-off-placement) follow that guidance. Any UI can supply a prompt and reserve the reported height while retaining its own parser and layout. PromptLine has no package dependencies.

## What the local checks cover

The [December 13 review](PLAN.md#5-packaging-and-contribution-checklist) records the [repository revision](https://github.com/Mudlet/mudlet-package-repository/tree/3491ab4c6544dcfed627aef9f94ed58b0791c98c) used for the detailed rules below. The December 17 review confirmed the submission routes, indexer, examples and manual. The current [validation workflow](https://github.com/Mudlet/mudlet-package-repository/blob/main/.github/workflows/validate-mpackage.yml) and [upload parser](https://github.com/Mudlet/mudlet-package-repository/blob/main/upload-site/app/lib/packageParser.ts) could not be fetched again. Recheck those two files before submitting.

- Use the six nonempty metadata fields `mpackage`, `author`, `version`, `created`, `title` and `description`. Our builder emits double-quoted assignments with spaces around `=`. It also sets `icon = "PromptLine.png"`. The [manual](https://wiki.mudlet.org/w/Manual:Mudlet_Packages) recommends 512 × 512 pixels. We enforce that size locally.
- Use ordinary files. Our ZIP contains exactly `config.lua`, `PromptLine.xml`, `.mudlet/Icon/PromptLine.png` and `LICENSE`. Keep the uncompressed config and icon individually under the website's previously reviewed [2 MiB limit](https://github.com/Mudlet/mudlet-package-repository/blob/main/upload-site/app/lib/packageArchive.ts).
- The earlier review identified `os.exec`, `lfs.rmdir` and changes to `sysDataSendRequest` as review flags. PromptLine needs none of them, so our check rejects these strings anywhere in an unpacked member. This is a local policy. It does not predict every upstream check.
- Run the [build, test and archive commands](../CONTRIBUTING.md) and check the [client results](VERIFICATION.md) for the exact archive. Remote validation has not run.

## Before a public PR

No `PromptLine` entry appeared in the [catalogue](https://packages.mudlet.org/packages) reviewed on December 17. This does not reserve the name. Recheck case-insensitive matches, [pending PRs](https://github.com/Mudlet/mudlet-package-repository/pulls), filename and alias conflicts. Use the approved author `bogataj` consistently because the repository checks ownership on updates.

The [MIT licence](../LICENSE) covers the project’s original material. Check [credits and attribution](../CREDITS.md), the support link, compatibility with a stable build, keyboard behaviour and accessibility. Follow the [release checklist](PLAN.md#publication-and-rollback-runbook) only after separate approval for a registry submission.
