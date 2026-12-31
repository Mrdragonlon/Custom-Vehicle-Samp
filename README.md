# Custom Vehicle Skin

Server-delivered custom vehicle and weapon models for SA-MP and **open.mp** servers.

> **项目接手说明（国内作者接手）**
>
> Custom Vehicle Skin（CVS）原由 **derrick0930** 开发并开源，原 CVS 作者源码仓库：[derrick0930/Custom-Vehicle-Samp](https://github.com/derrick0930/Custom-Vehicle-Samp)。
> 本项目现已由**国内作者 Mrdragonlon** 接手维护与发布，新的项目地址：[Mrdragonlon/Custom-Vehicle-Samp](https://github.com/Mrdragonlon/Custom-Vehicle-Samp)。
> 共同创作者：**a2664955622**（[GitHub 主页](https://github.com/a2664955622)）。最新更新说明见 [RELEASE_REPORT.md](RELEASE_REPORT.md)，发布包见 [Releases](https://github.com/Mrdragonlon/Custom-Vehicle-Samp/releases) 或直接下载 [Custom-Vehicle-Samp-openmp-release.zip](https://github.com/Mrdragonlon/Custom-Vehicle-Samp/raw/main/release/Custom-Vehicle-Samp-openmp-release.zip)。
>
> **Maintenance notice**: This CVS project was originally created by derrick0930 at https://github.com/derrick0930/Custom-Vehicle-Samp. It is now maintained and released by Chinese developer Mrdragonlon at https://github.com/Mrdragonlon/Custom-Vehicle-Samp. Co-creator: a2664955622 (https://github.com/a2664955622).

## Table of contents

- [Preview](#preview)
- [Overview](#overview)
- [How it works](#how-it-works)
- [Repository structure](#repository-structure)
- [Requirements](#requirements)
- [Building](#building)
- [Installation](#installation)
- [Usage](#usage)
  - [Model folders and model.ini](#model-folders-and-modelini)
  - [Custom weapon models](#custom-weapon-models)
  - [Custom animations (IFP)](#custom-animations-ifp)
  - [Custom player actions (dance IFP)](#custom-player-actions-dance-ifp)
  - [Download progress overlay and login flow](#download-progress-overlay-and-login-flow)
- [API reference](#api-reference)
- [Limits and assumptions](#limits-and-assumptions)
- [Troubleshooting](#troubleshooting)
- [Reporting issues](#reporting-issues)
- [Acknowledgements](#acknowledgements)
- [Credits](#credits)

## Preview

![Custom vehicles spawned in game](docs/preview-ifp.png)

![A custom vehicle next to a standard Infernus](docs/preview.png)

## Overview

| Component | Output | Purpose |
| --- | --- | --- |
| Unified server binary (`server/main.cpp` + `server/cvs_core.hpp`) | `dist/cvs.dll` / `dist/cvs.so` | Works as both a **native open.mp component** (`components/`) and a **SA-MP / legacy plugin** (`plugins/`): streams models from disk via a bounded worker pool, enforces online-player auth, filters by open.mp `VirtualWorld`/`Interior`/radius, and handles GMX cleanly |
| Client plugin (`client/main.cpp`) | `dist/vehskin.asi` | Waits for `OnPlayerConnect` (with non-CVS server backoff), renders an auto-localized (English / Chinese) D3D9 overlay, caches and verifies vehicle models, hides the stock vehicle until the custom model is bound, and optionally preloads models, loads embedded COL2/COL3 collision safely for tanks/jets/helis/boats, swaps custom `.ifp` animations and locally replaces custom weapon models |
| Gamemode include (`example/cvs.inc`) | `cvs.inc` | Pawn API (compatible with both `<a_samp>` and `<open.mp>`) used to gate `OnPlayerConnect` before login, create/track custom vehicles, register custom weapon models, and fire `OnPlayerCVSDownloadFinish` |

Key features:

- Custom vehicle appearance with the handling and physics of a standard base vehicle (model IDs 400 to 611).
- Custom weapon appearance for standard SA-MP weapon IDs (43 model-backed weapons, IDs 1-46 excluding unused 19-21). Weapon replacement is client-local, so players without `vehskin.asi` continue to see the stock weapon.
- Built-in HTTP file server that shares the same port number as the game server, so no extra port is needed.
- Download-once caching on the client, keyed by server address and port. Every cached file is CRC-verified against the server manifest on each connect; stale or damaged files are re-downloaded and replaced atomically (no manual cache deletion needed). `.meta` files are informational only.
- **Stock-model hiding and on-demand binding**: a custom-base vehicle is detected as soon as the game adds it (`CWorld::Add`), its `/vehicles` mapping is fetched immediately, the stock model is render-hidden until the custom model is bound, and the swap happens at the next pre-render boundary. Per-model preloading is **opt-in** and disabled by default for join-time stability; create `enable_preload.txt` in the server cache folder to preload all models after a 30-second settle period. On-demand loading is always active.
- Modern client-side download table overlay (Direct3D9 + GDI+): clean dark rounded card with `TYPE`, `FILE`, `PROGRESS` (`0%`–`100%`), speed (`KB/s`), and overall progress bar — no intrusive `DIALOG_STYLE_TABLIST_HEADERS` dialog.
- Built-in **Custom Models** panel (`F3` hotkey directly in `vehskin.asi` for all SA-MP versions): unlocks a free mouse cursor, supports mouse wheel / `Up`/`Down` scrolling, top-right `X` close button, and displays every registered custom model ID, file name, base ID, total size, and `READY`/`MISSING` status.
- `OnPlayerConnect` synchronization: the download overlay appears only after `OnPlayerConnect` fires (not during the SA-MP loading screen), and server login/account systems can wait for `OnPlayerCVSDownloadFinish`.
- Per-vehicle application, so custom and standard vehicles can coexist freely.
- Custom animations: an optional `.ifp` file per model (GTA: SA `ANP3` format) replaces the rider animations of custom motorbikes.
- Custom player actions: standalone player `.ifp` files can replace a stock `ApplyAnimation` trigger; five example dances are supported (IFP files are not included in the release package) — Maniac (`models/cvs_dance.ifp`, `/dance [playerid]`, `PED/TAP_HAND`), Qinghai Yao (`models/cvs_qinghaiyao.ifp`, `/qhy [playerid]`, `PED/IDLE_HBHB`), and `cvs_more_dances.pwn` with breakdance (`/bhr`, `PED/car_hookertalk`), See Tinh girl dance (`/seetinh`, `PED/IDLE_taxi`) and Levan Polkka leek dance (`/polkka`, `PED/gum_eat`). Clients without the plugin keep seeing the original stock animation.
- Model folders: each model can live in its own `models/<id>/` folder described by a `model.ini` file, loaded in one call with `CVS_LoadModels`.
- Per-model tuning in `model.ini`: headlight, taillight, and wheel/mudguard position offsets.
- Pure Pawn API with a single include file, plus a ready-to-run example gamemode.

## How it works

1. The gamemode registers each custom model, either with `CVS_AddModel` (custom ID, base vehicle ID and a pair of files in the server `models/` folder) or in bulk with `CVS_LoadModels`, which reads `models/<id>/model.ini` folders. An optional `.ifp` animation file is attached with `CVS_SetModelAnim` or the `IFP` key of `model.ini`.
2. `CVS_Start` starts the HTTP file server on the game server's TCP port. The server exposes `/connect`, `/manifest`, `/vehicles`, `/files/<name>`, and `/progress`.
3. When a player joins, `OnPlayerConnect` calls `CVS_StartPlayerDownload(playerid)` at the very top (before login/account systems). `vehskin.asi` polls `/connect` so nothing appears during the SA-MP loading screen; as soon as `OnPlayerConnect` signals ready, the client fetches `/manifest`, displays the modern download table overlay, downloads any missing or changed files (`.dff`, `.txd`, `.ifp`), and notifies `/progress` when done so `OnPlayerCVSDownloadFinish(playerid)` runs the login flow.
4. Vehicles created with `CVS_CreateVehicle` are spawned using the base vehicle ID. The plugin keeps track of their custom model and position, and the client swaps in the custom model for those vehicles only. Once the cache is verified and the connection/login transition has settled (15 seconds, playing state and local player ped present), the client preloads the registered vehicle models; vehicles spawned earlier load on demand. When a custom-base vehicle enters the world, a `CWorld::Add` hook wakes the `/vehicles` poll immediately and a `CWorld::Process` hook binds the preloaded model before the next scene render; the regular 350 ms poll and `EndScene` pass remain as fallbacks. Collision is finalized at bind time, after the stock base collision has streamed. If the model has an `.ifp`, the client also swaps in the custom rider animations while the player is on, or next to, that vehicle.
5. Weapon models are registered with `CVS_AddWeaponModel` or `CVS_LoadModels` (`Type=Weapon`). They are downloaded through the same `/manifest` + `/files/` cache as vehicle models. On plugin clients the local `CWeaponModelInfo` for the base weapon is replaced with the MOD clump; the server never changes weapon IDs, so clients without the plugin still render the stock weapon.

## Repository structure

```
CustomVehicle/
|-- client/
|   |-- main.cpp            Client plugin source (vehskin.asi)
|   `-- build.ps1           Legacy build script
|-- server/
|   |-- cvs_core.hpp        Shared server core (HTTP file server, vehicle/weapon models, AMX natives)
|   |-- main.cpp            Unified SA-MP plugin + open.mp native component entry point (cvs.dll / cvs.so)
|   |-- plugin.def          MSVC export table for SA-MP plugin
|   `-- sdk/                SA-MP plugin SDK headers and sources
|-- common/
|   `-- weapon_models.hpp   Official SA-MP weapon ID -> GTA weapon model ID mapping (shared by server and client)
|-- example/
|   |-- cvs.inc             Pawn include (supports both <a_samp> and <open.mp>)
|   |-- cvs_dance.pwn       `/dance [playerid]` example filterscript for the dance IFP
|   |-- cvs_qinghaiyao.pwn  `/qhy [playerid]` example filterscript for the Qinghai Yao dance IFP
|   |-- cvs_more_dances.pwn  `/bhr`, `/seetinh`, `/polkka` example filterscript for breakdance, See Tinh and Levan Polkka
|   |-- example.pwn         Example gamemode for SA-MP (zcmd)
|   `-- example_omp.pwn     Example gamemode for open.mp (<open.mp>)
|-- docs/                   Images used by this README
|-- models/                 Place your .dff, .txd and .ifp files here (custom assets are not included in release packages)
|-- dist/                   Build output (ignored by Git)
|-- CMakeLists.txt          CMake build for open.mp component, SA-MP plugin & client ASI
|-- build-omp-windows.ps1   Builds open.mp component (and optional SA-MP/client) on Windows (MSVC)
|-- build-omp-linux.sh      Builds open.mp component on Linux (CMake, 32-bit)
|-- build-windows.sh        Builds SA-MP cvs.dll and vehskin.asi into dist/ (clang, Windows)
|-- build-linux.sh          Builds SA-MP cvs.so into dist/ (Zig, Linux)
|-- .gitattributes
|-- .gitignore
`-- README.md
```

## Requirements

### Build tools (Windows)

These are needed for `build-windows.sh`, which builds `cvs.dll` and `vehskin.asi`.

| Requirement | Notes |
| --- | --- |
| Windows 10 or later | Required to build the Windows plugins and to run the client |
| Git for Windows | Provides `git` and Git Bash, which runs `build-windows.sh` (an MSYS2 shell also works) |
| Clang (`clang++`) or MinGW-w64 `g++` | Must target 32-bit `i686-w64-windows-gnu` / `i686-w64-mingw32`. Both SA-MP and GTA: San Andreas are 32-bit, so a 64-bit target will not work |
| MinGW-w64 runtime for i686 | Headers, import libraries (`winhttp`, `d3d9`, `gdi32`, `gdiplus`, `ws2_32`) and static `winpthread` |
| SA-MP server package | Supplies `pawno` (the Pawn compiler) for the example gamemode |
| `zcmd.inc` | Only needed to compile `example/example.pwn` |

Confirm that the compiler is available:

```powershell
clang++ --version
```

### Build tools (Linux / cross-compile)

These are needed for `build-linux.sh` (or compiling `cvs.so` from Windows with Zig). The client plugin (`vehskin.asi`) is Windows only.

| Requirement | Notes |
| --- | --- |
| Linux (x86-64 or x86) or Windows | The 32-bit ELF target is cross-compiled by Zig, so no 32-bit system libraries are needed |
| Zig | Version 0.11 or newer, from <https://ziglang.org/download/>. `zig` must be in `PATH`. Zig bundles its own clang, libc headers and libc++, so no separate `gcc`, `clang` or `multilib` packages are required |
| Bash | Runs `build-linux.sh` |

Confirm that Zig is available:

```sh
zig version
```

### Runtime

| Side | Requirement |
| --- | --- |
| Server | **open.mp server** (native component `components/cvs.dll` or `components/cvs.so`, or legacy plugin via `pawn.legacy_plugins`), or **SA-MP server** (all versions) for Windows (`cvs.dll`) / Linux (`cvs.so`) |
| Client | SA-MP / open.mp launcher with GTA: San Andreas 1.0 (US) and an ASI loader, such as Ultimate ASI Loader |
| Network | The game server port must be open for both UDP (game traffic) and TCP (model downloads) |

## Building

| Script | Platform | Compiler | Output |
| --- | --- | --- | --- |
| `build-omp-windows.ps1` | Windows (PowerShell) | CMake + MSVC (Win32) | `dist/omp/cvs.dll` (native open.mp component), plus optional `dist/cvs.dll` & `dist/vehskin.asi` |
| `build-omp-linux.sh` | Linux | CMake + 32-bit GCC/Clang (`-m32`) | `dist/omp/cvs.so` (native open.mp component), plus optional `dist/cvs.so` |
| `build-windows.sh` | Windows (Git Bash or MSYS2) | `clang++` | `dist/cvs.dll`, `dist/vehskin.asi` |
| `build-linux.sh` | Linux (or Windows with Zig) | `zig c++` | `dist/cvs.so` |

### open.mp server component (CMake)

On **Windows** (requires Visual Studio C++ build tools + CMake; MSVC is required so the C++ ABI matches `omp-server.exe`):

```powershell
# Build native open.mp component (dist/omp/cvs.dll)
.\build-omp-windows.ps1 -Target omp

# Or build open.mp component + legacy SA-MP plugin + client ASI together
.\build-omp-windows.ps1 -Target all
```

On **Linux** (requires CMake and a 32-bit C++17 toolchain such as `g++-multilib`):

```sh
./build-omp-linux.sh omp
```

CMake automatically fetches `open.mp-sdk` via `FetchContent` if it is not already present in `server/omp-sdk/` (or you can pass `-OmpSdkDir <path>` / `OMP_SDK_DIR=<path>`).

### Windows

`build-windows.sh` compiles the server plugin and the client plugin in one go.

1. Install the build tools listed under [Build tools (Windows)](#build-tools-windows), including Git for Windows.
2. Open **Git Bash** and download the project:

   ```sh
   git clone https://github.com/Mrdragonlon/Custom-Vehicle-Samp.git
   cd Custom-Vehicle-Samp
   ```

   If you downloaded a ZIP instead, extract it and run `cd` into the extracted folder (for example `cd CustomVehicle`).

3. Check that the compiler is found:

   ```sh
   clang++ --version
   ```

4. Run the build script:

   ```sh
   ./build-windows.sh
   ```

   If the script is not executable on your system, run `bash build-windows.sh` instead. From PowerShell, use `bash .\build-windows.sh`. Note that `vehskin.asi` links `-lwinhttp -ld3d9 -lgdi32 -lgdiplus`.

5. Collect the results from the `dist/` folder:

   | File | Goes to |
   | --- | --- |
   | `dist/cvs.dll` | The `plugins/` folder of your SA-MP server |
   | `dist/vehskin.asi` | The GTA: San Andreas folder on each player's PC |

| Command | Action |
| --- | --- |
| `./build-windows.sh` | Builds the server plugin and the client plugin |
| `./build-windows.sh server` | Builds only `dist/cvs.dll` |
| `./build-windows.sh client` | Builds only `dist/vehskin.asi` |
| `./build-windows.sh clean` | Removes `cvs.dll` and `vehskin.asi` from `dist/` |

The script stops at the first error. To use a different compiler, set `CXX`, for example `CXX=/c/llvm/bin/clang++ ./build-windows.sh`.

### Linux

`build-linux.sh` builds the 32-bit SA-MP server plugin with Zig.

1. Install Zig as described under [Build tools (Linux)](#build-tools-linux--cross-compile) and check it with `zig version`.
2. From the project folder, run:

   ```sh
   ./build-linux.sh
   ```

   If the script is not executable, run `bash build-linux.sh` instead.

3. Copy `dist/cvs.so` to the `plugins/` folder of your SA-MP Linux server.

| Command | Action |
| --- | --- |
| `./build-linux.sh` | Builds `dist/cvs.so` (same as `./build-linux.sh build`) |
| `./build-linux.sh clean` | Removes `dist/cvs.so` |

The script stops at the first error. It reads two optional environment variables:

| Variable | Default | Purpose |
| --- | --- | --- |
| `ZIG` | `zig` | Path to the Zig executable, for example `ZIG=/opt/zig/zig ./build-linux.sh` |
| `TARGET` | `x86-linux-gnu.2.17` | Zig target triple. The `.2.17` suffix sets the minimum glibc version, so the plugin also loads on older distributions. Raise or lower it if your server needs a different glibc |

To verify the result:

```sh
file dist/cvs.so                      # should say: ELF 32-bit LSB shared object, Intel 80386
readelf -d dist/cvs.so | grep NEEDED  # should not list libstdc++.so.6
```

## Installation

### open.mp Server (Recommended — Native Component)

1. Copy the unified `dist/cvs.dll` (Windows) or `dist/cvs.so` (Linux) into your open.mp server's `components/` folder. Components load automatically — no `pawn.legacy_plugins` entry is needed.
2. Copy `example/cvs.inc` to your Pawn include directory (e.g. `qawno/include/`).
3. Include `<open.mp>` and `"cvs"` in your gamemode (see `example/example_omp.pwn`). `CVS_Start()` automatically reads `network.port` and `network.bind` from `config.json`.
4. Create a `models/` folder in the server root (next to `omp-server.exe` / `omp-server`) and place your `.dff`, `.txd` and optional `.ifp` files in it, either directly or in `models/<id>/` sub-folders.
5. Open the game port (`network.port`) for both UDP and TCP in your firewall.

> **Alternative (Legacy Plugin Mode):** The exact same `dist/cvs.dll` / `dist/cvs.so` also exports legacy SA-MP entry points and can be placed in `plugins/` (with `"cvs"` in `pawn.legacy_plugins` or `server.cfg`). Native component mode in `components/` is recommended for open.mp.

### SA-MP Server

1. Copy `dist/cvs.dll` to the `plugins/` folder of your SA-MP server.
2. Add the plugin to `server.cfg`:

   ```
   plugins cvs
   ```

3. Copy `example/cvs.inc` to `pawno/include/`.
4. Create a `models/` folder in the server root (next to `samp-server.exe`) and place your `.dff`, `.txd` and optional `.ifp` files in it, either directly or in `models/<id>/` sub-folders (see [Model folders and model.ini](#model-folders-and-modelini)).
5. Open the game port for TCP as well as UDP in your firewall.

### Linux server (beta)

A `.so` build of the server plugin is released for SA-MP Linux servers. It is still in **beta**. If you find an error, please [open an issue](https://github.com/Mrdragonlon/Custom-Vehicle-Samp/issues) (see [Reporting issues](#reporting-issues)).

1. Download `cvs.so` from the [Releases](https://github.com/Mrdragonlon/Custom-Vehicle-Samp/releases) page, or build it yourself with `./build-linux.sh` (see [Building](#building)), and copy it to the `plugins/` folder of your server.
2. Add the plugin to `server.cfg`:

   ```
   plugins cvs.so
   ```

3. Follow steps 3 to 5 of the [Server](#server) section. The `models/` folder goes in the server root (note that Linux file names are case-sensitive), and players still use `vehskin.asi`.

### Client

1. Copy `dist/vehskin.asi` to the GTA: San Andreas installation folder, next to `gta_sa.exe`.
2. Make sure an ASI loader is installed.
3. Connect through the SA-MP launcher. The client reads the server address and port from the launcher arguments, so connecting through unusual methods that skip them is not supported.

Cached files (`.dff`, `.txd` and `.ifp`) are stored in `Documents\GTA San Andreas User Files\SAMP\cvs_cache\`, in one sub-folder per server address and port. Every cached file is fully CRC-verified against the server manifest on each connect; stale or damaged files are re-downloaded automatically and replaced atomically. You no longer need to delete the cache folder to repair a bad model.

Client cache flags (create an empty file in the server's `cvs_cache\<host>_<port>\` folder):

- `enable_preload.txt` — opt in to loading all vehicle models after a 30-second settle period. Preloading is off by default because it could coincide with login/teleport traffic and crash inside `CPed::ProcessEntityCollision`; on-demand loading is always active.
- `disable_preload.txt` — force-disable preloading even if `enable_preload.txt` exists.
- `disable_spawn_hook.txt` — disable the `CWorld::Add`/`CWorld::Process` fast path and fall back to the regular `/vehicles` polling and `EndScene` pass. The other client hooks are unchanged.

## Usage

Register models and start the file server in `OnGameModeInit`, then create vehicles with `CVS_CreateVehicle`:

```pawn
#include <a_samp>
#include "cvs"

public OnGameModeInit()
{
    CVS_AddModel(20001, 411, "infernus_red.dff", "infernus_red.txd");
    CVS_AddModel(20002, 451, "turismo_gold.dff", "turismo_gold.txd");
    CVS_Start();
    return 1;
}
```

Create and remove vehicles:

```pawn
new vehicleid = CVS_CreateVehicle(20001, x, y, z, angle);
CVS_DestroyVehicle(vehicleid);
```

The file names passed to `CVS_AddModel` are resolved inside the server `models/` folder. The `.dff`, `.txd` and `.ifp` names must be plain file names (no paths) and must differ from each other. Files are looked up by name when a client downloads them, so every file name must be unique across all models: two models cannot both use a file called `model.dff`.

### Model folders and model.ini

Instead of one `CVS_AddModel` call per model, put each model in its own folder named after its custom ID and call `CVS_LoadModels()` once, before `CVS_Start`:

```
models/
|-- 20001/
|   |-- model.ini
|   |-- huracan.dff
|   `-- huracan.txd
`-- 20003/
    |-- model.ini
    |-- chopper.dff
    |-- chopper.txd
    `-- chopper.ifp
`-- 20010/
    |-- model.ini
    |-- custom_deagle.dff
    `-- custom_deagle.txd
```

`model.ini`:

```ini
[Model]
Name=Chopper
VisualBase=463
DFF=chopper.dff
TXD=chopper.txd
IFP=chopper.ifp

[Lighting]
HeadlightOffsetX=0.0
HeadlightOffsetY=0.0
HeadlightOffsetZ=0.0
TaillightOffsetX=0.0
TaillightOffsetY=0.0
TaillightOffsetZ=0.0

[Offsets]
FrontWheelOffsetY=0.0
FrontWheelOffsetZ=0.0
RearWheelOffsetY=0.0
RearWheelOffsetZ=0.0
```

Weapon models use the same folder layout, with `Type=Weapon` and a SA-MP weapon ID instead of a vehicle base:

```ini
[Model]
Name=Custom Desert Eagle
Type=Weapon
WeaponID=24
DFF=custom_deagle.dff
TXD=custom_deagle.txd
```

| Key | Meaning |
| --- | --- |
| `Name` | Display name of the model (informational) |
| `Type` | Optional: `Vehicle` (default) or `Weapon` |
| `VisualBase` (or `Base`) | Base vehicle ID, 400 to 611. The vehicle keeps this vehicle's handling and physics. For a weapon folder, `Base` also accepts the weapon ID |
| `WeaponID` (or `WeaponBase`, `BaseWeapon`) | SA-MP weapon ID, 1 to 46. Setting this implies `Type=Weapon`; unused IDs 19 to 21 are rejected |
| `DFF`, `TXD` | Model and texture file names, in the same folder |
| `IFP` | Optional animation file in the same folder. If it is missing or unreadable, the model loads without it |
| `HeadlightOffset*`, `TaillightOffset*` | Added to the headlight and taillight positions of the base vehicle |
| `FrontWheelOffsetY/Z`, `RearWheelOffsetY/Z` | Added to the front wheel (and `mudguard` on bikes) and rear wheel positions of the base vehicle |

Lines starting with `#` or `;` are comments and every offset defaults to `0.0`. The folder name is the custom ID (20001 to 30000, shared by vehicle and weapon models). A folder is skipped, and a message is written to the server log, when `model.ini` is missing, the base or file names are invalid, or the `.dff` or `.txd` is not found. A model whose custom ID or weapon base is already registered is not replaced. `CVS_LoadModels` returns the number of vehicle and weapon models loaded.

### Custom weapon models

Register a weapon model directly, or use a `Type=Weapon` folder with `CVS_LoadModels`:

```pawn
CVS_AddWeaponModel(20010, WEAPON_DEAGLE, "custom_deagle.dff", "custom_deagle.txd");
```

Use normal SA-MP weapon IDs in gameplay; no custom weapon ID is needed:

```pawn
GivePlayerWeapon(playerid, WEAPON_DEAGLE, 100);
// or, when starting from the CVS custom ID:
CVS_GivePlayerWeapon(playerid, 20010, 100);
```

The client replaces the weapon's stock model info (`CWeaponModelInfo`) locally after download/cache verification. The replacement applies to every weapon of that base ID on plugin clients. Players without `vehskin.asi` never run this code, so they see the original weapon. Only one custom model may be registered per base weapon ID; a second registration is rejected. `CVS_GetWeaponModel(weaponid)` returns the registered custom ID, and `CVS_GetWeaponBase(customid)` returns the base SA-MP weapon ID.

As with vehicle models, the `.txd` must contain the textures referenced by the `.dff`. Weapon animations, damage, ammo and aiming remain those of the base SA-MP weapon.

Weapon IDs use the standard SA-MP/GTA:SA definitions. The supported mapping to `CModelInfo` indexes is:

| Weapon ID | Model ID | Weapon ID | Model ID | Weapon ID | Model ID | Weapon ID | Model ID |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 Brass Knuckles | 331 | 13 Vibrator 2 | 324 | 25 Shotgun | 349 | 37 Flamethrower | 361 |
| 2 Golf Club | 333 | 14 Flowers | 325 | 26 Sawn-off | 350 | 38 Minigun | 362 |
| 3 Nightstick | 334 | 15 Cane | 326 | 27 SPAS-12 | 351 | 39 Satchel | 363 |
| 4 Knife | 335 | 16 Grenade | 342 | 28 Micro Uzi | 352 | 40 Detonator | 364 |
| 5 Baseball Bat | 336 | 17 Tear Gas | 343 | 29 MP5 | 353 | 41 Spray Can | 365 |
| 6 Shovel | 337 | 18 Molotov | 344 | 30 AK-47 | 355 | 42 Fire Extinguisher | 366 |
| 7 Pool Cue | 338 | 22 Colt 45 | 346 | 31 M4 | 356 | 43 Camera | 367 |
| 8 Katana | 339 | 23 Silenced Pistol | 347 | 32 Tec-9 | 372 | 44 Night Vision | 368 |
| 9 Chainsaw | 341 | 24 Desert Eagle | 348 | 33 Country Rifle | 357 | 45 Thermal | 369 |
| 10 Dildo | 321 |  |  | 34 Sniper Rifle | 358 | 46 Parachute | 371 |
| 11 Dildo 2 | 322 |  |  | 35 RPG | 359 |  |  |
| 12 Vibrator | 323 |  |  | 36 Heat-Seeker | 360 |  |  |

Weapon ID `0` (unarmed) has no model. IDs `19-21` are unused/script-only weapon types and are rejected, as are IDs above `46`. `F3` lists weapon model entries with a `W<weapon id>` value in the base column.

### Custom animations (IFP)

A model can ship a custom `.ifp` animation file. Attach it in `model.ini` with the `IFP` key, or in Pawn after registering the model:

```pawn
CVS_AddModel(20003, 463, "chopper.dff", "chopper.txd");
CVS_SetModelAnim(20003, "chopper.ifp");
```

Requirements and behaviour:

- The file must be a GTA: San Andreas `ANP3` animation file placed in the server `models/` folder (or the model's folder). Files in another format are ignored and a message is written to the client log.
- Animations are matched by name against the originals, so the `.ifp` should contain animations with the same names as the standard bike animations it replaces.
- The custom animations replace the rider animations of the bike groups (`bike*` and `choppa`) via `CAnimBlendStaticAssociation::Init`, preserving the original sequence arrays when restored. They are active while the player is on a custom vehicle that has an `.ifp`, or standing within about 4 metres of one (for mounting/dismounting), and the default animations are restored afterwards.
- The `.ifp` is downloaded and cached like the `.dff` and `.txd`.

### Custom player actions (dance IFP)

Besides vehicle rider animations, a server can download a standalone player animation and use it to replace a stock `ApplyAnimation` trigger. Five example dances are supported (IFP files are not included in the release package):

- `models/cvs_dance.ifp` — "Maniac" by J16D, mapped onto the stock `PED/TAP_HAND` trigger; filterscript `example/cvs_dance.pwn` provides `/dance [playerid]`.
- `models/cvs_qinghaiyao.ifp` — a 1050-frame (34.97 s) Qinghai Yao dance retargeted from the GTA V/Online "qhy" YCD (老宅, <https://mod.3dmgame.com/mod/207108>) onto the stock `PED/IDLE_HBHB` trigger; filterscript `example/cvs_qinghaiyao.pwn` provides `/qhy [playerid]` (alias `/qinghaiyao`). See the Qinghai Yao subsection below.
- `models/cvs_breakdance.ifp` — 37.43 s breakdance extracted from the `WEAPON_crouch` clip of the mobile breakdance `ped.ifp` (maicol818 gamerpro / Bardash_Yankee); stock `PED/car_hookertalk`; filterscript `example/cvs_more_dances.pwn` provides `/bhr [playerid]` (alias `/breakdance`).
- `models/cvs_seetinh.ifp` — See Tinh ("少女舞") by J16D, 30.23 s; stock `PED/IDLE_taxi`; `/seetinh [playerid]` (alias `/shaonv`).
- `models/cvs_polkka.ifp` — Ievan Polkka / Levan Polkka ("甩葱舞") from A74's `A74_Anims_Cleo`, 151.30 s; stock `PED/gum_eat`; `/polkka [playerid]` (alias `/cong`).

Register the mapping before players connect, then use the stock animation from a command:

```pawn
public OnFilterScriptInit()
{
    CVS_AddPlayerAnim("cvs_dance.ifp", "PED", "TAP_HAND");
}

public OnPlayerCommandText(playerid, cmdtext[])
{
    if (strcmp(cmdtext, "/dance", true) == 0)
    {
        // Non-plugin clients see this original animation.
        ApplyAnimation(playerid, "PED", "TAP_HAND", 4.0, 1, 0, 0, 0, 0, 1);
        return 1;
    }
    return 0;
}
```

`example/cvs_dance.pwn` is a ready-to-compile filterscript with `/dance [playerid]`, `/cvsdance [playerid]`, and the registration above:

1. Copy `models/cvs_dance.ifp` to the server's `models/` folder.
2. Compile `example/cvs_dance.pwn` and place the `.amx` in `filterscripts/`.
3. Add `cvs_dance` to the `filterscripts` line in `server.cfg`.

How it behaves:

- The server only calls the stock `ApplyAnimation("PED", "TAP_HAND", ...)` for the chosen player. Players without `vehskin.asi` see the normal original animation.
- Plugin clients download `cvs_dance.ifp` through the same `/manifest` and cache as vehicle models (manifest entry `A|...`). In memory, the client renames the IFP's first animation to the trigger animation name, loads it as an ANP3 block, and redirects the matching hierarchy in `CAnimManager::BlendAnimation`. This is global per client, so both the target and other plugin-visible players show the custom dance.
- `PED/TAP_HAND` is used because it is a rare, always-loaded ped animation that works on SA-MP 0.3.DL-R1. `DANCING/dance_loop` is not usable as the trigger there (the `dancing` block has no loaded association group and the call leaves the player in `IDLE_STANCE`), so do not use it as the fallback.
- Each registration maps one stock trigger to one IFP. Use a different stock trigger for another custom action.
- The client only needs the new `vehskin.asi`; the server needs the updated CVS plugin and a restart to load the new native and manifest entry.
- The example `/dance [playerid]` command has no permission check. Add your own admin/RCON check before deploying it on a public server.

#### Qinghai Yao (`cvs_qinghaiyao.ifp`)

`example/cvs_qinghaiyao.pwn` registers the second dance and exposes `/qhy [playerid]` (alias `/qinghaiyao`). The server calls the stock `PED/IDLE_HBHB` animation, which the plugin client redirects to `cvs_qinghaiyao.ifp`; clients without `vehskin.asi` see the stock animation.

1. Copy `models/cvs_qinghaiyao.ifp` to the server's `models/` folder.
2. Compile `example/cvs_qinghaiyao.pwn` (with `cvs.inc` and `a_samp.inc` on the include path) and place `cvs_qinghaiyao.amx` in `filterscripts/`.
3. Add `cvs_qinghaiyao` to the `filterscripts` line in `server.cfg`.

The example IFP contains one ANP3 animation, `"QinghaiYao"` (29 SA HAnim objects, 1050 frames at 30 fps, root type `ROOT`). It was retargeted from the 1050-frame GTA V/Online `qhy` clip by 老宅 (<https://mod.3dmgame.com/mod/207108>; the 3DM page says “禁止倒卖！国人自己游玩即可”, so keep the credit and do not sell it). `models/cvs_qinghaiyao_SOURCE.txt` records the source and retarget details.

Retarget notes for this conversion:

- The SA skeleton hierarchy came from `male01.dff`: **clavicles are children of `Neck`**, not `Spine1` (a wrong parent here rotates the whole arm chain and pushes hands behind the body).
- Torso/legs use the `IDLE_stance` world orientations as the neutral reference; arms use a shortest-arc **direction** retarget because GTA V's rest pose is a T-pose while SA's idle has arms down.
- The source leans forward heavily (up to ~44°) and squats deeply. Final pass slerps spine/neck/head 45% and the leg chain 35% back toward `IDLE_stance`, and keeps the idle root height (GTA V's downward root drift is dropped), so the ped stays upright and about 96% of its idle height.
- The stock trigger is `PED/IDLE_HBHB`. Both `CVS_DANCE_*` and `CVS_QHY_*` constants plus `CVS_AddDanceAnim()` / `CVS_AddQinghaiyaoAnim()` helpers are in `example/cvs.inc`.
- `/qhy` has no permission check either; add an admin check for public servers.

#### More example dances: breakdance, See Tinh, Levan Polkka

`example/cvs_more_dances.pwn` registers the remaining three dances and exposes:

| Command | Alias | Dance | IFP | Stock trigger (fallback) |
|---|---|---|---|---|
| `/bhr [playerid]` | `/breakdance` | 霹雳舞 breakdance | `models/cvs_breakdance.ifp` | `PED/car_hookertalk` |
| `/seetinh [playerid]` | `/shaonv` | 少女舞 See Tinh | `models/cvs_seetinh.ifp` | `PED/IDLE_taxi` |
| `/polkka [playerid]` | `/cong` | 甩葱舞 Ievan Polkka | `models/cvs_polkka.ifp` | `PED/gum_eat` |

Install:

1. Copy `cvs_breakdance.ifp`, `cvs_seetinh.ifp` and `cvs_polkka.ifp` to the server's `models/` folder.
2. Compile `example/cvs_more_dances.pwn` and place `cvs_more_dances.amx` in `filterscripts/`.
3. Add `cvs_more_dances` to the `filterscripts` line in `server.cfg`.
4. Restart the server with the updated CVS plugin (clients need `vehskin.asi`; no client change was needed for these clips).

The three example IFPs are already native SA ANP3 clips; only object names were normalized to the SA ped skeleton names (e.g. `Spine 1` → `Spine`, `Normal` → `Root`). Rotations, key times, frame types and root translation are preserved. Each contains one animation:

- **Breakdance** — extracted from `1601731120_ped(1).zip` → `ped.ifp`, clip `WEAPON_crouch` (37.43 s, 22 bones, 1124 root keys / 1150 child keys). The source readme credits PC: maicol818 gamerpro, Android: Bardash_Yankee. The other altered clips in that `ped.ifp` (KO/KD/FALL/BIKE/CAR rollouts) were not imported. Root travel is kept; the dancer moves around as in the source. See `models/cvs_breakdance_SOURCE.txt`.
- **See Tinh ("少女舞")** — extracted from `1682675091_Dance_See_Tinh_J16D(1).zip` → `gta3.img/dancest.ifp`, clip `DANCE_SeeTinh` (30.23 s, 24 bones). Author J16D; original video <https://youtu.be/76ZjSzyARLU>. Only the IFP is used; the original CLEO script and `SeeTinh.mp3` are not bundled. See `models/cvs_seetinh_SOURCE.txt`.
- **Levan Polkka ("甩葱舞")** — extracted from `1685475360_A74_Levan_Polkka(1).rar` → `goggles.ifp`, clip `A74_Levan_Polkka` (151.30 s, 27 bones, 4540 keys). Pack `A74_Anims_Cleo` (A74), original cheat `POLKK`; only the animation is used — no MP3, CLEO script or goggles/leek prop model is included. It is long, so the command plays it with `loop=1`; the other clips `A74_WORLDISMINE` and `goggles_put_on` were not imported. See `models/cvs_polkka_SOURCE.txt`.

`CVS_BHR_*` / `CVS_SEETINH_*` / `CVS_POLKKA_*` constants and `CVS_AddBreakdanceAnim()` / `CVS_AddSeeTinhAnim()` / `CVS_AddPolkkaAnim()` helpers are in `example/cvs.inc`. None of these commands has a permission check; add an admin/RCON check for public use.

### Download progress overlay and login flow

When a player connects, the client renders a modern ImGui-style download table overlay directly in-game (showing `TYPE`, `FILE`, `PROGRESS` `0%`–`100%`, download speed in `KB/s`, and an overall progress bar). `DIALOG_STYLE_TABLIST_HEADERS` is no longer shown.

To ensure the overlay only appears on `OnPlayerConnect` (not during the SA-MP loading screen) and that model downloads finish before your login/account system runs:

```pawn
public OnPlayerConnect(playerid)
{
    if (IsPlayerNPC(playerid)) return 1;

    // Gate login/server systems until model download or cache check finishes
    CVS_StartPlayerDownload(playerid);
    TogglePlayerSpectating(playerid, true);
    return 1;
}

public OnPlayerDisconnect(playerid, reason)
{
    CVS_ClearPlayerDownload(playerid);
    return 1;
}

forward OnPlayerCVSDownloadFinish(playerid);
public OnPlayerCVSDownloadFinish(playerid)
{
    // Start your account check / login dialog here
    return 1;
}
```

`CVS_StartPlayerDownload(playerid)` records the player's initial connection name (so `CVS_ClearPlayerDownload(playerid)` still cleans it up properly even if your login system renames the player to a roleplay character name). If all models are already cached on the client, the download table is skipped and `OnPlayerCVSDownloadFinish(playerid)` fires immediately.

Players can press **`F3`** at any time in-game (handled directly by `vehskin.asi` across all SA-MP versions, no Pawn script required) to toggle the interactive **Custom Models** panel showing each model's ID, file name, base ID, size, and `READY` status. While open, the cursor is unlocked so you can scroll with the mouse wheel (or `Up`/`Down`) and close via the top-right **`X`** button or by pressing **`F3`** again.

### Example gamemode

`example/example.pwn` registers sample models, loads any `models/<id>/model.ini` folders, integrates `CVS_StartPlayerDownload` / `CVS_ClearPlayerDownload` / `OnPlayerCVSDownloadFinish`, and provides test commands:

| Command / Key | Result |
| --- | --- |
| `/vehmodel 411` | Spawns a standard Infernus with its original model |
| `/vehmodel 20001` | Spawns the custom model 20001, using Infernus (411) as its base |
| `F3` | Opens or closes the interactive Custom Models panel |

Compile it with `pawno` after placing `zcmd.inc` and `cvs.inc` in `pawno/include/`.

## API reference

| Function | Description |
| --- | --- |
| `CVS_AddModel(customid, baseid, const dff[], const txd[])` | Registers a custom model. Returns 1 on success and 0 on failure. Call before `CVS_Start` |
| `CVS_AddWeaponModel(customid, weaponid, const dff[], const txd[])` | Registers a custom weapon model for a SA-MP weapon ID (1-46, excluding 19-21). Returns 1 on success and 0 on failure. One custom model per base weapon |
| `CVS_SetModelAnim(customid, const ifp[])` | Attaches an `.ifp` animation file from `models/` to a registered model. Returns 1 on success and 0 on failure |
| `CVS_AddPlayerAnim(const ifp[], const group[], const anim[])` | Registers a standalone player animation IFP mapped onto a stock `ApplyAnimation` group/name (for example `PED` / `TAP_HAND`). Returns the animation id (1+) on success and 0 on failure. Call before players connect |
| `CVS_LoadModels()` | Registers every `models/<id>/model.ini` folder (vehicle and weapon models). Returns the number of models loaded. Call before `CVS_Start` |
| `CVS_Start()` | Starts the HTTP file server on the game port and the position/completion sync timer |
| `CVS_StartPlayerDownload(playerid)` | Signals the client to begin checking/downloading models on `OnPlayerConnect` (call at the top of `OnPlayerConnect` before login) |
| `CVS_ClearPlayerDownload(playerid)` | Clears the player's download/connection state on `OnPlayerDisconnect` |
| `CVS_ShowModelsPanel(playerid)` | Toggles the client-side Custom Models overlay panel for a player (also available via `F3` directly in `vehskin.asi`) |
| `CVS_GetDownloadDialog(const playerName[], caption[], capLen, body[], bodyLen)` | Polls a player's download state (`0` = idle, `1` = downloading, `2` = just finished). Called by `cvs.inc` |
| `CVS_ModelCount()` | Returns the total number of registered custom models (vehicles + weapons) |
| `CVS_WeaponModelCount()` | Returns the number of registered custom weapon models |
| `CVS_GetBase(customid)` | Returns the base vehicle ID of a custom vehicle model, or 0 if it is not registered |
| `CVS_GetWeaponBase(customid)` | Returns the base SA-MP weapon ID of a custom weapon model, or 0 if it is not a registered weapon model |
| `CVS_GetWeaponModel(weaponid)` | Returns the custom model ID registered for a base SA-MP weapon ID, or 0 if none |
| `CVS_CreateVehicle(customid, x, y, z, angle, color1, color2, respawn_delay)` | Creates a vehicle with the custom model. Returns `INVALID_VEHICLE_ID` on failure |
| `CVS_DestroyVehicle(vehicleid)` | Destroys a vehicle and clears its custom model |
| `CVS_GetVehicleModel(vehicleid)` | Returns the custom model ID of a vehicle, or 0 for a standard vehicle |
| `CVS_GivePlayerWeapon(playerid, customid, ammo)` | Stock helper: resolves a custom weapon ID to its base SA-MP weapon ID and calls `GivePlayerWeapon` |

| Callback | Description |
| --- | --- |
| `OnPlayerCVSDownloadFinish(playerid)` | Called when a player's model download or cache verification has finished |

Lower-level natives (`CVS_Init`, `CVS_SetVehicle`, `CVS_UpdateVehicle`, `CVS_ClearVehicle`, `CVS_BeginDownload`, `CVS_EndDownload`, `CVS_ToggleModelsPanel`) are used internally by `cvs.inc` and rarely need to be called directly.

## Limits and assumptions

| Item | Value |
| --- | --- |
| Custom model ID range | 20001 to 30000 |
| Base vehicle ID range | 400 to 611 |
| Base weapon ID range | 1 to 46, excluding unused 19 to 21 (43 model-backed weapons; 0/unarmed has no model) |
| Vehicle ID range handled by the plugin | 1 to 2000 |
| Animation file format | GTA: San Andreas `ANP3` `.ifp` (bike rider animations via `CVS_SetModelAnim`, or standalone player actions via `CVS_AddPlayerAnim`) |
| File names | Plain names without paths, unique across all models |
| Weapon model registration | At most one custom model per base weapon ID; weapon model replacement is client-local and applies to all weapons of that base ID on plugin clients |
| Supported platform | Server: Windows and Linux (beta). Client: Windows |
| Supported SA-MP version | All SA-MP versions |

A registration is rejected, and a message is written to the server log, when the ID or base is out of range, when an ID is already registered, or when the `.dff` or `.txd` is missing from `models/`. Custom vehicles keep the handling and physics of their base vehicle: only the appearance changes.

> **Notes on vehicle matching & HTTP hardening:**
> - Model files are hashed once on registration and streamed from disk in 64 KB chunks via a bounded worker pool (with per-IP concurrency limits and graceful thread join on unload) so large model packs do not exhaust 32-bit server memory.
> - `/vehicles` and `/progress` only accept players currently registered via `CVS_StartPlayerDownload` / `CVS_BeginDownload`. On open.mp, `/vehicles` is further filtered by the player's `VirtualWorld`, `Interior`, and stream radius.
> - Because `vehskin.asi` avoids `samp.dll` version offsets to remain compatible across all SA-MP / open.mp clients, it matches vehicles by base model ID and proximity. Avoid spawning a stock vehicle and a custom vehicle sharing the exact same `VisualBase` right next to each other in the same Virtual World if you want to prevent rare proximity mismatches.

## Troubleshooting

| Symptom | Likely cause and fix |
| --- | --- |
| Custom vehicle appears as the base model | The client plugin is not loaded. Check that `vehskin.asi` is in the GTA folder and that an ASI loader is installed |
| First spawn briefly shows the stock model | Make sure the current `vehskin.asi` is installed. On-demand binding hides the stock model until the custom model is ready, so normally no stock frame appears. Preloading is opt-in (`enable_preload.txt`) and off by default to avoid join-time crashes; the first spawn may hitch while a large model loads on demand. Check `vehskin.log` for `AddHook`, `HidePending` and `Apply model` lines when reporting |
| Game crashes while joining/loading | Update to the current `vehskin.asi`. Older builds could crash inside GTA's `CPed::ProcessEntityCollision` from stale cached models or the optional full preload. Current builds CRC-verify every cached file, atomically replace bad files, and disable preloading by default. If it still crashes, send `vehskin.log` and `cvs_crash.log`; also test with other vehicle/PreRender mods disabled |
| Download overlay appears during the loading screen, or login dialog never appears | Ensure `CVS_StartPlayerDownload(playerid)` is called at the top of `OnPlayerConnect`, `CVS_ClearPlayerDownload(playerid)` is called in `OnPlayerDisconnect`, and your login query starts in `OnPlayerCVSDownloadFinish(playerid)` |
| `Model ... skipped, file not found in models/` in the server log | The `.dff` or `.txd` is missing, or the folder is not next to the server executable |
| Custom animations do not play | The `.ifp` is not in `ANP3` format, or its animation names do not match the standard bike animations. Check `vehskin.log` for `ifp ... invalid or not ANP3` |
| `Anim ... skipped, file not found in models/` in the server log | The `.ifp` passed to `CVS_SetModelAnim` is missing from `models/` |
| `/dance` or `/qhy` does nothing and players stay in their normal idle pose | This is what happens when `DANCING/dance_loop` is used on SA-MP 0.3.DL-R1: the `dancing` block has no loaded association group. Use the example `PED/TAP_HAND` (`CVS_DANCE_GROUP` / `CVS_DANCE_ANIM`) or `PED/IDLE_HBHB` (`CVS_QHY_GROUP` / `CVS_QHY_ANIM`) triggers instead, and confirm `CVS_AddPlayerAnim` returned an id in the server log |
| Custom dance does not appear even though the player performs the fallback animation | Check `vehskin.log` for `PlayerAnim(1): loaded ... redirect active`. If the line is missing, ensure the `.ifp` was downloaded (manifest `A|...` entry), the updated server plugin is loaded, and the client is the new `vehskin.asi`. Non-plugin clients intentionally keep showing the stock trigger animation (`TAP_HAND`, `IDLE_HBHB`, `car_hookertalk`, `IDLE_taxi` or `gum_eat`). Check the registration id and IFP size in the server log (Maniac 1 / Qinghai Yao 2 / breakdance 3 / See Tinh 4 / Polkka 5 in a full five-dance install) |
| `Model ... skipped, file not found in models/<id>` in the server log | The `.dff` or `.txd` named in `model.ini` is not in that model's folder (check exact casing on Linux) |
| `CVS_LoadModels` returns 0 | Folders must be named with the custom ID (20001 to 30000) and contain a valid `model.ini` |
| Wrong file shown for a model | Two models use the same file name. Give every `.dff`, `.txd` and `.ifp` a unique name |
| Models never download | TCP is blocked on the game port. Open the port for TCP in the firewall and any hosting panel |
| Linker error about `winhttp`, `gdiplus`, or `pthread` | Wrong toolchain or missing runtime. Use an i686 target with the MinGW-w64 runtime (`-lwinhttp -ld3d9 -lgdi32 -lgdiplus`), as described under Building |
| `$'\r': command not found` when running `build-windows.sh` or `build-linux.sh` | Git converted the line endings to CRLF. Run `dos2unix build-windows.sh build-linux.sh`, or re-clone after running `git config --global core.autocrlf false`. The included `.gitattributes` prevents this for new clones |
| `error: 'zig' not found in PATH` when running `build-linux.sh` | Zig is not installed or not in `PATH`. Install it from <https://ziglang.org/download/>, or point the script at it with `ZIG=/path/to/zig ./build-linux.sh` |
| `cvs.so` fails to load with a `GLIBC_x.y not found` error | The plugin was linked against a newer glibc than the server has. Lower the minimum with `TARGET=x86-linux-gnu.2.17 ./build-linux.sh` (or an older version) and rebuild |
| `cvs.so` fails to load with `wrong ELF class` or `cannot open shared object file` | The plugin is not 32-bit, or the path in `server.cfg` is wrong. Check it with `file dist/cvs.so` and make sure `plugins cvs.so` matches the file name |
| Plugin fails to load on the server | The server and the DLL must both be 32-bit. Check that `plugins cvs` is present in `server.cfg` and that the plugin was built with `--kill-at` |

The client writes a diagnostic log to `Documents\GTA San Andreas User Files\SAMP\cvs_cache\vehskin.log`. It also writes `cvs_crash.log` in the same server cache folder, now including the faulting module + RVA, the last model-load stage and the model/base being processed. Include both files when reporting a problem.

## Reporting issues

If you hit an error, please open an issue at <https://github.com/Mrdragonlon/Custom-Vehicle-Samp/issues> and include:

- What you were doing (building, installing the server, connecting as a client) and what you expected to happen.
- The full error output, copied as text rather than described.
- For build errors: the exact command you ran and the output of `clang++ --version` (Windows) or `zig version` (Linux).
- For runtime errors: the relevant lines of the server log and the client log (`vehskin.log`, see above).
- Your SA-MP version and your operating system.

## Acknowledgements

The `server/sdk/` folder contains the SA-MP plugin SDK, copyright SA-MP Team, and the Pawn abstract machine headers it depends on. These files remain under their original terms.

The `models/cvs_dance.ifp` example ("Maniac") comes from **Dance Loader by J16D** (<https://github.com/jayd00/GTA-SA-Dance-Loader-CLEO-Redux>, also present in the user's `Desktop\动作\modloader\Dance Loader by J16D` folder), author J16D. That project is released for the GTA San Andreas modding community with proper credits. See `models/cvs_dance_SOURCE.txt` for details.

The `models/cvs_qinghaiyao.ifp` example is retargeted for SA from the free GTA V/Online **青海摇 1050帧动作** YCD by **老宅** (<https://mod.3dmgame.com/mod/207108>). The author asks that it not be resold and is for Chinese players' own use; keep the credit and do not sell it. See `models/cvs_qinghaiyao_SOURCE.txt` for the source, retarget approach and the reference video used only for visual QA.

The breakdance animation in `models/cvs_breakdance.ifp` comes from the bundle `1601731120_ped(1).zip` (`ped.ifp`, clip `WEAPON_crouch`); its `Readme.txt` credits PC: **maicol818 gamerpro**, Android: **Bardash_Yankee**. Only the main breakdance clip was extracted. See `models/cvs_breakdance_SOURCE.txt`.

The See Tinh ("少女舞") animation in `models/cvs_seetinh.ifp` is by **J16D** (`Dance_See_Tinh_J16D`, clip `DANCE_SeeTinh`; <https://youtu.be/76ZjSzyARLU>, <https://sites.google.com/view/j16d>). Only the IFP clip is used; the original CLEO script and music are not. See `models/cvs_seetinh_SOURCE.txt`.

The Levan Polkka ("甩葱舞") animation in `models/cvs_polkka.ifp` is from the `A74_Anims_Cleo` pack by **A74** (`A74_Levan_Polkka`; Discord <https://discord.gg/xby3nc6QhN>). Only the IFP clip is used; the original music, CLEO script and prop assets are not. See `models/cvs_polkka_SOURCE.txt`.

## Credits

- **Original CVS author / 原 CVS 作者**：derrick0930 — [原项目源码](https://github.com/derrick0930/Custom-Vehicle-Samp)（[GitHub 主页](https://github.com/derrick0930)）
- **Maintainer / 国内接手维护**：Mrdragonlon — [项目仓库](https://github.com/Mrdragonlon/Custom-Vehicle-Samp)（[GitHub 主页](https://github.com/Mrdragonlon)）
- **Co-creator / 共同创作者**：a2664955622 — [GitHub 主页](https://github.com/a2664955622)

本项目为原 CVS 项目的国内接手维护版，保留原作者署名及原源码链接。 / This is a community continuation of CVS; original author credit and source link are retained.
