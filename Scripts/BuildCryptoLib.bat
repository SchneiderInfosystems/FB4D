@echo off
:: ============================================================================
:: BuildCryptoLib.bat
:: Precompiles the CryptoLib4Pascal stack (SimpleBaseLib4Pascal, HashLib4Pascal,
:: CryptoLib4Pascal) into a single flat DCU output folder per platform/config
:: so Delphi projects do not hit command-line search path limits.
::
:: Generates temporary unit wrappers inside the output folder (never modifies
:: the submodule working trees and does not require .res files or linking).
::
:: Usage:
::   Scripts\BuildCryptoLib.bat [BDSVersion] [Platform] [Config]
::
:: Defaults:
::   BDSVersion = 37.0   (Delphi 13 Florence; 23.0 = Delphi 12, 22.0 = Delphi 11)
::   Platform   = Win64  (Win32, Win64, iOSDevice64, iOSSimARM64, Android64,
::                        Android, OSX64, OSXARM64, Linux64)
::   Config     = Debug  (Debug or Release)
::
:: Output folder:
::   submodules\_build\CryptoLib\<Platform>\<Config>
:: ============================================================================

setlocal EnableDelayedExpansion

set BDS_VER=%~1
if "%BDS_VER%"=="" set BDS_VER=37.0

set TARGET_PLATFORM=%~2
if "%TARGET_PLATFORM%"=="" set TARGET_PLATFORM=Win64

set TARGET_CONFIG=%~3
if "%TARGET_CONFIG%"=="" set TARGET_CONFIG=Debug

set REPO_ROOT=%~dp0..
for %%I in ("%REPO_ROOT%") do set REPO_ROOT=%%~fI

if exist "%BDS_VER%\bin\rsvars.bat" (
  set RSVARS=%BDS_VER%\bin\rsvars.bat
) else (
  set RSVARS=C:\Program Files (x86)\Embarcadero\Studio\%BDS_VER%\bin\rsvars.bat
)
if not exist "%RSVARS%" (
  echo [BuildCryptoLib] ERROR: rsvars.bat not found: "%RSVARS%"
  exit /b 1
)
call "%RSVARS%"

set COMPILER=
if /I "%TARGET_PLATFORM%"=="Win32"       set COMPILER=dcc32.exe
if /I "%TARGET_PLATFORM%"=="Win64"       set COMPILER=dcc64.exe
if /I "%TARGET_PLATFORM%"=="Linux64"     set COMPILER=dcclinux64.exe
if /I "%TARGET_PLATFORM%"=="OSX64"       set COMPILER=dccosx64.exe
if /I "%TARGET_PLATFORM%"=="OSXARM64"    set COMPILER=dccosxarm64.exe
if /I "%TARGET_PLATFORM%"=="iOSDevice64" set COMPILER=dcciosarm64.exe
if /I "%TARGET_PLATFORM%"=="iOSSimARM64" set COMPILER=dcciossimarm64.exe
if /I "%TARGET_PLATFORM%"=="Android"     set COMPILER=dccaarm.exe
if /I "%TARGET_PLATFORM%"=="Android64"   set COMPILER=dccaarm64.exe

if "%COMPILER%"=="" (
  echo [BuildCryptoLib] ERROR: Unsupported platform "%TARGET_PLATFORM%"
  exit /b 1
)

set OPT_FLAGS=-DDEBUG -$O- -$D+ -$L+ -$Y+
if /I "%TARGET_CONFIG%"=="Release" set OPT_FLAGS=-DRELEASE -$O+ -$D- -$L- -$Y-

set OUT_DIR=%REPO_ROOT%\submodules\_build\CryptoLib\%TARGET_PLATFORM%\%TARGET_CONFIG%
if not exist "%OUT_DIR%" mkdir "%OUT_DIR%"

set NS_LIST=System;Xml;Data;Datasnap;Web;Soap
if /I "%TARGET_PLATFORM%"=="Win32" set NS_LIST=Winapi;System.Win;Data.Win;Datasnap.Win;Web.Win;Soap.Win;Xml.Win;%NS_LIST%
if /I "%TARGET_PLATFORM%"=="Win64" set NS_LIST=Winapi;System.Win;Data.Win;Datasnap.Win;Web.Win;Soap.Win;Xml.Win;%NS_LIST%

set SUBMODULES=%REPO_ROOT%\submodules
set COMMON_FLAGS=-Q -B -NS"%NS_LIST%" %OPT_FLAGS% -N0"%OUT_DIR%" -U"%OUT_DIR%" -W- -H-

echo [BuildCryptoLib] Building CryptoLib4Pascal stack (%TARGET_PLATFORM% / %TARGET_CONFIG%) with %COMPILER%...

call :BuildPkg "1/3 SimpleBaseLib4Pascal" "_BuildSBL" "%SUBMODULES%\SimpleBaseLib4Pascal\SimpleBaseLib\src" "%SUBMODULES%\SimpleBaseLib4Pascal\SimpleBaseLib\src\Packages\Delphi\SimpleBaseLib4PascalPackage.dpk"
if errorlevel 1 exit /b 1

call :BuildPkg "2/3 HashLib4Pascal" "_BuildHLP" "%SUBMODULES%\HashLib4Pascal\HashLib\src" "%SUBMODULES%\HashLib4Pascal\HashLib\src\Packages\Delphi\HashLib4PascalPackage.dpk"
if errorlevel 1 exit /b 1

call :BuildPkg "3/3 CryptoLib4Pascal" "_BuildCLP" "%SUBMODULES%\CryptoLib4Pascal\CryptoLib\src" "%SUBMODULES%\CryptoLib4Pascal\CryptoLib\src\Packages\Delphi\CryptoLib4PascalPackage.dpk"
if errorlevel 1 exit /b 1

echo [BuildCryptoLib] Done. DCUs written to:
echo   %OUT_DIR%
exit /b 0

:BuildPkg
set LABEL=%~1
set UNIT_NAME=%~2
set SRC_ROOT=%~3
set DPK_FILE=%~4
set GEN_PAS=%OUT_DIR%\%UNIT_NAME%.pas

echo [BuildCryptoLib] %LABEL%...
(
  echo library %UNIT_NAME%;
  echo uses
) > "%GEN_PAS%"

set IN_CONTAINS=0
for /f "usebackq delims=" %%L in ("%DPK_FILE%") do (
  set "LINE=%%L"
  if "!IN_CONTAINS!"=="1" (
    if /I "!LINE!"=="end." (
      set IN_CONTAINS=0
    ) else (
      set "LINE=!LINE:..\..\=%SRC_ROOT%\!"
      echo !LINE!>> "%GEN_PAS%"
    )
  ) else (
    if /I "!LINE!"=="contains" set IN_CONTAINS=1
  )
)

(
  echo begin
  echo end.
) >> "%GEN_PAS%"

"%COMPILER%" %COMMON_FLAGS% -E"%OUT_DIR%" "%GEN_PAS%"
if errorlevel 1 (
  echo [BuildCryptoLib] ERROR: %LABEL% build failed.
  exit /b 1
)
del /q "%GEN_PAS%" "%OUT_DIR%\%UNIT_NAME%.dll" "%OUT_DIR%\%UNIT_NAME%.dylib" "%OUT_DIR%\%UNIT_NAME%.so" "%OUT_DIR%\%UNIT_NAME%.a" "%OUT_DIR%\%UNIT_NAME%.dcu" 2>nul
exit /b 0
