# Validates all content in godot/data/ (JSON schemas, ids, cross-references).
# Usage (project root): .\tools\lint.ps1   Exit code 0 = clean.
$ErrorActionPreference = "Stop"
if (-not $env:GODOT_BIN) { throw "Set `$env:GODOT_BIN first (see CLAUDE.md, Running things)." }
$project = Join-Path $PSScriptRoot "..\godot"
$ErrorActionPreference = "Continue"   # lint findings arrive on stderr; the exit code decides
& $env:GODOT_BIN --headless --path $project -s res://scripts/data/data_lint_cli.gd
exit $LASTEXITCODE
