# Renders the raid's Blender sprites into godot/assets/art (project root):
#   .\tools\blender\build.ps1                 everything
#   .\tools\blender\build.ps1 swarmer player  only these
# Needs Blender 5.3; set $env:BLENDER_BIN if it is not in Program Files.
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Jobs)
$ErrorActionPreference = "Stop"
$all = "swarmer", "spitter", "drifter", "bloater", "lasso", "howler", "brute", "nest", "seeder", "player", "prizes", "heart", "gore_pieces", "gore_splats",
	"tiles_industrial", "tiles_science", "tiles_flesh", "tiles_biodome", "props_industrial", "props_science", "props_flesh", "props_biodome", "growth", "growth_biodome", "plants", "seeds", "first_seed", "vines", "boom", "lilies", "doors", "pods", "vending", "small", "hauler", "fire", "coil", "maw",
	"hulk_fi_1", "hulk_fi_2", "hulk_fi_3", "hulk_fs_1", "hulk_fs_2", "hulk_fs_3", "hulk_is_1", "hulk_is_2", "hulk_is_3", "hulk_fis_1", "hulk_fis_2", "hulk_fis_3", "hulk_bi_1", "hulk_bi_2", "hulk_bi_3", "hulk_bs_1", "hulk_bs_2", "hulk_bs_3", "hulk_bf_1", "hulk_bf_2", "hulk_bf_3", "hulk_bis_1", "hulk_bis_2", "hulk_bis_3", "hulk_bfi_1", "hulk_bfi_2", "hulk_bfi_3", "hulk_bfs_1", "hulk_bfs_2", "hulk_bfs_3",
	"hulk_event_1", "hulk_event_2",
	"barrel", "rift", "sky", "chunks", "dropship", "ship_top", "hull_industrial", "hull_science", "hull_flesh", "hull_biodome",
	"deck", "mothership", "logo", "title", "title_hulk", "hulks_small", "shop", "shop_shut", "quests", "papers", "bench", "bench_tiles", "upgrades", "carts", "altar", "launch_bay", "body", "mess", "mess_empty", "portraits",
	"icons_16", "icons_32", "icons_48", "icons_64", "guns_1", "guns_2", "guns_3", "guns_4"
if (-not $Jobs) { $Jobs = $all }
$blender = $env:BLENDER_BIN
if (-not $blender) {
	$blender = (Get-ChildItem "C:\Program Files\Blender Foundation\*\blender.exe" | Select-Object -Last 1).FullName
}
if (-not $blender) { throw "Blender not found: set `$env:BLENDER_BIN." }
$script = Join-Path $PSScriptRoot "build.py"
$out = Resolve-Path (Join-Path $PSScriptRoot "..\..\godot\assets\art\raid")
$failed = @()
for ($i = 0; $i -lt $Jobs.Count; $i += 5) {
	$batch = @($Jobs[$i..([Math]::Min($i + 4, $Jobs.Count - 1))])
	$running = foreach ($job in $batch) {
		$log = Join-Path $env:TEMP "sg_blender_$job.log"
		$arguments = "-b --factory-startup --python-exit-code 1 -P `"$script`" -- $job `"$out`""
		$p = Start-Process $blender $arguments -PassThru -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError "$log.err"
		$null = $p.Handle   # keeps ExitCode readable
		@{ Job = $job; Process = $p; Log = $log }
	}
	foreach ($r in $running) {
		$r.Process.WaitForExit()
		if ($r.Process.ExitCode -ne 0) { $failed += "$($r.Job) (see $($r.Log).err)" } else { Write-Host "built $($r.Job)" }
	}
}
if ($failed) { throw "Failed: $($failed -join ', ')" }
