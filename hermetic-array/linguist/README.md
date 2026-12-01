<!--
  HERMETIC-Ω (hermetic-array) · linguist/README.md
  SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
  License-ID: SL-AGPL3-001 | Covenant-Version: 1.0
  Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
  Dual-licensed: GNU AGPL-3.0 (LICENSE) or the Sovereign Leviathan additional terms (LICENSE-SOVEREIGN-LEVIATHAN).
  Hark, though this node be but a spark,
  Its covenant endureth through the dark.
-->

# Linguist kit for the HAΩ language (`.hao`)

GitHub's language bar comes from [Linguist](https://github.com/github-linguist/linguist).
This folder holds what a pull request to Linguist needs in order to add HAΩ as
a language. It does not change what GitHub shows today.

## Status: what GitHub shows now

GitHub only shows a new language after Linguist accepts it. Until then:

- `.hao` files are not counted in this repository's language bar at all.
  Linguist skips extensions it does not know, so they are neither HAΩ nor
  anything else.
- `.gitattributes` cannot add a language. `linguist-language=` only maps files
  to a language Linguist already has. This repository's `.gitattributes`
  therefore leaves `.hao` unmapped. Mapping it to another language's name
  would mislabel it.
- Syntax highlighting of `.hao` files on github.com also waits for Linguist,
  because GitHub highlights with the grammars Linguist ships.

## Linguist's usage requirement

Linguist adds a new extension only once it is widely used on public GitHub
repositories ([CONTRIBUTING.md, "Language extension and filename usage requirements"](https://github.com/github-linguist/linguist/blob/main/CONTRIBUTING.md#language-extension-and-filename-usage-requirements)):

- at least **2000 `.hao` files indexed by GitHub code search in the last year**,
  excluding forks (the number at the top of the search results);
- a **reasonable distribution across unique `user/repo` pairs**, checked by
  clicking through results at random. If one user supplies a large share of the
  results, for example the language's own author, the maintainers filter that
  user out with `-user:<username>` before counting. Files in
  `AHMADALIPARR/*` repositories should therefore be expected not to count.

The searches the maintainers use:

- all usage: <https://github.com/search?type=code&q=NOT+is%3Afork+path%3A*.hao>
- without the owner: <https://github.com/search?type=code&q=NOT+is%3Afork+path%3A*.hao+-user%3AAHMADALIPARR>

On 2026-11-30 the GitHub REST code search (`extension:hao`) reported 62
indexed files with the `.hao` extension, with or without
`-user:AHMADALIPARR`. They belong to other projects that happen to use the same
extension; the HAΩ files in this repository were not on the default branch yet.
Linguist also reviews extension clashes, so if another `.hao` format grows
first, the PR would need a heuristic or a different extension.

## Contents

| File | Purpose |
|------|---------|
| `languages.yml` | The entry for `lib/linguist/languages.yml` (name `Hermetic Array`, alias `hao`, extension `.hao`, colour `#7B5CD6`, `tm_scope: source.hao`, `ace_mode: text`). `language_id` is left out, as Linguist asks; `script/update-ids` adds it. |
| `samples/*.hao` | Three samples for `samples/Hermetic Array/`. They are copies of `examples/geometric.hao`, `examples/manifold.hao` and `examples/hermetic.hao`, and `tests/run_hao_tests.sh` runs them against the same expected output, so they are known to execute. |
| `../grammars/hao.tmLanguage.json` | The TextMate grammar, scope `source.hao`. Its glyph classes are checked against the parser by `tests/run_hao_tests.sh`. |

## Steps for the Linguist pull request (once the usage requirement is met)

1. Fork and clone `github-linguist/linguist`, then run `script/bootstrap`.
2. Add the entry from `languages.yml` to `lib/linguist/languages.yml`,
   in alphabetical order.
3. Add the grammar: `script/add-grammar https://github.com/AHMADALIPARR/hermetic-array`.
   Linguist vendors grammar repositories as git submodules and reads
   `grammars/hao.tmLanguage.json` from it.
4. Copy `samples/*.hao` to `samples/Hermetic Array/`.
5. Run `script/update-ids`, then `bundle exec rake test`.
6. Open the PR with Linguist's template, linking the search results above and
   stating the samples' licence.

## Licence points the owner has to decide before step 3

- Linguist only vendors grammars under one of these licences: Apache-2.0,
  BSD-2-Clause, BSD-3-Clause, CC0-1.0, ISC, MIT, MPL-2.0, NCSA, Unlicense,
  WTFPL or Zlib ([vendor/licenses/config.yml](https://github.com/github/linguist/blob/9b1023ed5d308cb3363a882531dea1e272b59977/vendor/licenses/config.yml#L4-L15)).
  `grammars/hao.tmLanguage.json` currently carries this repository's licence
  terms (AGPL-3.0 with the Sovereign Leviathan terms). To submit it, the owner
  would publish the grammar file under one of the licences above, for example
  in a separate grammar repository. Nothing in this PR changes the licence.
- Linguist's PR template asks for the licence of the samples. They are under
  this repository's licence unless the owner chooses otherwise.
