# Launcher for a small PC: scripts\play.ps1 -Safe fitted to a 6 GB card, four CPU threads and 24 GB
# of memory (GeForce GTX 1660, Core i3-8350K). Run it from a normal window, not as administrator.
#   scripts\play-min.ps1               the executable in victory.toml's game_dir
#   scripts\play-min.ps1 -Exe <path>   another one
# It runs target\release\victory.exe when that is built (cargo build --locked --release -p victory)
# and logs warnings only then; else target\diag, with everything logged.
# What differs from play.ps1 -Safe:
#   --console series-s          the title's small profile: less memory, 1920x1080 output drawn at 1280x720
#   VICTORY_TEXTURE_MAX         streamed textures capped at 256 px a side (the layer's own default: 1024,
#                               and less only once the card's memory is nearly full)
#   no VICTORY_TEXTURE_BUDGET_MB  the layer's own rule stays: no more host copies of textures once
#                               nine tenths of the card's memory are in use. With a fixed 2500 MB
#                               a 6 GB card filled (4.8 of 5.0 GB) and 5.6 GB more went to the PC's
#   -Fast                       play.ps1's newer ways instead of -Safe's (VICTORY_THIN and the rest):
#                               they want CPU threads to spare, so not on four; try it on twelve or more.
#                               It starts as many translating threads as the CPU has, eight at most
#   VICTORY_FRAME_INTERVAL_MS=0 no frame limit: the title's own 30 a second goes (-FrameIntervalMs 33.333
#                               puts it back). Under 15 a second the title's own clock runs slow either way
#   -Port <names>               the renderer patches the README lists (VICTORY_PORT_CONSTANTS, _DESCRIPTORS,
#                               _CBV, _GUARD, _JOURNAL), off there while they are tested: constants by default
#   no VICTORY_CARD_AWAKE       it keeps an RX 7900 XTX's clocks up with a compute queue that never
#                               rests (crates\victory-gpu\src\host\awake.rs). On a GTX 1660 the
#                               driver took the device away (0x887A0006) after 3 to 14 minutes in
#                               three runs out of three with it, and not in 63 minutes without it
#   VICTORY_PIPELINE_BOOK=1     the pipelines a run creates are written down, for `victory warm --used`
#                               to make them between runs instead of while playing
# -Bare leaves out every switch of play.ps1 as well: the layer's own defaults, to find which switch
# a failure on this card comes with. Ray tracing and FSR 4K stay off.
param(
    [string]$Exe,
    # Empty: the Series S profile's own 1920x1080. A smaller output ends the title while it uses
    # FidelityFX, which Series S picks: its tables are for 1920x1080 only and it divides by zero
    # at +0x28f03e8 (crates\victory-loader\src\resolution.rs). With the title's own upscaler
    # (-Upscaler 6) 1280x720 runs, but skin is drawn black, and on four CPU threads the frame
    # rate in the world stays where it was: the card is not what sets it there.
    [ValidateSet('', '1280x720', '1664x936', '1920x1080')][string]$Output = '',
    # 0: the layer's own rule (1024 px a side, less once the card's memory is nearly full).
    # Otherwise the most a streamed texture's side may be. At 256 faces were seen with textures
    # stretched over them, and the frame rate was the same.
    [int]$TextureMax = 0,
    # 0: the layer's own rule (nine tenths of the card's memory). Otherwise a fixed limit, in MB.
    [int]$TextureBudgetMb = 0,
    [switch]$Fast,
    # The least a frame takes, in milliseconds: 0 for no limit, 33.333 for the title's own 30 a second.
    [double]$FrameIntervalMs = 0,
    # Renderer patches to turn on, by name. With constants, descriptors, guard and journal together
    # the title ended in its own code (a read of nothing mapped, +0x2a8b830) six minutes in, at the
    # first screens, on a GTX 1660. cbv changes what shaders are translated to, so the shaders and
    # the pipelines made ahead are made again for it.
    # constants alone ran 46 minutes in the world there, with scenes of 4,000 to 5,000 draws at
    # 321 ms a frame instead of 405: it is on by default. -Port @() for none.
    [ValidateSet('constants', 'descriptors', 'guard', 'journal', 'cbv')][string[]]$Port = @('constants'),
    # Without ray tracing the layer puts its own estimate of the light around in place of the
    # title's (VICTORY_AMBIENT: the share of it, 1 all; play.ps1 has 0.8), and can bound what the
    # air of a room scatters by a multiple of that light (VICTORY_AMBIENT_AIR; 0: as the title has
    # it, a brown veil indoors with faces black against it). Seen on a GTX 1660: with the air
    # bounded at 2 the veil goes and the walls of a room are left dark and red, which is worse.
    # -AmbientConstant puts the same light everywhere instead of the estimate
    # (VICTORY_AMBIENT=constant:<level>; the air is then as the title has it): 0.3 is a first try,
    # to be judged by eye, and 0 goes back to the estimate.
    [double]$Ambient = 1,
    [double]$AmbientAir = 0,
    [double]$AmbientConstant = 0.3,
    # Empty: the title's own choice. 6: its own upscaler. 7: FidelityFX.
    [ValidateSet('', '6', '7')][string]$Upscaler = '',
    [switch]$Bare,
    # Empty: target\release if it is built (thin LTO, no diagnostics: what to play with), else
    # target\diag (what the measurements of the forks before this one are of).
    [ValidateSet('', 'diag', 'release')][string]$Build = '',
    # What the layer logs (VICTORY_LOG). Empty: warnings only with the release build, whose every
    # line would otherwise go through this window; everything with the diag build.
    [string]$Log = '',
    # A file to note the window's title in every five seconds: its frame rate, frame time and draws.
    [string]$Sample = '',
    [hashtable]$More = @{}
)
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if (-not $Build) { $Build = if (Test-Path -LiteralPath (Join-Path $root 'target\release\victory.exe')) { 'release' } else { 'diag' } }
$victory = Join-Path $root "target\$Build\victory.exe"
if (-not (Test-Path -LiteralPath $victory)) { Write-Host "No $victory. Build it first (README.md)."; exit 1 }

