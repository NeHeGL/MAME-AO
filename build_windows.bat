@echo off
rem build_windows.bat - builds the Release (x64) version of MAME-AO into dist\ : mame-ao.exe plus the DLLs it needs.
rem Needs Visual Studio 2022 or its Build Tools (offers to install them with winget). The .NET Framework 4.8 reference
rem assemblies come from NuGet, so no Developer Pack is needed.
rem The GitHub "Release" workflow runs this same script, then zips dist\ with README.md and app_image.jpg.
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
