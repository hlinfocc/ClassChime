@echo off
chcp 65001 >nul 2>&1
setlocal EnableExtensions EnableDelayedExpansion
cd /d "%~dp0"
title 课铃 ClassChime Release 打包

rem ============================================================
rem 用法：
rem   pack_release.bat          默认打包
rem   pack_release.bat -clean   清理构建目录后重新构建
rem   pack_release.bat -nopause 结束后不等待按键
rem 说明：
rem   自动查找本机已安装的 Flutter，准备 nuget.exe，然后构建 Release，
rem   打包完整文件目录并附带 VC++ 运行库，最后生成可分发的 zip 压缩包
rem ============================================================

set "PROJECT_DIR=%~dp0"
if "%PROJECT_DIR:~-1%"=="\" set "PROJECT_DIR=%PROJECT_DIR:~0,-1%"
set "BUILD_DIR=%PROJECT_DIR%\build\windows\x64"
set "RELEASE_DIR=%BUILD_DIR%\runner\Release"
set "NUGET_DIR=%PROJECT_DIR%\NuGet"
set "DIST_DIR=%PROJECT_DIR%\dist"
set "ZIP_PATH=%DIST_DIR%\ClassChime_Release_win-x64.zip"
set "STAGE_DIR=%PROJECT_DIR%\.pack_stage"
set "CLEAN_BUILD=0"
if /i "%~1"=="-clean" set "CLEAN_BUILD=1"

echo ============================================================
echo   课铃 ClassChime  Windows Release 打包
echo ============================================================
echo.

call :find_flutter
if errorlevel 1 goto :fail

call :ensure_nuget
if errorlevel 1 goto :fail

rem 打包前清空 dist 输出目录
if exist "%DIST_DIR%" rmdir /s /q "%DIST_DIR%"
mkdir "%DIST_DIR%" >nul 2>&1

echo [1/5] 结束可能占用构建目录的课铃进程（未运行则忽略）
taskkill /F /IM ClassChime.exe >nul 2>&1

if "%CLEAN_BUILD%"=="1" (
  echo [2/5] 清理构建目录...
  if exist "%BUILD_DIR%" rmdir /s /q "%BUILD_DIR%"
) else (
  echo [2/5] 使用已有构建缓存以加快编译（如需彻底重建请加 pack_release.bat -clean）
  if exist "%BUILD_DIR%\CMakeCache.txt" (
    findstr /i /c:"CMAKE_INSTALL_PREFIX:PATH=%RELEASE_DIR%" "%BUILD_DIR%\CMakeCache.txt" >nul 2>&1
    if errorlevel 1 (
      echo       检测到旧的安装路径缓存，正在重新初始化 CMake 配置...
      del /f /q "%BUILD_DIR%\CMakeCache.txt" >nul 2>&1
    )
  )
)

rem 确保 Native Assets 输出目录存在（部分 Flutter 版本在无 native 依赖时不会创建该目录，导致 CMake INSTALL 阶段报找不到 build/native_assets/windows）
if not exist "%PROJECT_DIR%\build\native_assets\windows" mkdir "%PROJECT_DIR%\build\native_assets\windows" >nul 2>&1

echo [3/5] 开始构建 Release，首次构建可能需要约 1-3 分钟...
set "CMAKE_INSTALL_PREFIX=%RELEASE_DIR%"
call "%FLUTTER_BIN%" build windows --release
if errorlevel 1 goto :build_failed

echo [4/5] 检查并校验构建产物...
if not exist "%RELEASE_DIR%\ClassChime.exe" goto :missing_exe

set "NEED_SYNC=0"
if not exist "%RELEASE_DIR%\flutter_windows.dll" set "NEED_SYNC=1"
if not exist "%RELEASE_DIR%\data\app.so" set "NEED_SYNC=1"
if "%NEED_SYNC%"=="1" (
  call :sync_from_install_dir
)

if not exist "%RELEASE_DIR%\flutter_windows.dll" goto :missing_dll
if not exist "%RELEASE_DIR%\data\app.so" goto :missing_appso

call :copy_vc_runtime

echo [5/5] 生成 zip 压缩包...
call :make_zip
if errorlevel 1 goto :fail

echo.
echo ============================================================
echo   打包完成
echo ============================================================
echo   压缩包  : %ZIP_PATH%
echo   目录副本: %RELEASE_DIR%
echo.
echo   可直接解压后运行，解压后双击 ClassChime.exe 即可
echo ============================================================
echo.
if /i not "%~1"=="-nopause" pause
endlocal
exit /b 0

:missing_exe
echo [失败] 未找到可执行文件：%RELEASE_DIR%\ClassChime.exe
goto :fail

:missing_dll
echo [失败] 构建产物不完整，缺少 flutter_windows.dll
goto :fail

:missing_appso
echo [失败] 构建产物不完整，缺少 data\app.so
goto :fail

:zip_stage_failed
echo [失败] 复制构建产物到暂存目录失败！
exit /b 1

:zip_failed
echo [失败] 生成 zip 压缩包失败！
exit /b 1

:build_failed
echo.
echo [失败] Flutter 构建失败，请检查以下常见原因：
echo        项目目录被占用 / 缺少 nuget.exe / 无权限写入安装目录
echo        若提示权限不足，请尝试以管理员身份运行本脚本
goto :fail

:fail
echo.
echo 构建失败！
echo.
if /i not "%~1"=="-nopause" pause
endlocal
exit /b 1


