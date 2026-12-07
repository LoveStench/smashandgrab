# Runs a command on a throttled profile so the fast dev PC judges performance
# closer to the reference PC (6-8 cores, slower per core). Usage, from godot/:
#   ..\tools\throttle.ps1 addons\gdUnit4\runtest.cmd -a res://tests/perf
# Throttling: limits the process tree to 4 logical CPUs (one per physical
# core) and Below Normal priority. Child processes inherit both. Per-core
# speed cannot be lowered this way, so probes also keep 2x headroom in their
# budgets (see docs/performance.md).
# No param() block on purpose: every argument (even ones like -a) must pass
# through untouched, so they are read from $args.
if ($args.Count -lt 1) { throw "Usage: throttle.ps1 <command> [arguments...]" }
$Command = $args[0]
$Arguments = @($args | Select-Object -Skip 1)
$ErrorActionPreference = "Stop"
$self = [System.Diagnostics.Process]::GetCurrentProcess()
$savedAffinity = $self.ProcessorAffinity
$savedPriority = $self.PriorityClass
try {
	$self.ProcessorAffinity = [IntPtr]0x55   # logical CPUs 0, 2, 4, 6
	$self.PriorityClass = [System.Diagnostics.ProcessPriorityClass]::BelowNormal
	Write-Host "THROTTLE: affinity 0x55 (4 logical CPUs), priority BelowNormal"
	$ErrorActionPreference = "Continue"   # native stderr is not a failure
	& $Command @Arguments
	$code = $LASTEXITCODE
}
finally {
	$self.ProcessorAffinity = $savedAffinity
	$self.PriorityClass = $savedPriority
}
exit $code
