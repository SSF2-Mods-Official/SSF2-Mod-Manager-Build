@echo off
set "DIR=%~dp0"
:findwiki
if exist "%DIR%\wiki\_static\index.html" goto found
for %%I in ("%DIR%\..") do set "NEXT=%%~fI"
if /I "%NEXT%"=="%DIR%" goto missing
set "DIR=%NEXT%"
goto findwiki
:found
set "SSF2_WIKI=%DIR%\wiki"
set "APP=%~dp0wiki-app"
set "ELECTRON=%APP%\node_modules\electron\dist\electron.exe"
if not exist "%ELECTRON%" (
  echo The wiki app is missing.
  echo Expected: %ELECTRON%
  pause
  exit /b 1
)
start "" "%ELECTRON%" "%APP%"
exit /b 0
:missing
echo Wiki was not found.
pause
exit /b 1
