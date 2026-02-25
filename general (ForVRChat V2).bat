@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion

net session >nul 2>&1
if %errorlevel% == 0 (
    echo Running as Administrator
) else (
    echo Not running as Administrator
)

echo ========================================
echo    Zapret VRChat + Cloudflare Setup (By DiTheRX)
echo ========================================
echo.

set "BIN=%~dp0bin\"
set "LISTS=%~dp0lists\"



if not exist "%BIN%" mkdir "%BIN%"
if not exist "%LISTS%" mkdir "%LISTS%"

if %errorlevel% neq 0 (
  echo Требуются права администратора. Запустите этот скрипт от имени администратора.
  pause
  exit /b 1
)

echo Stopping zapret...
taskkill /f /im winws.exe >nul 2>&1
timeout /t 3 /nobreak >nul
echo Zapret processes stopped.

echo [1/3] Генерим Cloudflare DNS лист...
if not exist "%LISTS%\cloudflare-dns.txt" (
(
echo # Cloudflare DNS list for zapret
echo 1.1.1.1
echo 1.0.0.1
echo cloudflare-dns.com
echo one.one.one.one
echo dns.cloudflare.com
echo 2606:4700:4700::1111
echo 2606:4700:4700::1001
) > "%LISTS%\cloudflare-dns.txt"
)
echo [2/3] Генерим general block лист...
if not exist "%LISTS%\list-general.txt" (
(
echo # General block list
echo api.vrchat.cloud
echo assets.vrchat.com
echo vrchat.com
echo beatsaber.com
echo discord.media
echo discord.com
echo discordapp.com
) > "%LISTS%\list-general.txt"
)

echo [3/3] Запускаем Запретик
echo.

echo --- Проверка сетевых интерфейсов ---
ipconfig /all
echo

echo --- Проверка доступности Steam (if installed) ---
ping -n 2 steamcommunity.com
echo.

echo:
echo [1] Проверяем, запущен ли процесс VRChat...
tasklist | find "VRChat.exe" >nul
if %errorlevel%==0 (
  echo ✅ VRChat запущен.
) else (
  echo ⚠️ VRChat не найден среди процессов.
)

echo:
echo [2] Проверяем доступность серверов VRChat...
ping -n 2 api.vrchat.cloud >nul
if %errorlevel%==0 (
  echo ✅ Сервер VRChat доступен.
) else (
  echo ❌ Сервер VRChat не отвечает.
)

echo:
echo [3] Проверяем соединения VRChat (если запущен)...
for /f "tokens=2 delims=," %%a in ('tasklist /fo csv ^| find "VRChat.exe"') do (
  for /f "skip=1 tokens=*" %%b in ('netstat -ano ^| find %%a') do echo %%b
)

echo:
echo Проверка завершена.

cd /d "%~dp0"
call service.bat status_zapret
call service.bat load_game_filter
echo:

netsh interface ip set dns name="Ethernet" static 1.1.1.1 >nul 2>&1
netsh interface ip add dns name="Ethernet" 1.0.0.1 index=2 >nul 2>&1


