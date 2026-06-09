# Drache Isolation Remastered — Linux Container

Run [Drache Isolation Remastered](https://zyrox1510.itch.io/drache-isolation-remastered) on Linux using Docker/Podman + Wine.

The game is Windows-only. This project wraps it in a container with Wine, DXVK, and common Visual C++ / .NET runtimes.

## Requirements

- Linux with a graphical desktop (X11 or XWayland)
- PulseAudio or PipeWire (for sound)
- Docker or Podman with Compose
- GPU access via `/dev/dri` (recommended)

On Debian/Ubuntu hosts you may also need:

```bash
sudo apt install docker.io docker-compose-plugin p7zip-full
# or
sudo apt install podman podman-compose p7zip-full
```

## Quick start

### 1. Download the game

Get `DracheIsolationRemastered.rar` from itch.io:

https://zyrox1510.itch.io/drache-isolation-remastered

### 2. Extract into `./game`

```bash
mkdir -p game
7z x DracheIsolationRemastered.rar -ogame
```

You should end up with:

```text
game/DracheIsolationRemastered.exe
```

### 3. Build and run

```bash
chmod +x run.sh
./run.sh build
./run.sh setup   # first run only; installs Wine deps into a persistent volume
./run.sh play
```

## Commands

| Command | Description |
|---------|-------------|
| `./run.sh build` | Build the container image |
| `./run.sh setup` | Initialize Wine prefix and install DXVK/VC++/.NET |
| `./run.sh play` | Launch the game |
| `./run.sh shell` | Open a shell in the container for debugging |

Custom game path:

```bash
GAME_DIR=/path/to/extracted/game ./run.sh play
```

## Troubleshooting

### Black screen or no window

- Confirm X11 access: `echo $DISPLAY` should not be empty.
- Allow local X connections: `xhost +local:`
- On Wayland, ensure XWayland is running.

### No audio

- Check PipeWire/Pulse is running: `pactl info`
- Your user ID must match the mounted pulse socket (`UID` is passed automatically by `run.sh`).

### Poor performance

- Verify `/dev/dri` is available on the host.
- DXVK is installed during `./run.sh setup`.

### Game crashes on startup

Open a debug shell:

```bash
./run.sh shell
WINEDEBUG=+err wine DracheIsolationRemastered.exe
```

Re-run setup if needed:

```bash
./run.sh setup
```

## Kubernetes / Helm

The chart deploys the game with:

- PVC for extracted game files (`/game`)
- PVC for the Wine prefix (`/wineprefix`)
- noVNC in the browser (port 6080)
- post-install setup Job for Wine dependencies

### Install

```bash
# Build and publish the image first
docker build --platform linux/amd64 -t ghcr.io/aeltai/k8-drache:latest .
docker push ghcr.io/aeltai/k8-drache:latest

helm upgrade --install drache ./helm/k8-drache \
  --namespace drache --create-namespace
```

### Upload game files to the PVC

```bash
chmod +x scripts/upload-game-k8s.sh
./scripts/upload-game-k8s.sh
```

### Play in the browser

```bash
kubectl -n drache port-forward svc/drache-k8-drache 6080:6080
```

Open: http://127.0.0.1:6080/vnc.html

### Useful values

```yaml
persistence:
  game:
    size: 2Gi
    storageClass: standard
  wineprefix:
    size: 5Gi

ingress:
  enabled: true
  host: drache.example.com
```

## Notes

- Game files are **not** included. You must download them yourself from itch.io.
- The Wine prefix is stored in a Docker volume (`drache-wineprefix`) so dependencies persist across runs.
- This is an unofficial community setup, not affiliated with Zyrox1510 or the original authors.
