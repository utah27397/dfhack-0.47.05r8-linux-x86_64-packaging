# dfhack-0.47.05r8 Linux packaging

Debian package wrapper for DFHack 0.47.05-r8.

This repository tracks only packaging metadata and pinned source submodules.
Runtime package contents under `opt/` and `usr/` are local staging artifacts and
are intentionally ignored.

## Quick Start

Install from the shared APT repository. APT installs the exact required Dwarf
Fortress package automatically:

```sh
curl -fsSL https://utah27397.github.io/dwarf-fortress-0.47.05-apt-repository/df04705-packaging.sources \
  -o /tmp/df04705-packaging.sources
sudo install -o root -g root -m 0644 /tmp/df04705-packaging.sources \
  /etc/apt/sources.list.d/df04705-packaging.sources
rm /tmp/df04705-packaging.sources
sudo apt-get update
sudo apt-get install dfhack-0.47.05+r8
```

Alternatively, download the latest release directly after installing the Dwarf
Fortress package:

```sh
curl -LO 'https://github.com/utah27397/dfhack-0.47.05r8-linux-x86_64-packaging/releases/latest/download/dfhack-0.47.05+r8_0.47.05+r8-1df04705.2_amd64.deb'
sudo apt install './dfhack-0.47.05+r8_0.47.05+r8-1df04705.2_amd64.deb'
```

Run DFHack directly, or use the diverted `dwarffortress` wrapper:

```sh
dfhack
dwarffortress
```

DFHack is the default route for `dwarffortress` while this package is installed.
The wrapper consumes these options before passing the remaining arguments to the
game:

```text
dwarffortress [--dfhack | --dfhack=true] [game args]
dwarffortress [--no-dfhack | --vanilla | --dfhack=false] [game args]
DFHACK=1 dwarffortress [game args]
DFHACK=0 dwarffortress [game args]
```

Examples:

```sh
dwarffortress --dfhack
dwarffortress --no-dfhack
dwarffortress --vanilla
DFHACK=0 dwarffortress
```

Build locally instead:

```sh
git clone --recursive https://github.com/utah27397/dfhack-0.47.05r8-linux-x86_64-packaging.git
cd dfhack-0.47.05r8-linux-x86_64-packaging
make build
sudo apt install '../dfhack-0.47.05+r8_0.47.05+r8-1df04705.2_amd64.deb'
```

Build:

```sh
git submodule update --init
make build
```

`make build` assembles a clean DFHack source tree under `.build/` from the
pinned source submodules, overlays the scripts and Stonesense source trees into
the paths expected by DFHack, builds DFHack, stages the install tree under
`opt/dfhack-0.47.05r8`, and then builds the Debian package. The ignored `opt/`
tree is generated output.

The official upstream release URL and digest are kept in `upstream.env` for
comparison provenance. The package itself builds from the pinned source
submodules listed below.

Pinned source checkouts live under `upstream/`:

* `upstream/dfhack` tracks
  `https://github.com/utah27397/dfhack.git` at
  `packaging/0.47.05-r8`.
* `upstream/dfhack-scripts` tracks
  `https://github.com/utah27397/scripts.git` at
  `packaging/0.47.05-r8`.
* `upstream/stonesense` tracks
  `https://github.com/utah27397/stonesense.git` at
  `packaging/0.47.05-r8`.

The source forks contain the package-specific source changes, including routing
DFHack, scripts, and Stonesense generated outputs under `exports/`. The ignored
tree under `opt/dfhack-0.47.05r8` is the generated DFHack staging tree used to
build the Debian package. The package installs that tree under
`/opt/dfhack-0.47.05r8`. Tracked launcher sources live under `scripts/` and are
installed under `usr/bin/` during the package build.

Runtime layout:

* The `dwarf-fortress-0.47.05` package owns the immutable game tree under
  `/opt/dwarf-fortress-0.47.05`.
* The `dfhack-0.47.05+r8` package owns the immutable DFHack tree under
  `/opt/dfhack-0.47.05r8`.
* Addon packages can install separate immutable trees under `/opt` and, when
  needed, provide their own wrapper diversion to overlay those files at runtime.
* The `/usr/bin/dfhack` launcher creates a per-user runtime tree under
  `$XDG_RUNTIME_DIR/dfhack-0.47.05r8` by merging symlinks from both immutable
  trees.
* The package diverts the Dwarf Fortress launcher from `/usr/bin/dwarffortress`
  to `/usr/bin/dwarffortress.dwarf-fortress-0.47.05` and installs a replacement
  `/usr/bin/dwarffortress`.
* The replacement `/usr/bin/dwarffortress` defaults to DFHack. Use
  `dwarffortress --no-dfhack`, `dwarffortress --vanilla`, or
  `DFHACK=0 dwarffortress` to launch the vanilla wrapper. Use `--dfhack` or
  `DFHACK=1` to select DFHack explicitly.
* Dwarf Fortress `data` and `raw` are stored under
  `~/.local/share/dwarf-fortress-0.47.05` and linked into the runtime tree.
* DFHack `blueprints`, `dfhack-config`, `exports`, and `stocksettings` are
  stored under `~/.local/share/dfhack-0.47.05r8` and linked into the runtime
  tree.
* Generated output, including the default `exportlegends` folders, is stored
  under `~/.local/share/dfhack-0.47.05r8/exports`.

Removal cleanup:

* The package records the DFHack default files that can be seeded into
  `~/.local/share/dfhack-0.47.05r8`.
* On package removal, only those recorded files are removed from user trees, and
  only when they are byte-identical to the matching packaged file.
* User-modified files and addon-owned defaults are left in place.
* The `/usr/bin/dwarffortress` diversion is removed so the Dwarf Fortress
  package wrapper is restored.

## Latest Release

Download the current Debian package from the
[latest GitHub release](https://github.com/utah27397/dfhack-0.47.05r8-linux-x86_64-packaging/releases/latest).

## Related Repositories

- [Dwarf Fortress 0.47.05 Linux x86_64 packaging](https://github.com/utah27397/dwarf-fortress-0.47.05-linux-x86_64-packaging)
- [DFHack 0.47.05-r8 Linux x86_64 packaging](https://github.com/utah27397/dfhack-0.47.05r8-linux-x86_64-packaging)
- [DFHack scripts backport Linux packaging](https://github.com/utah27397/dfhack-scripts-backport-0.47.05r8-linux-packaging)
- [Dwarf Therapist v41.2.5 Linux x86_64 packaging](https://github.com/utah27397/dwarf-therapist-v41.2.5-linux-x86_64-packaging)
