@echo off
setlocal
cd /d "%~dp0" || exit /b 1
set "CAPSLANG_CHECK=%~1"
powershell.exe -NoProfile -Command ^
 "$ErrorActionPreference='Stop';" ^
 "function Digest($file){[BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([IO.File]::ReadAllBytes($file))).Replace('-','')}; $hash='3C122305C8691C0861A34209427A342E1D3B9E8D4A703F91C8591C9C82BA4CBA';" ^
 "$src=(Resolve-Path -LiteralPath '.\CapsLang.exe').Path;" ^
 "if((Digest $src) -ne $hash){throw 'Unexpected SHA-256. Download a fresh copy.'};" ^
 "if($env:CAPSLANG_CHECK -eq '--check'){Write-Host 'SHA-256 OK'; exit 0};" ^
 "$dir=Join-Path $env:LOCALAPPDATA 'Programs\CapsLang'; $exe=Join-Path $dir 'CapsLang.exe';" ^
 "$run='HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'; $value=[char]34+$exe+[char]34;" ^
 "$old=[Microsoft.Win32.Registry]::GetValue('HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Run','CapsLang',$null);" ^
 "if($old -and $old -ne $value){throw 'A different CapsLang startup entry already exists.'};" ^
 "if(!(Test-Path -LiteralPath $dir)){[IO.Directory]::CreateDirectory($dir) | Out-Null};" ^
 "if(!(Test-Path -LiteralPath $exe)){[IO.File]::Copy($src,$exe)};" ^
 "if((Digest $exe) -ne $hash){throw 'A different version is installed. See README.'};" ^
 "$running=Get-Process -Name CapsLang -ErrorAction SilentlyContinue | Where-Object {$_.SessionId -eq (Get-Process -Id $PID).SessionId};" ^
 "if($running -and $running.Path -ne $exe){throw 'Close other copies of CapsLang first.'};" ^
 "if(!$running){$p=Start-Process -FilePath $exe -PassThru; Start-Sleep -Milliseconds 600; if($p.HasExited){throw 'CapsLang could not start.'}};" ^
 "New-ItemProperty -Path $run -Name CapsLang -PropertyType String -Value $value -Force | Out-Null; Write-Host 'CapsLang is running. Startup enabled.'"
if errorlevel 1 (
  echo Installation failed. See README.md.
  if /i not "%~1"=="--check" pause
  exit /b 1
)
exit /b 0
