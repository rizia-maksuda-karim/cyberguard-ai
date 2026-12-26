@echo off
cd /d "%~dp0ai"
..\backend\venv\Scripts\python.exe demo_attacks.py canary
pause