if (-not $Exe) {
    # The game folder: VICTORY_GAME_DIR, else game_dir in victory.toml (VICTORY_CONFIG: another file).
    $dir = $env:VICTORY_GAME_DIR
    if (-not $dir) {
        $config = if ($env:VICTORY_CONFIG) { $env:VICTORY_CONFIG } else { Join-Path $root 'victory.toml' }
        if (Test-Path -LiteralPath $config) {
            $line = Select-String -LiteralPath $config -Encoding utf8 -Pattern "^\s*game_dir\s*=\s*'([^']+)'" |
                Select-Object -First 1
            if ($line) { $dir = $line.Matches[0].Groups[1].Value }
        }
    }
    if (-not $dir -or -not (Test-Path -LiteralPath $dir)) {
        Write-Host "No game folder: pass -Exe, or set game_dir in victory.toml (copy victory.example.toml)."
        exit 1
    }
    # The title's executable is the largest one there.
    $largest = Get-ChildItem -LiteralPath $dir -Filter '*.exe' -File | Sort-Object Length -Descending |
        Select-Object -First 1
    if (-not $largest) { Write-Host "No executable in $dir."; exit 1 }
    $Exe = $largest.FullName
}
if (-not (Test-Path -LiteralPath $Exe)) { Write-Host "No $Exe."; exit 1 }
$Exe = (Resolve-Path -LiteralPath $Exe).Path

$settings = @{}
if (-not $Bare) {
    $settings = @{
        # play.ps1's, but for VICTORY_CARD_AWAKE
        VICTORY_TEXTURE_NO_WAIT = '1'; VICTORY_RELAY = '2'; VICTORY_WIDE_BACK = '1'; VICTORY_CARD_REHASH_RUNS = '1'
        VICTORY_JOIN_COPIES = '1'; VICTORY_INDIRECT_WINDOW = '1'; VICTORY_RELAY_COPY = '1'; VICTORY_CARD_STEPS = '2'
        VICTORY_INDIRECT_BATCH = '2'; VICTORY_MAP_THREADS = '1'; VICTORY_TITLE_PRIORITIES = '0'
        VICTORY_SHOW_AFTER = '1'; VICTORY_AMBIENT = '0.8'
    }
    if ($Fast) {
        # play.ps1 without -Safe. The layer starts eight threads to translate the title's list calls,
        # for a CPU with threads to spare: here as many as this CPU has, eight at most.
        $settings.VICTORY_THIN = '1'; $settings.VICTORY_JOIN_PARTS = '8'; $settings.VICTORY_UPLOAD_AHEAD = '1'
        $settings.VICTORY_THIN_THREADS = "$([math]::Min(8, [Environment]::ProcessorCount))"
    } else {
        # play.ps1 -Safe
        $settings.VICTORY_UNDER_WIDE = '0'; $settings.VICTORY_LAND_ECHO = '0'
    }
}
# Which list a removed device stopped in: diagnostics builds only, and not for nothing there.
if ($Build -eq 'diag') { $settings.VICTORY_D3D12_DRED = 'light' }
if (-not $Log -and $Build -eq 'release') { $Log = 'warn' }
if ($Log) { $settings.VICTORY_LOG = $Log }
# Every pipeline the title creates is written down, so that `victory warm --used` can make the ones
# a run drew with between runs: on four threads each one made while playing takes seconds, and
# the draws that wait for it are dropped meanwhile.
$settings.VICTORY_PIPELINE_BOOK = '1'
if ($TextureMax -gt 0) { $settings.VICTORY_TEXTURE_MAX = "$TextureMax" }
if ($TextureBudgetMb -gt 0) { $settings.VICTORY_TEXTURE_BUDGET_MB = "$TextureBudgetMb" }
$settings.VICTORY_FRAME_INTERVAL_MS = $FrameIntervalMs.ToString([Globalization.CultureInfo]::InvariantCulture)
foreach ($name in $Port) { $settings["VICTORY_PORT_$($name.ToUpperInvariant())"] = '1' }
$invariant = [Globalization.CultureInfo]::InvariantCulture
if ($AmbientConstant -gt 0) {
    $settings.VICTORY_AMBIENT = 'constant:' + $AmbientConstant.ToString($invariant)
} elseif ($Ambient -gt 0) {
    $settings.VICTORY_AMBIENT = $Ambient.ToString($invariant)
    if ($AmbientAir -gt 0) { $settings.VICTORY_AMBIENT_AIR = $AmbientAir.ToString($invariant) }
} else {
    $settings.Remove('VICTORY_AMBIENT')
}
if ($Output) { $settings.VICTORY_OUTPUT = $Output }
if ($Upscaler) { $settings.VICTORY_UPSCALER = $Upscaler }
foreach ($k in $More.Keys) { $settings[$k] = $More[$k] }

