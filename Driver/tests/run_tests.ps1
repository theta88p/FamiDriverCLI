# Run the DSP player tests in Mesen 2 (--testrunner).
# Each test is a pair of files in this folder: <name>.mml and <name>.lua.
# The MML is compiled to a NES file with the driver binaries currently in
# Driver\ (build them first), then Mesen runs the Lua script against it.
# A script with the line "-- Formats: nes nsf" runs against both outputs.
param(
    [string] $Compiler = (Join-Path $PSScriptRoot '..\..\Compiler\bin\Debug\famidrvc.exe'),
    [string] $Mesen = 'C:\Programs\Mesen\Mesen.exe',
    [string[]] $Name = @(),
    [int] $TimeoutSeconds = 120
)

$ErrorActionPreference = 'Stop'
$driverDir = Resolve-Path (Join-Path $PSScriptRoot '..')

foreach ($path in @($Compiler, $Mesen)) {
    if (-not (Test-Path $path)) {
        Write-Error "Not found: $path"
    }
}

# The compiler reads the driver binaries from bin\ next to its exe, so run a
# copy of it next to the freshly built binaries.
$work = Join-Path ([System.IO.Path]::GetTempPath()) ("famidrv_tests_" + [System.IO.Path]::GetRandomFileName())
New-Item -ItemType Directory -Path (Join-Path $work 'bin') | Out-Null
Copy-Item $Compiler $work
$binaries = Get-ChildItem $driverDir -Filter '*.bin' | Where-Object { $_.Name -like 'drv*.bin' -or $_.Name -like 'dsp_*.bin' }
if (-not $binaries) {
    Write-Error "No driver binaries in $driverDir. Build the driver first."
}
$binaries | Copy-Item -Destination (Join-Path $work 'bin')
$compilerCopy = Join-Path $work (Split-Path $Compiler -Leaf)
# The compiler and Mesen write to stderr; that is not a script error.
$ErrorActionPreference = 'Continue'

$tests = Get-ChildItem $PSScriptRoot -Filter '*.lua' | Where-Object {
    (Test-Path ([System.IO.Path]::ChangeExtension($_.FullName, '.mml'))) -and ($Name.Count -eq 0 -or $Name -contains $_.BaseName)
}

$runs = @(foreach ($case in $tests) {
    $formats = @('nes')
    if ((Get-Content $case.FullName -Raw) -match '(?m)^-- Formats: ([a-z ]+?)\s*$') { $formats = $Matches[1] -split ' +' }
    foreach ($format in $formats) { , @($case, $format) }
})

$failed = @()
try {
    foreach ($run in $runs) {
        $case, $format = $run
        Write-Host "=== $($case.BaseName) ($format)"
        $mml = [System.IO.Path]::ChangeExtension($case.FullName, '.mml')
        $rom = Join-Path $work ($case.BaseName + '.' + $format)
        $options = @($mml, '-o', $rom)
        if ($format -eq 'nes') { $options += '-n' }
        $compileLog = & $compilerCopy $options 2>&1
        if ($LASTEXITCODE -ne 0) {
            $compileLog | Write-Host
            $failed += "$($case.BaseName) ($format)"
            continue
        }

        $out = Join-Path $work ($case.BaseName + '.out.txt')
        $process = Start-Process -FilePath $Mesen -ArgumentList @('--testrunner', "`"$rom`"", "`"$($case.FullName)`"") `
            -RedirectStandardOutput $out -NoNewWindow -PassThru
        $null = $process.Handle    # keeps ExitCode available after the process exits
        if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
            $process.Kill()
            Write-Host "FAIL timed out after $TimeoutSeconds s"
            $failed += "$($case.BaseName) ($format)"
            continue
        }
        # Mesen also prints emulator warnings such as uninitialized memory reads.
        Get-Content $out | Where-Object { $_ -match '^(PASS|FAIL|OK|\d+ failure)' } | Write-Host
        if ($process.ExitCode -ne 0) {
            $failed += "$($case.BaseName) ($format)"
        }
    }
}
finally {
    Remove-Item $work -Recurse -Force
}

if ($failed.Count -gt 0) {
    Write-Host "Failed: $($failed -join ', ')"
    exit 1
}
Write-Host "All tests passed."
