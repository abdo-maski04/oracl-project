# Lecture seule. Executer avec le compte Windows qui utilise Docker Desktop.
docker version --format '{{.Server.Version}}'
docker compose version
docker info --format '{{.OSType}} {{.Architecture}} CPU={{.NCPU}} RAM_bytes={{.MemTotal}}'
wsl.exe --status
wsl.exe --list --verbose
[IO.DriveInfo]::GetDrives() | Select-Object Name,AvailableFreeSpace
Get-NetConnectionProfile | Select-Object InterfaceAlias,NetworkCategory
Get-NetTCPConnection -State Listen -LocalPort 1521,1522 -ErrorAction SilentlyContinue
Get-Service -Name sshd -ErrorAction SilentlyContinue
docker system df
docker compose -f "$PSScriptRoot\compose.yaml" config --quiet
docker volume ls --filter name=binome-ecom-239
docker ps -a --filter label=com.docker.compose.project=binome-ecom-239
docker manifest inspect --verbose container-registry.oracle.com/database/free:23.9.0.0
