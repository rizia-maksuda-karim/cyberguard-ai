@echo off
cd /d "%~dp0ai"
set /p EMAIL=Your app email: 
set /p PW=Your app password: 
..\backend\venv\Scripts\python.exe demo_attacks.py travel %EMAIL% %PW%
pause