rem ------------------------------------------------------------
rem 查找 Flutter SDK
rem ------------------------------------------------------------
:find_flutter
set "FLUTTER_BIN="
for /f "delims=" %%i in ('where flutter.bat 2^>nul') do if not defined FLUTTER_BIN set "FLUTTER_BIN=%%i"
if defined FLUTTER_BIN (
  echo       已从 PATH 找到 Flutter: !FLUTTER_BIN!
  exit /b 0
)
for %%p in (
  "C:\dev\flutter\bin\flutter.bat"
  "%USERPROFILE%\flutter\bin\flutter.bat"
  "%LOCALAPPDATA%\flutter\bin\flutter.bat"
  "C:\src\flutter\bin\flutter.bat"
  "D:\flutter\bin\flutter.bat"
) do (
  if exist "%%~p" if not defined FLUTTER_BIN set "FLUTTER_BIN=%%~p"
)
if not defined FLUTTER_BIN (
  echo [失败] 未找到 Flutter SDK，请安装 Flutter 并将 bin 目录加入 PATH
  exit /b 1
)
echo       使用 Flutter: !FLUTTER_BIN!
exit /b 0


rem ------------------------------------------------------------
rem 准备 nuget.exe（flutter_tts 构建时需要）
rem ------------------------------------------------------------
:ensure_nuget
if not exist "%NUGET_DIR%" mkdir "%NUGET_DIR%"
if not exist "%NUGET_DIR%\nuget.exe" (
  echo       未找到 nuget.exe，正在下载...
  powershell -NoProfile -ExecutionPolicy Bypass -Command "try { Invoke-WebRequest -Uri 'https://dist.nuget.org/win-x86-commandline/latest/nuget.exe' -OutFile '%NUGET_DIR%\nuget.exe' -UseBasicParsing; exit 0 } catch { exit 1 }"
  if errorlevel 1 (
    echo [失败] nuget.exe 下载失败，请手动放置到：%NUGET_DIR%\nuget.exe
    exit /b 1
  )
)
set "PATH=%NUGET_DIR%;%PATH%"
echo       nuget 已就绪: %NUGET_DIR%\nuget.exe
exit /b 0


rem ------------------------------------------------------------
rem 构建产物未写入正确目录时，从安装清单同步目录
rem ------------------------------------------------------------
:sync_from_install_dir
if not exist "%BUILD_DIR%\install_manifest.txt" (
  echo       未找到安装清单，跳过同步
  exit /b 0
)
set "FIRST_LINE="
for /f "usebackq delims=" %%i in ("%BUILD_DIR%\install_manifest.txt") do (
  if not defined FIRST_LINE set "FIRST_LINE=%%i"
)
if not defined FIRST_LINE (
  echo       安装清单为空，跳过同步
  exit /b 0
)
set "INSTALL_DIR=!FIRST_LINE:/=\!"
for %%p in ("!INSTALL_DIR!") do set "INSTALL_DIR=%%~dpp"
set "INSTALL_DIR=!INSTALL_DIR:~0,-1!"
if not exist "!INSTALL_DIR!\ClassChime.exe" (
  echo       安装目录无效，跳过同步：!INSTALL_DIR!
  exit /b 0
)
echo       正在从安装目录同步构建产物：!INSTALL_DIR!
robocopy "!INSTALL_DIR!" "%RELEASE_DIR%" /MIR /R:1 /W:1 /NFL /NDL /NJH /NJS /NP >nul
exit /b 0


rem ------------------------------------------------------------
rem 复制 VC++ 运行库，保证目标机器无需额外安装
rem ------------------------------------------------------------
:copy_vc_runtime
set "CRT_DIR="
set "PF1=%ProgramFiles%"
set "PF2=%ProgramFiles(x86)%"
for %%b in ("%PF1%" "%PF2%") do (
  for /d %%s in ("%%~b\Microsoft Visual Studio\*") do (
    for /d %%e in ("%%~s\*") do (
      if exist "%%~e\VC\Redist\MSVC" (
        for /f "delims=" %%v in ('dir /b /ad /o-n "%%~e\VC\Redist\MSVC" 2^>nul') do (
          if not defined CRT_DIR (
            for /d %%c in ("%%~e\VC\Redist\MSVC\%%v\x64\Microsoft.VC*.CRT") do set "CRT_DIR=%%~c"
          )
        )
      )
    )
  )
)
if defined CRT_DIR (
  copy /Y "!CRT_DIR!\*.dll" "%RELEASE_DIR%\" >nul 2>&1
  echo       已复制 VC++ 运行库：!CRT_DIR!
)
exit /b 0


rem ------------------------------------------------------------
rem 生成 zip 压缩包（压缩包内顶层目录为 class_chime）
rem ------------------------------------------------------------
:make_zip
if not exist "%DIST_DIR%" mkdir "%DIST_DIR%" >nul 2>&1
if exist "%STAGE_DIR%" rmdir /s /q "%STAGE_DIR%"
mkdir "%STAGE_DIR%" >nul 2>&1
mkdir "%STAGE_DIR%\ClassChime" >nul 2>&1
robocopy "%RELEASE_DIR%" "%STAGE_DIR%\ClassChime" /E /XD "%RELEASE_DIR%\data\storage" "%RELEASE_DIR%\data\logs" /R:1 /W:1 /NFL /NDL /NJH /NJS /NP >nul
if not exist "%STAGE_DIR%\ClassChime\ClassChime.exe" goto :zip_stage_failed
if exist "%ZIP_PATH%" del /f /q "%ZIP_PATH%" >nul 2>&1
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; try { Add-Type -AssemblyName System.IO.Compression.FileSystem; [System.IO.Compression.ZipFile]::CreateFromDirectory('%STAGE_DIR%\ClassChime', '%ZIP_PATH%', [System.IO.Compression.CompressionLevel]::Optimal, $true); exit 0 } catch { Write-Host $_.Exception.Message; exit 1 }"
if errorlevel 1 goto :zip_failed
rmdir /s /q "%STAGE_DIR%"
echo       打包完成
exit /b 0
