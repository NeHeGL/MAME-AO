@echo off
rem MAME-AO: setup for Windows. Double-click for the menu, or name what you want: setup.bat app | build | shortcuts
rem It prepares what is needed the first time. The GitHub release is built with: setup.bat build
setlocal
cd /d "%~dp0"
set "DO=%~1"
if defined DO goto :go
echo.
echo   MAME-AO
echo.
echo     1. Start app
echo     2. Build .exe
echo     3. Add to Start menu and desktop
echo.
choice /c 123Q /n /m "  Pick a number, or Q to quit: "
if errorlevel 4 exit /b 0
if errorlevel 3 set "DO=shortcuts" & goto :go
if errorlevel 2 set "DO=build" & goto :go
if errorlevel 1 set "DO=app" & goto :go
:go
call :dispatch %2
set RC=%errorlevel%
rem a double-clicked window must not vanish before the problem can be read
if not "%RC%"=="0" if "%~1"=="" if not defined CI (
    echo.
    echo Something did not work. The messages above say why.
    pause
)
exit /b %RC%

:dispatch
set "DO=%DO:-=_%"
if /i "%DO%"=="app" goto :do_app
if /i "%DO%"=="build" goto :do_build
if /i "%DO%"=="shortcuts" goto :do_shortcuts
echo Use: setup.bat app | build | shortcuts
exit /b 2

:do_app
if not exist "dist\mame-ao.exe" call :build
if not exist "dist\mame-ao.exe" exit /b 1
start "" "dist\mame-ao.exe"
exit /b 0

:do_build
call :build %1
set RC=%errorlevel%
exit /b %RC%

:do_shortcuts
goto :shortcuts

:shortcuts
if not exist "dist\mame-ao.exe" call :build
if not exist "dist\mame-ao.exe" exit /b 1
set "TARGET=%~dp0dist\mame-ao.exe"
set "ARGS="
powershell -NoProfile -Command "$w = New-Object -ComObject WScript.Shell; $to = if ($env:SETUP_SHORTCUT_DIR) { $env:SETUP_SHORTCUT_DIR } else { $null }; foreach ($p in 'Programs','Desktop') { $f = if ($to) { $to } else { [Environment]::GetFolderPath($p) }; $l = $w.CreateShortcut((Join-Path $f 'MAME-AO.lnk')); $l.TargetPath = $env:TARGET; $l.Arguments = $env:ARGS; $l.WorkingDirectory = (Get-Location).Path; $l.IconLocation = (Join-Path (Get-Location).Path 'icon.ico'); $l.Save() }; 'Shortcuts added: Start menu and desktop'"
if not defined CI pause
exit /b 0

rem ---- build the program ----
:build
setlocal
cd /d "%~dp0"

set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%VSWHERE%" (
    if defined CI goto :fail
    echo Visual Studio 2022 or its Build Tools were not found.
    choice /m "Install Build Tools for Visual Studio 2022 now with winget (about 2 GB)"
    if errorlevel 2 goto :fail
    winget install -e --id Microsoft.VisualStudio.2022.BuildTools --accept-package-agreements --accept-source-agreements --override "--wait --passive --add Microsoft.VisualStudio.Workload.ManagedDesktopBuildTools --includeRecommended"
    if errorlevel 1 goto :fail
)
for /f "usebackq delims=" %%i in (`"%VSWHERE%" -latest -products * -requires Microsoft.Component.MSBuild -find MSBuild\**\Bin\MSBuild.exe`) do set "MSBUILD=%%i"
if not defined MSBUILD (
    echo MSBuild was not found in the Visual Studio install.
    goto :fail
)

echo Restoring NuGet packages...
"%MSBUILD%" mame-ao.sln -t:restore -p:RestorePackagesConfig=true -nologo -v:minimal
if errorlevel 1 goto :fail

echo Building mame-ao.exe (Release, x64)...
"%MSBUILD%" mame-ao.csproj -p:Configuration=Release -p:Platform=x64 -p:OutputPath=bin\Release64\ "-p:FrameworkPathOverride=%~dp0packages\Microsoft.NETFramework.ReferenceAssemblies.net48.1.0.3\build\.NETFramework\v4.8" -nologo -v:minimal
if errorlevel 1 goto :fail

rem dist\ = what the program needs to run (no .pdb/.xml/.config), with the x64 SQLite interop DLL next to the .exe
if exist dist rmdir /s /q dist
mkdir dist
copy /y bin\Release64\*.exe dist\ >nul
copy /y bin\Release64\*.dll dist\ >nul
if exist bin\Release64\x64\*.dll copy /y bin\Release64\x64\*.dll dist\ >nul

echo.
echo Done: %cd%\dist\mame-ao.exe
if not defined CI pause
exit /b 0

:fail
echo.
echo Build failed - see the messages above.
if not defined CI pause
exit /b 1
exit /b %errorlevel%
