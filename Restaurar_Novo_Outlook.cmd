@echo off
setlocal ENABLEDELAYEDEXPANSION

:: =========================
:: Restaurar Outlook (novo)
:: Requer: executar como ADMIN
:: =========================

echo.
echo [1/8] Fechando processos do Outlook/OneAuth...
for %%P in ("olk.exe" "outlook.exe" "OneAuth.exe" "Calendar.exe") do (
    taskkill /f /im %%~P >nul 2>&1
)

echo.
echo [2/8] Resetando cache da Microsoft Store (wsreset)...
start "" /wait wsreset.exe

echo.
echo [3/8] Reparando Microsoft Edge WebView2 Runtime (dependencia do novo Outlook)...
set "WV2PATH=%ProgramFiles(x86)%\Microsoft\EdgeWebView\Application"
if exist "%WV2PATH%" (
    for /d %%I in ("%WV2PATH%\*") do (
        if exist "%%~I\Installer\setup.exe" (
            echo Executando: "%%~I\Installer\setup.exe" --repair
            "%%~I\Installer\setup.exe" --repair --force-reinstall --system-level >nul 2>&1
            goto :WV2DONE
        )
    )
) else (
    echo Edge WebView2 nao encontrado em "%WV2PATH%". Pulando reparo...
)
:WV2DONE

echo.
echo [4/8] Limpando dados locais do novo Outlook (pastas Olk e OneAuth)...
set "LOCALMICRO=%LocalAppData%\Microsoft"
for %%F in ("Olk" "OneAuth") do (
    if exist "%LOCALMICRO%\%%~F" (
        echo Removendo "%LOCALMICRO%\%%~F" ...
        rmdir /s /q "%LOCALMICRO%\%%~F"
    )
)

echo.
echo [5/8] Verificando disponibilidade do winget para reinstalar o Outlook (novo)...
where winget >nul 2>&1
if %ERRORLEVEL%==0 (
    echo winget encontrado. Tentando reinstalar "Outlook (novo)"...
    powershell -NoLogo -ExecutionPolicy Bypass -Command ^
      "try { Get-AppxPackage -Name Microsoft.OutlookForWindows | Remove-AppxPackage -ErrorAction Stop } catch { Write-Host 'Pacote nao presente para o usuario atual.' }"

    winget install --id 9NRX63209R7B --source msstore --accept-source-agreements --accept-package-agreements
) else (
    echo winget NAO encontrado. Tentando via PowerShell (Get-AppxPackage) e abrir a pagina da Store...
    powershell -NoLogo -ExecutionPolicy Bypass -Command ^
      "$pkg = Get-AppxPackage -Name Microsoft.OutlookForWindows -AllUsers; ^
       if ($pkg) { try { Remove-AppxPackage -Package $pkg.PackageFullName -AllUsers -ErrorAction Stop } catch {} }; ^
       Start-Process 'ms-windows-store://pdp/?productid=9NRX63209R7B'"
    echo Abra a Microsoft Store e clique em Obter/Instalar para o Outlook (novo).
)

echo.
echo [6/8] Resetando app do Outlook (novo) via Configuracoes (se instalada)...
powershell -NoLogo -ExecutionPolicy Bypass -Command ^
  "try { $p = Get-AppxPackage -Name Microsoft.OutlookForWindows; if ($p) { Add-AppxPackage -Register ($p.InstallLocation + '\AppxManifest.xml') -DisableDevelopmentMode } } catch {}"

echo.
echo [7/8] Opcional: Validacao de integridade do Windows (SFC/DISM) - pode levar tempo.
choice /M "Deseja executar SFC/DISM para checar arquivos do sistema? (recomendado se ainda nao abrir)"
if errorlevel 2 goto SKIPSFCDISM
echo Executando: sfc /scannow
sfc /scannow
echo Executando: DISM /Online /Cleanup-Image /RestoreHealth
DISM /Online /Cleanup-Image /RestoreHealth
:SKIPSFCDISM

echo.
echo [8/8] Tentando iniciar o Outlook (novo)...
start "" "olk.exe"
timeout /t 5 >nul

echo.
echo Concluido. Se o Outlook (novo) ainda nao abrir, reinicie o PC e tente novamente.
echo.
endlocal
