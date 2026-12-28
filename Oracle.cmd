@echo off
setlocal
pushd "%~dp0" || exit /b 1
python -X utf8 tests\campagne.py %*
set "rc=%errorlevel%"
popd
exit /b %rc%
