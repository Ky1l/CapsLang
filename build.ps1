param([string]$Zig = 'zig')
$ErrorActionPreference = 'Stop'
$compiler = (Get-Command $Zig -CommandType Application).Source
$headers = Join-Path (Split-Path $compiler) 'lib\libc\include\any-windows-any'
if (!(Test-Path "$headers\windows.h")) { throw 'Use the official Zig 0.15.2 Windows archive.' }
Push-Location $PSScriptRoot
try {
    & $compiler cc -target x86_64-windows-gnu -std=c11 -Wall -Wextra -Werror -Oz -s -nostdlib -isystem $headers -fno-stack-protector '-Wl,--subsystem,windows' '-Wl,-e,entry' CapsLang.c -luser32 -lkernel32 -o CapsLang.exe
    if ($LASTEXITCODE) { throw "Zig failed ($LASTEXITCODE)" }
    Get-FileHash .\CapsLang.exe -Algorithm SHA256
} finally {
    Pop-Location
}