start "zapret - VRChat (By DiTheRX)" /min "%BIN%winws.exe" --wf-tcp=53,80,443,853,2053,2083,2087,2096,8443,17778,61778 --wf-udp=53,443,19344,50000-50100,17778,61778 ^
--filter-udp=53 --hostlist="%LISTS%cloudflare-dns.txt" --dpi-desync=fake --dpi-desync-repeats=3 --dpi-desync-any-protocol=1 --dpi-desync-fake-unknown-udp="%BIN%quic_initial_www_google_com.bin" --dpi-desync-cutoff=n1 --new ^
--filter-tcp=53,853 --hostlist="%LISTS%cloudflare-dns.txt" --dpi-desync=fake,multisplit --dpi-desync-split-seqovl=681 --dpi-desync-split-pos=1 --dpi-desync-fooling=ts --dpi-desync-repeats=3 --dpi-desync-split-seqovl-pattern="%BIN%tls_clienthello_www_google_com.bin" --dpi-desync-fake-tls-mod=rnd,dupsid,sni=www.google.com --new ^
--filter-tcp=443 --hostlist="%LISTS%cloudflare-dns.txt" --dpi-desync=fake,multisplit --dpi-desync-split-seqovl=681 --dpi-desync-split-pos=1 --dpi-desync-fooling=ts --dpi-desync-repeats=4 --dpi-desync-split-seqovl-pattern="%BIN%tls_clienthello_www_google_com.bin" --dpi-desync-fake-tls-mod=rnd,dupsid,sni=www.google.com --new ^
--filter-udp=443 --hostlist="%LISTS%list-general.txt" --dpi-desync=fake --dpi-desync-repeats=4 --dpi-desync-fake-quic="%BIN%quic_initial_www_google_com.bin" --new ^
--filter-udp=19344,50000-50100 --filter-l7=discord,stun --dpi-desync=fake --dpi-desync-repeats=3 --new ^
--filter-tcp=80 --hostlist="%LISTS%list-general.txt" --dpi-desync=fake,fakedsplit --dpi-desync-autottl=2 --dpi-desync-fooling=md5sig --new ^
--filter-tcp=2053,2083,2087,2096,8443 --hostlist-domains=discord.media --dpi-desync=fake,multisplit --dpi-desync-split-seqovl=681 --dpi-desync-split-pos=1 --dpi-desync-fooling=ts --dpi-desync-repeats=4 --dpi-desync-split-seqovl-pattern="%BIN%tls_clienthello_www_google_com.bin" --dpi-desync-fake-tls-mod=rnd,dupsid,sni=www.google.com --new ^
--filter-tcp=443 --hostlist="%LISTS%list-general.txt" --dpi-desync=fake,multisplit --dpi-desync-split-seqovl=681 --dpi-desync-split-pos=1 --dpi-desync-fooling=ts --dpi-desync-repeats=4 --dpi-desync-split-seqovl-pattern="%BIN%tls_clienthello_www_google_com.bin" --dpi-desync-fake-tls-mod=rnd,dupsid,sni=www.google.com --new ^
--filter-tcp=17778,61778 --hostlist-domains=api.vrchat.cloud,assets.vrchat.com,vrchat.com,beatsaber.com --dpi-desync=fake,multisplit --dpi-desync-split-seqovl=681 --dpi-desync-split-pos=1 --dpi-desync-fooling=ts --dpi-desync-repeats=3 --dpi-desync-split-seqovl-pattern="%BIN%tls_clienthello_www_google_com.bin" --dpi-desync-fake-tls-mod=rnd,dupsid,sni=www.google.com --new ^
--filter-udp=17778,61778 --hostlist-domains=api.vrchat.cloud,assets.vrchat.com,vrchat.com --dpi-desync=fake --dpi-desync-repeats=2 --dpi-desync-any-protocol=1 --dpi-desync-fake-unknown-udp="%BIN%quic_initial_www_google_com.bin" --dpi-desync-cutoff=n1 --new

timeout /t 15 /nobreak >nul

@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion

echo Testing all services...
curl -s -m 5 -I https://api.vrchat.cloud/api/1/config >nul && echo ✓ VRChat API - OK || echo ✗ VRChat API - Blocked
curl -s -m 5 -I https://discord.com >nul && echo ✓ Discord - OK || echo ✗ Discord - Blocked
curl -s -m 5 -I https://youtube.com >nul && echo ✓ YouTube - OK || echo ✗ YouTube - Blocked

echo Testing VRChat CDN servers...

echo [1] Assets CDN:
curl -s -w "Assets: %%{time_total}s\n" -o NUL https://assets.vrchat.com

echo [2] Pipeline CDN:
curl -s -w "Pipeline: %%{time_total}s\n" -o NUL https://pipeline.vrchat.cloud

echo [3] AWS CloudFront:
curl -s -w "CloudFront: %%{time_total}s\n" -o NUL https://d1a37035xsaoo8.cloudfront.net

echo.
echo If any take more than 2s - CDN blocked!

call monitoring.bat

echo.
echo ========================================
echo    Zapret Удачно запустился!
echo ========================================
echo.

pause >nul