@echo off
chcp 65001 >nul
setlocal

set "PROJECT_DIR=D:\source\repos\Rule34App"
set "BUILD_DIR=%PROJECT_DIR%\out\build\x64-release"
set "DIST_DIR=D:\Dist\Rorno"
set "ZIP_PATH=D:\Dist\Rorno_portable.zip"
set "QT_DIR=D:/Qt/6.12.1/msvc2022_64"
set "WINDEPLOYQT=D:\Qt\6.12.1\msvc2022_64\bin\windeployqt.exe"
set "VS_DEVCMD=D:\Microsoft Visual Studio18Insiders\Common7\Tools\VsDevCmd.bat"

if not exist "%VS_DEVCMD%" (
    echo Ошибка: не найден файл "%VS_DEVCMD%".
    pause
    exit /b 1
)

echo [1/4] Запуск окружения MSVC x64...
call "%VS_DEVCMD%" -arch=x64 -host_arch=x64 >nul
if errorlevel 1 (
    echo Ошибка при запуске VsDevCmd.bat.
    pause
    exit /b 1
)

if not exist "%BUILD_DIR%\build.ninja" (
    echo Настройка проекта через CMake...
    set "VCPKG_ARG="
    if exist "C:\vcpkg\scripts\buildsystems\vcpkg.cmake" set "VCPKG_ARG=-DCMAKE_TOOLCHAIN_FILE=C:/vcpkg/scripts/buildsystems/vcpkg.cmake -DVCPKG_TARGET_TRIPLET=x64-windows"
    if not defined VCPKG_ARG if exist "D:\vcpkg\scripts\buildsystems\vcpkg.cmake" set "VCPKG_ARG=-DCMAKE_TOOLCHAIN_FILE=D:/vcpkg/scripts/buildsystems/vcpkg.cmake -DVCPKG_TARGET_TRIPLET=x64-windows"

    cmake -S "%PROJECT_DIR%" -B "%BUILD_DIR%" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH="%QT_DIR%" %VCPKG_ARG%
    if errorlevel 1 (
        echo Ошибка настройки CMake.
        pause
        exit /b 1
    )
)

echo [2/4] Сборка Rule34App (Release)...
cmake --build "%BUILD_DIR%" --config Release
if errorlevel 1 (
    echo Ошибка при сборке проекта.
    pause
    exit /b 1
)

set "EXE_FOUND="
if exist "%BUILD_DIR%\Rule34App.exe" set "EXE_FOUND=%BUILD_DIR%\Rule34App.exe"
if not defined EXE_FOUND if exist "%BUILD_DIR%\Release\Rule34App.exe" set "EXE_FOUND=%BUILD_DIR%\Release\Rule34App.exe"

if not defined EXE_FOUND (
    echo Ошибка: Rule34App.exe не найден в "%BUILD_DIR%".
    pause
    exit /b 1
)

echo [3/4] Копирование exe и сбор DLL через windeployqt...
if exist "%DIST_DIR%" rmdir /s /q "%DIST_DIR%"
mkdir "%DIST_DIR%"
copy /y "%EXE_FOUND%" "%DIST_DIR%\Rule34App.exe" >nul

"%WINDEPLOYQT%" --release --no-compiler-runtime "%DIST_DIR%\Rule34App.exe"
if errorlevel 1 (
    echo Ошибка при выполнении windeployqt.
    pause
    exit /b 1
)

echo [4/4] Создание архива ZIP...
if exist "%ZIP_PATH%" del /f /q "%ZIP_PATH%"
powershell -NoProfile -Command "Compress-Archive -Path '%DIST_DIR%\*' -DestinationPath '%ZIP_PATH%' -Force"
if errorlevel 1 (
    echo Ошибка при создании ZIP-архива.
    pause
    exit /b 1
)

echo.
echo Готово!
echo Папка с exe и DLL: %DIST_DIR%
echo Готовый архив:      %ZIP_PATH%
pause