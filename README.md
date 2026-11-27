# VivaSevillaEHMANO: VIctory on a GTX 1660

A fork of [Belobug/VIctory-Belobug-AMD](https://github.com/Belobug/VIctory-Belobug-AMD), one of the
forks of [VIctory](https://github.com/Marvisak/VIctory), a compatibility layer that runs an Xbox
Series title natively on Windows from files the user supplies. The forks before it aim at an
RX 7900 XTX and an RX 9070 XT; this one is being fitted to one small PC:

| | |
|---|---|
| Graphics card | NVIDIA GeForce GTX 1660, 6 GB |
| Processor | Intel Core i3-8350K, 4 cores and 4 threads |
| Memory | 24 GB |
| System | Windows 11 |

**The goal: 13 fps in the world on that PC.**

**This repository contains no game files, code or assets.** You need your own copy of the game. It
is not affiliated with or endorsed by the game's developer or publisher.

## Where it stands on that PC (2026-11-27)

- It builds and binds the title with no import missing, and the first screens (1 to 11 draws a
  frame) run at 30 fps.
- With `VICTORY_CARD_AWAKE=1`, which `scripts\play.ps1` sets, the driver took the device away
  (`0x887A0006`, `nvlddmkm` event 153 in the system log) in three runs out of three, after 3 to
  14 minutes, each time with none of the layer's lists on the card. Without it
  (`scripts\play-min.ps1`) the one run so far stayed up for 63 minutes, 59 of them at the first
  screens and the last 3 in the world, until it was closed by hand. One run is not a proof.
- In the world that run drew 0.8 to 2.2 fps (450 to 1,300 ms a frame, 300 to 4,400 draws) with
  nothing made ahead of it: shaders were translated and pipelines made while it ran, 40 to 200
  pipelines waited to be made at any time, and 80 to 1,600 draws a frame were dropped for want
  of one.
- With every shader translated ahead (`victory shaders`: 25,694, and 195 unused ones that do
  not translate) a second run drew 0.5 to 3.8 fps in the world over four and a half minutes:
  1.5 for the most part, 2 to 3.8 while no pipeline was being made. The translator refused two
  compute shaders in that run ("a lane mask exchanged where not every lane runs") and their
  draws were dropped.
- That run wrote its pipelines down (`VICTORY_PIPELINE_BOOK=1`, which `scripts\play-min.ps1`
  sets): 83,582 known, 2,133 drawn with. `victory warm --used` made those in 12 minutes (8 have
  no host pipeline).
- With those made ahead a third run, 18 minutes in the world, drew 2.7 fps for the most part and
  10 at most: 5 to 6 in scenes of 1,000 to 1,900 draws, where the card was 80 to 86% busy, and
  2.5 to 2.8 in scenes of about 5,000, where it was under half busy and stood idle 200 ms a
  frame, so that the four CPU threads set the pace there. About 300 draws a frame were dropped
  with no pipeline being made.
- At the end of that run the card's own memory was full (4.8 of 5.0 GB) with 5.6 GB more in the
  PC's. `scripts\play-min.ps1` now caps streamed textures at 256 px and leaves the layer's own
  rule for the copies of textures in place of a fixed 2500 MB, and `scripts\low-detail.ps1`
  lowers the title's own detail settings.
- A fourth run with both, five minutes in the world: 2.8 to 3.0 fps in scenes of about 5,950
  draws (the card 58 to 64% busy), 6.4 in one of 3,300. The card's own memory was as full
  (4.7 of 5.0 GB) and 5.1 GB were still in the PC's: half a gigabyte less. The title kept the
  lowered settings file, but the draws did not go down with it.
- A lower internal resolution did not help: with 1280x720 output and the title's own upscaler
  (`-Output 1280x720 -Upscaler 6`) the card was 37 to 42% busy instead of 58 to 64%, and scenes
  of about 4,400 draws still went at 2.6 to 2.9 fps over half an hour, with skin drawn black.
  So the CPU sets the pace in the world on this PC, not the card, and that setting is not kept.
- `scripts\play-min.ps1` sets no frame limit now (`VICTORY_FRAME_INTERVAL_MS=0`): the first
  screens go at 60 a second with `-Safe`'s ways and at several hundred with `-Fast`.
- `-Fast` (the title's list calls translated by threads of the layer's own, four here) changes
  nothing on four CPU threads: 2.7 fps in scenes of about 5,000 draws with no pipeline being
  made, against 2.8 without it, and the PC answers to nothing else meanwhile.
- The release build (thin LTO, no diagnostics, warnings only) draws the first screens at over
  1,100 a second, and the world as before: `scripts\play-min.ps1` runs it when it is built.
- Where the time goes, measured thread by thread in the world: in scenes of 5,000 draws and
  more, at 2 fps, the process keeps 1.9 of the 4 CPU threads busy and no thread of its own more
  than a quarter of one, with the card 40 to 60% busy. Neither is what a frame waits for.
- The PC's memory is nearly all in use there: 16.5 to 17.5 GB are the process's own and 1.2 to
  1.6 GB of 24 are free. Standing still nothing is paged; moving, thousands of pages a second.
- The renderer patches: constants, descriptors, guard and journal together end the title in its
  own code (a read of nothing mapped, +0x2a8b830) six minutes in, at the first screens.
  constants alone ran 46 minutes in the world: scenes of 4,000 to 5,000 draws took 321 ms a
  frame instead of 405, still 3 fps. `scripts\play-min.ps1` sets it by default.
- The 256 px cap on textures and `scripts\low-detail.ps1` are not used any more: neither gave a
  frame, and with them faces were seen with textures stretched over them.
- Indoors, without ray tracing, the air of a room is a brown veil with faces black against it.
  With the air bounded (`VICTORY_AMBIENT_AIR=2`) the veil goes and the walls are left dark and
  red, which is worse. `scripts\play-min.ps1` now puts the same light everywhere instead
  (`VICTORY_AMBIENT=constant:0.3`); how that looks has not been said yet.
- A DualShock 4 is read as a pad of its own (`crates\victory-hle\src\modules\gameinput.rs`):
  XInput does not know it, and the title was left with the keyboard. Its reports convert as
  the test says, and the pad on this PC, over USB, opens and sends the report the reader
  expects. It has not been seen to drive the title yet: the one run with it stayed at the first
  screens. No rumble, no light bar, and no DualSense.

## What is left to try

1. Which of descriptors, guard and journal ends the title: one at a time beside constants, ten
   minutes at the first screens each.
2. `-Port constants,cbv`: it takes the copies of the title's constant buffers away, and
   changes what the shaders are translated to, so `victory shaders` and `victory warm --used`
   may have to be run again with `VICTORY_PORT_CBV=1` set.
3. What a frame waits for in the world, since it is neither the CPU nor the card.
4. The PC's memory: with 24 GB there is nothing to spare for the title, the layer and the 5 GB
   of the card's memory that live in it.
5. The draws dropped with no pipeline being made, about 250 to 300 a frame: theirs have no host
   pipeline on this card, and the translator refuses two compute shaders.
6. On a CPU with twelve threads or more: `scripts\play-min.ps1 -Fast`.
- An output smaller than 1920x1080 on the Series S profile ends the title (see
  `scripts\play-min.ps1`).

## How to run it on a PC like that

```powershell
git clone https://github.com/filzstiftlp/VivaSevillaEHMANO
cd VivaSevillaEHMANO
copy victory.example.toml victory.toml      # then set game_dir, outside this folder
cargo build --locked --profile diag -p victory --features diagnostics
target\diag\victory.exe shaders <game folder>\shaders.rpf   # once: every shader translated ahead
scripts\play-min.ps1                        # play, then close the title
scripts\low-detail.ps1                      # once, after a first run: the title's own detail, lowered
target\diag\victory.exe warm --used         # after each run: the pipelines it drew with, made ahead
```

`scripts\play-min.ps1` is `scripts\play.ps1 -Safe` with the title's Series S profile and smaller
textures, and without what was added for an RX 7900 XTX alone; what it sets, and why, is at its
top. Windows 11's Smart App Control refuses to run what `cargo` builds (`os error 4551`), so the
build needs it off.

Everything below is the fork this one starts from, as its authors wrote it.

---

# VIctory on an RX 7900 XTX

A fork of [VIctory](https://github.com/Marvisak/VIctory), a compatibility layer
that runs an Xbox Series title natively on Windows from files the user supplies.

## The goal

**A stable 30 fps or more without ray tracing, then as high a frame rate and as
low frame times as the PC allows**, on an AMD RX 7900 XTX first and on PCs with
32 GB (later 16 GB) of RAM.

The way there is **porting, not emulating**: patching the title's renderer so it
behaves the way a PC renderer does, rather than having the layer watch and copy
the console's shared memory every frame. Shaders are translated ahead of time
into a versioned store that is kept between builds. Ray tracing stays optional
and off by default. The picture comes after the frame rate: texture pop-in and
lighting that is too bright or too dark when walking indoors are next in line.

**This repository contains no game files, code or assets.** You need your own
copy of the game. It is not affiliated with or endorsed by the game's developer
or publisher.

## Where it stands (2026-11-26)

Tested on one machine only: Windows 11, Intel i9-12900K, 64 GB RAM, Radeon
RX 7900 XTX, ray tracing off.

| | |
|---|---|
| City street, Series S profile, renderer patches 1, 2, 5, 6 and 7 on | about 45 ms a frame (about 22 fps, 44.9 ms in run merge-5) |
| Same, patches 1, 2, 5 and 6 | 45.6 ms, p95 47 ms |
| Same, patches 1, 2 and 5 | 47.3 ms (about 21 fps), p95 49 ms |
| Series X profile, patches 1+2 | about 53 ms (about 19 fps) |
| Same scene before the patches | 57-75 ms (13-17 fps) |
| Shaders the title uses that translate | all of them (25,790 of 25,985; the rest are unused geometry shaders) |
| Memory | about 30 GB of private memory, 10.5 GB of VRAM: **64 GB of RAM recommended** for now |

It started at 280 ms a frame in the same scenes three days earlier. What sets
the frame now is the one thread that submits the title's work to the card
(about 40 ms); the card itself needs about 36 ms and now waits about 7 ms a frame with nothing queued.

### Renderer patches (off by default while they are tested)

| Switch | What it does |
|---|---|
| `VICTORY_PORT_CONSTANTS=1` | The title's 174 MB constants heap is read by the card where the title writes it: no uploads, no fills |
| `VICTORY_PORT_DESCRIPTORS=1` | The title's descriptor-table stores are patched (byte-checked) to report the slots they write, instead of a scan of ~600,000 slots a frame |
| `VICTORY_PORT_CBV=1` | Translated shaders read constant buffers in place as raw bytes (~22,000 fills a frame to none; -4.7 ms) |
| `VICTORY_PORT_GUARD=1` | The write guards' lock is shared by faults and refreshes, with a claim per 64 KiB block; the submission's planning runs beside it (title threads' waits 29 ms to ~2 ms a frame; -2 ms) |
| `VICTORY_PORT_JOURNAL=1` | The heaps' records are asked for at the title's submit, and the journal's notes are split into 64 parts with locks of their own (the submit thread's waits ~5 ms + 1 ms to ~0.3 ms; -1 to -3 ms) |

### Other switches

| Switch | What it does |
|---|---|
| `--console series-s` | The Series S profile: 1080p output, about 5 ms faster, a softer picture |
| `VICTORY_OUTPUT=1920x1080` | The title renders to that output size itself (Series X profile; about 16 ms less card time) |
| `VICTORY_FRAME_INTERVAL_MS=16.667` | Lets the title go above 30 fps (menus and videos reach 60; the game's clock stays right) |
| `VICTORY_AMBIENT_SETTLE` | How fast light settles after walking indoors (on by default, `250,3`; `0` turns it off) |
| `VICTORY_TEXTURE_STORE=1` | Converted textures kept between runs (about 8 ms a frame for now: off) |

What is known to be wrong:

- Trees, signs and far objects flicker in the distance in some places.
- Lighting is too bright or too dark after walking indoors, until the title has
  run for a while; rooms with little direct light are too dark without `-RayTracing`.
- Textures of what just came into view appear late while the title streams.
- The first run of a new build stutters while the driver makes pipelines
  (`victory warm` makes them ahead).
- Recording a frame in the world makes the title's own watchdog end it.

## How to run it

You need Windows 10/11 x64, a CPU with AVX2, a Direct3D 12 GPU with shader
model 6.6 and mesh shaders, Rust (the toolchain is pinned), the MSVC build
tools, and your own dump of the title.

```powershell
git clone https://github.com/avatarmanz/VIctory-7900XTX
cd VIctory-7900XTX
copy victory.example.toml victory.toml      # then set your paths, outside this folder
cargo build --locked --profile diag -p victory --features diagnostics
scripts\play.ps1 -Exe <path of your copy's executable>
```

`scripts\play.ps1 -Safe` leaves out the newest, faster ways; try it first when
something is wrong. `-RayTracing` turns the title's ray-traced indirect light on.

For PC FSR 4.1.2, set `[paths].fidelityfx_dir` in `victory.toml` or
`VICTORY_FIDELITYFX_DIR` to the folder containing AMD's signed
`amd_fidelityfx_upscaler_dx12.dll`. Use the DirectX 12 upscaler in
`Kits/FidelityFX/signedbin`. [AMD FSR SDK 2.4.0](https://github.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/tree/v2.4.0/Kits/FidelityFX/signedbin)

`scripts\play.ps1 -Exe <path> -Fsr4K quality` selects 2560×1440 input for
the retail 1.0.2.1 Series X 4K SDR profile. `balanced` selects 2258×1270
and `performance` selects 1920×1080. All three output 3840×2160. With
`victory run` directly, set `VICTORY_FSR_4K` to the preset name.
The log reports the provider at context creation and the actual input and
output sizes at the first successful temporal dispatch. The title profile
and PC FidelityFX bridge were ported from [DexNom/VIctory](https://github.com/DexNom/VIctory/commit/ab34a8b21477c94da2a6cf07249138e8bc84602e).

On a hybrid-graphics PC, the runtime and offline pipeline checks prefer a
high-performance adapter with Shader Model 6.6. The runtime logs its adapter
name, PCI vendor and device IDs, and dedicated VRAM. Set
`VICTORY_D3D12_ADAPTER` to a zero-based DXGI index or part of the adapter's
name to select it explicitly. With the launcher, pass
`-More @{VICTORY_D3D12_ADAPTER='NVIDIA'}`.

Before the first run, ahead of time (both can be stopped and go on later):

```powershell
target\diag\victory.exe shaders <the shader archives>   # every shader translated, minutes
target\diag\victory.exe warm --used                     # pipelines earlier runs drew with, for a new driver or build
```

Commands, debugging switches and upstream's own description:
[docs/README-fxceless.md](docs/README-fxceless.md). Every `VICTORY_...` switch is
described in a comment where it is read.

## What is different here

In short; the reasons and the measurements are in [docs/findings.md](docs/findings.md).

- **List calls are written down, not carried out, on the title's threads**
  (`VICTORY_THIN`): eight threads of ours translate them.
- **Submissions are prepared by a thread of ours and joined**
  (`VICTORY_ASYNC_SUBMIT`, `VICTORY_JOIN_PARTS`), with what can be spread over
  threads spread: refreshes, compares (AVX2), descriptor records, landings.
- **What shaders wrote comes back beside the write guards**, by the dwords that
  changed, on a thread of its own (`VICTORY_RELAY`, `VICTORY_LAND`).
- **Buffer fills that need bytes still on the card are done on the card**
  (`VICTORY_CARD_STEPS`) instead of waiting for it.
- **The title's writes are caught more cheaply**: one view opened at a fault,
  blocks that rest, places in the title's code that look before they write.
- **Textures go up on a copy queue of their own** and a slot shows one only after
  its upload ran, which also ended a device loss that came every 15 minutes or so.
- **Boats float**: textures that shaders write and the title's CPU reads go back
  to title memory (from fxceless and Geckomacabre, on by default here).
- **Frame record and replay** with per-pass times and shader variants compared
  turn by turn ([docs/replay.md](docs/replay.md)).

## Credits

This is a tree of other people's work with more on top. The history is kept, and
commits taken from elsewhere name the commit and its author.

- **[VIctory](https://github.com/Marvisak/VIctory)** by Marvisak and its
  contributors: the loader, the runtime services, the Direct3D 12 back end and
  the shader recompiler.
- **[fxceless/victory-fork](https://github.com/fxceless/victory-fork)**: the fork
  this one started from, and the people whose pull requests it carries.
- **[DexNom/VIctory](https://github.com/DexNom/VIctory)**: ray tracing fixes,
  cube gradients, sparse textures.
- **[Belobug/VIctory-Belobug-AMD](https://github.com/Belobug/VIctory-Belobug-AMD)**:
  the ambient light idea, pipeline workers, and work by romainhedouin.
- **[FQY55kai/ZJOU-VICTORY](https://github.com/FQY55kai/ZJOU-VICTORY)**.
- **[myokex/victory-amd](https://github.com/myokex/victory-amd)**: the guard over
  every view of a page (with Spexivus, joroyt and tightfall), and Joshua Odom's
  reads into title memory.
- **Geckomacabre** and **cxy0072019-sketch**: the texture read-back.
- **[XCL](https://github.com/ivall/xcl)** (GPL-2.0-only) was read for how the same
  title behaves under another layer; no code of it is here.
- This fork's changes were made with [Claude Code](https://claude.com/claude-code).

## License

GPL-3.0-or-later, as VIctory. See [LICENSE](LICENSE); the one file that is not
covered is named in [docs/asset-policy.md](docs/asset-policy.md).