# (Other settings left over in this window go; where your files are stays.)
$paths = 'VICTORY_CONFIG', 'VICTORY_GAME_DIR', 'VICTORY_CACHE_DIR', 'VICTORY_DATA_DIR', 'VICTORY_FIDELITYFX_DIR'
foreach ($entry in @(Get-ChildItem Env:VICTORY_* | Where-Object { $_.Name -notin $paths })) {
    Remove-Item "Env:$($entry.Name)"
}
foreach ($k in $settings.Keys) { Set-Item "Env:$k" $settings[$k] }
# In the log, so that two runs can be told apart by what they were started with.
Write-Host ("play-min: " + (($settings.Keys | Sort-Object | ForEach-Object { "$_=$($settings[$_])" }) -join ' '))

Push-Location $root   # victory.toml is looked for here
try {
    # A process of its own, so that Windows can be told to put it ahead of everything else, once
    # the layer has set its own priority (above normal) at its start. The title goes back to
    # normal by itself while its window is not the one in front.
    $p = Start-Process -FilePath $victory -ArgumentList "run `"$Exe`" --execute --console series-s" -NoNewWindow -PassThru
    $null = $p.Handle   # or the exit code is not there to read afterwards
    Start-Sleep -Seconds 10
    try { if (-not $p.HasExited) { $p.PriorityClass = 'High' } } catch { Write-Host "Priority not raised: $($_.Exception.Message)" }
    $before = $null
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while (-not $p.WaitForExit(5000)) {
        if ($Sample) {
            $p.Refresh()
            # Each thread's user and kernel seconds since the last look: one busy thread or work
            # spread over all of them, and the process's own work or the kernel's for it.
            $now = @{}
            foreach ($t in $p.Threads) {
                try { $now[$t.Id] = @($t.UserProcessorTime.TotalSeconds, $t.PrivilegedProcessorTime.TotalSeconds) } catch {}
            }
            $seconds = $clock.Elapsed.TotalSeconds
            $clock.Restart()
            $cpu = ''
            if ($before) {
                $spent = @(foreach ($id in $now.Keys) {
                        if ($before.ContainsKey($id)) {
                            [pscustomobject]@{ User = $now[$id][0] - $before[$id][0]; Kernel = $now[$id][1] - $before[$id][1] }
                        }
                    })
                $busiest = ($spent | Sort-Object { $_.User + $_.Kernel } -Descending | Select-Object -First 6 |
                    ForEach-Object { '{0:0.0}+{1:0.0}' -f $_.User, $_.Kernel }) -join ' '
                $cpu = ' | {0:0.0} s: user {1:0.0} kernel {2:0.0} | busiest threads, user+kernel: {3}' -f $seconds,
                    ($spent | Measure-Object User -Sum).Sum, ($spent | Measure-Object Kernel -Sum).Sum, $busiest
            }
            $before = $now
            # Memory: the process's own, what the PC has left, and how hard the system is paging.
            $memory = ''
            try {
                $os = Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory -ErrorAction Stop
                $memory = ' | memory: private {0:0} MB, in RAM {1:0} MB, PC free {2} MB, pages/s {3}' -f ($p.PrivateMemorySize64 / 1MB),
                    ($p.WorkingSet64 / 1MB), $os.AvailableMBytes, $os.PagesPersec
            } catch {}
            Add-Content -LiteralPath $Sample -Value "$(Get-Date -Format 'HH:mm:ss') $($p.MainWindowTitle)$cpu$memory" -Encoding utf8
        }
    }
    exit $p.ExitCode
} finally { Pop-Location }
