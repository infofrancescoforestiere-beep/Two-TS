@echo off
setlocal

set "GODOT_EXE=godot"
where godot >nul 2>&1
if errorlevel 1 (
    set "GODOT_EXE=godot4"
    where godot4 >nul 2>&1
    if errorlevel 1 (
        echo [ERRORE] Godot 4.4.1 non trovato nel PATH.
        echo Installa Godot 4.4.1 e riapri questo file.
        pause
        exit /b 1
    )
)

echo.
echo === TWO-PL / PC Launch ===
for /f "delims=" %%V in ('"%GODOT_EXE%" --version') do set "GODOT_VERSION=%%V"
echo Godot rilevato: %GODOT_VERSION%
echo.

echo [1/3] Inizializzazione GLoot...
git submodule update --init --recursive
if errorlevel 1 (
    echo [ERRORE] Impossibile inizializzare il submodule GLoot.
    pause
    exit /b 1
)

echo.
echo [2/3] Preparazione addon runtime...
"%GODOT_EXE%" --headless --path . --script res://tools/setup_gloot.gd
if errorlevel 1 (
    echo [ERRORE] Preparazione GLoot non riuscita.
    pause
    exit /b 1
)

echo.
echo [3/3] Avvio suite desktop...
"%GODOT_EXE%" --path .
if errorlevel 1 (
    echo [ERRORE] La suite si e' chiusa con un errore.
    pause
    exit /b 1
)

endlocal
