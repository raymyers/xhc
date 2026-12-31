# Soundness on trunk: new findings

This branch starts from upstream `master` of [xhc/xhc](https://nixlab.openfp.net/xhc/xhc) on 2026-12-31 (`4d83b0bb`, xhc 0.6.2.0). It adds only this directory:

- [REPORT.md](REPORT.md): two new ways to prove something false, and the gaps that remain.
- [examples/](examples): a program for each.
- [patches/](patches): a fix for each, in the repository that has the code.
- [tests/](tests): 103 good and false proofs, with the result that each must have. 87 are from the first report, and 16 are new.

The [`proof-soundness`](https://github.com/raymyers/xhc/tree/proof-soundness/soundness) branch has the first report. Upstream has its fixes now, so its patches are not needed on trunk.

## Reproduce

With trunk's `xhc` on the `PATH`:

```sh
cd soundness/examples/2-same-name
xhc run Main.hs
```

## Apply

| Patch | Applies to | Change |
|---|---|---|
| `1-xhc-dependent` | `5d4d1c1` | `f Z = S` gives the equation `f Z e = S e`. A constructor alias without patterns, such as `quot = UnsafeQuot`, still gives none. |
| `2-xhc-cubical` | `83b1589` | The solver finds functions by package, module and name. |

```sh
git clone https://nixlab.openfp.net/xhc/xhc-dependent.git
cd xhc-dependent
git am ../xhc/soundness/patches/1-xhc-dependent.patch
```

The patches are independent of each other. They do not change version numbers or changelogs. The package store does not look at sources, so give the packages new versions or use an empty store.

Then:

```sh
soundness/tests/run.sh
```

## Tested

On aarch64-darwin, with `master` of all xhc repositories at about 18:30 UTC, except `xhc-effects`: its new 0.2.0.0 is outside the bounds of the packages that use it, so the build has 0.1.1.0. The compiler was built with a trunk compiler from earlier the same day, because the newest one does not parse `xhc-effects` (see the end of the report).

| | Trunk | Trunk with the patches |
|---|---|---|
| Cases in `tests/` | 96 of 103 | 103 of 103 |
| Examples | both accepted | both rejected |

The 7 cases that fail on trunk are the two holes: 5 false proofs that are accepted, and 2 good proofs that are rejected because of the dropped clause.

A compiler from IMP to a stack machine, with a correctness proof in xhc of about 350 lines, is also accepted with the patches, and 12 broken versions of it are rejected.

The scripts of `xhc-dependent-smoke` also pass with the patches. The test suites of `xhc-dependent` and `xhc-cubical` do not compile, with or without the patches: they use names that are gone, such as `MultOne`. The other upstream test suites, the script of `xhc-cubical-smoke`, and the Linux and WebAssembly targets, were not run. This is tested, not proved. More holes are possible.

The patches and this report were written with Claude Code.
