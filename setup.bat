@echo off
rem Run this ONCE on a new PC. It prepares the database and the backend.
setlocal EnableDelayedExpansion
cd /d "%~dp0backend"
echo ==== CyberGuard AI: first-time setup ====
echo.

set "PY="
for %%V in (3.11 3.12 3.13) do (
  if not defined PY (
    py -%%V --version >nul 2>&1 && set "PY=py -%%V"
  )
)
if not defined PY (
  python --version 2>nul | findstr /b /c:"Python 3.11" /c:"Python 3.12" /c:"Python 3.13" >nul && set "PY=python"
)
if not defined PY (
  echo [X] Python 3.11, 3.12 or 3.13 was not found.
  echo     Install Python 3.11 from python.org and tick "Add python.exe to PATH".
  echo     Newer versions such as 3.14 do not work with the AI libraries.
  pause & exit /b 1
)
echo Using %PY%
set "PGBIN="
for /d %%D in ("%ProgramFiles%\PostgreSQL\*") do if exist "%%D\bin\psql.exe" set "PGBIN=%%D\bin"
if not defined PGBIN (
  echo [X] PostgreSQL was not found. Install PostgreSQL 17 from postgresql.org
  echo     and remember the password you choose. Then run setup.bat again.
  pause & exit /b 1
)
echo Python and PostgreSQL found.
echo.

if exist ".env" (
  echo .env already exists, keeping it.
) else (
  echo Type the PostgreSQL password you chose during installation.
  echo Use only letters and numbers, no spaces or symbols.
  set /p PGPW=Password: 
  set "PGPASSWORD=!PGPW!"
  "!PGBIN!\psql.exe" -h localhost -U postgres -c "select 1" >nul 2>&1
  if errorlevel 1 (
    echo [X] Could not log in to PostgreSQL. Wrong password or the service is not running.
    pause & exit /b 1
  )
  for /f %%K in ('%PY% -c "import secrets;print(secrets.token_hex(24))"') do set "KEY=%%K"
  (
    echo DB_USER=postgres
    echo DB_PASSWORD=!PGPW!
    echo DB_HOST=localhost
    echo DB_PORT=5432
    echo DB_NAME=cyberguard
    echo SECRET_KEY=!KEY!
    echo ACCESS_TOKEN_EXPIRE_MINUTES=1440
    echo DEMO_MODE=true
  ) > .env
  echo .env created.
)

for /f "tokens=2 delims==" %%P in ('findstr /b "DB_PASSWORD=" .env') do set "PGPASSWORD=%%P"
"%PGBIN%\psql.exe" -h localhost -U postgres -tc "SELECT 1 FROM pg_database WHERE datname='cyberguard'" | findstr 1 >nul
if errorlevel 1 (
  echo Creating database cyberguard ...
  "%PGBIN%\createdb.exe" -h localhost -U postgres cyberguard || (pause & exit /b 1)
) else (
  echo Database cyberguard already exists.
)

if not exist "venv\Scripts\python.exe" (
  echo Creating Python environment ...
  %PY% -m venv venv || (pause & exit /b 1)
)
echo Installing packages, this takes a few minutes ...
venv\Scripts\python.exe -m pip install -q -r requirements.txt || (echo [X] Package install failed & pause & exit /b 1)
echo Creating tables ...
venv\Scripts\python.exe -m alembic upgrade head || (echo [X] Table creation failed & pause & exit /b 1)

echo.
echo ==== Setup finished. Now double-click start.bat ====
pause
