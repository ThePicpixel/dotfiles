# Dev Container setup: VS Code (Flatpak) + Podman

This documents the one-time host setup that lets VS Code's Dev Containers
extension drive Podman when VS Code itself is installed as a Flatpak
(`com.visualstudio.code`). This was done on this machine on 2026-08-20.

## Why this is needed

Flatpak VS Code runs sandboxed, so it can't shell out to an arbitrary host
`podman` binary. The fix is Flathub's `com.visualstudio.code.tool.podman`
extension, which bundles a `podman-remote` binary *inside* the VS Code
sandbox. `podman-remote` talks to Podman over its API socket, so no host
binary access is required — just access to the socket file.

## Prerequisites (already true on this machine)

Podman's rootless user socket must be enabled:

```sh
systemctl --user enable --now podman.socket
```

Verify: `systemctl --user status podman.socket` → socket listening at
`$XDG_RUNTIME_DIR/podman/podman.sock` (typically `/run/user/<uid>/podman/podman.sock`).

## One-time setup steps

1. **Install the podman-remote tool extension, matching VS Code's runtime branch.**

   Check VS Code's runtime branch first — the extension must be installed on
   the *same* branch, not `stable`, or Flatpak won't mount it:

   ```sh
   flatpak info --user com.visualstudio.code | grep Runtime
   # Runtime: org.freedesktop.Sdk/x86_64/25.08  →  use branch 25.08 below
   ```

   ```sh
   flatpak install --user flathub com.visualstudio.code.tool.podman//25.08
   ```

   Verify it mounted correctly:

   ```sh
   flatpak run --command=sh com.visualstudio.code -c \
     '/app/tools/podman/bin/podman-remote --version'
   ```

2. **Grant the sandbox access to the Podman socket directory.**

   (VS Code's own Flatpak manifest already declares `filesystems=host`, so
   this is technically redundant on this build — but it's the correct,
   narrower permission if that ever changes, so it's applied anyway.)

   ```sh
   flatpak override --user --filesystem=xdg-run/podman com.visualstudio.code
   ```

3. **Install the Dev Containers extension.**

   ```sh
   flatpak run com.visualstudio.code --install-extension ms-vscode-remote.remote-containers
   ```

4. **Point Dev Containers at podman-remote and the socket.**

   Added to `~/.var/app/com.visualstudio.code/config/Code/User/settings.json`:

   ```json
   {
     "dev.containers.dockerPath": "/app/tools/podman/bin/podman-remote",
     "dev.containers.dockerSocketPath": "/run/user/1000/podman/podman.sock"
   }
   ```

   Replace `1000` with your UID if different (`id -u`).

## Verifying the bridge end-to-end

```sh
flatpak run --command=sh com.visualstudio.code -c \
  'CONTAINER_HOST=unix:///run/user/1000/podman/podman.sock \
   /app/tools/podman/bin/podman-remote info --format "{{.Host.Arch}} / {{.Version.Version}}"'
```

Should print the host arch and Podman version without error.

## Using it in this project

`.devcontainer/devcontainer.json` in this repo pins `golang:1.27-bookworm`
(matching the `go 1.27rc3` directive in `go.mod` — Go 1.27 has since shipped,
so the plain `golang:1.27` tag now resolves to a stable `go1.27.0`).

In VS Code: Command Palette → **Dev Containers: Reopen in Container**.
First run builds/pulls the image via `podman-remote` over the socket; Go
tooling (gopls, delve, etc., via the `golang.go` extension) then runs inside
the container, where `go` is actually installed.

## Troubleshooting

- **Extension not mounted at `/app/tools/podman/bin/`**: almost always a
  branch mismatch. The extension's branch must equal the app's `Runtime`
  version reported in `flatpak info --user com.visualstudio.code`, not
  `stable`. Reinstall on the correct branch.
- **`dev.containers.dockerSocketPath` wrong UID**: if this is set up on
  another machine/user, regenerate the path with `echo $XDG_RUNTIME_DIR`.
- **Multiple `flathub` remotes (system + user)**: if `flatpak install`
  prompts to choose a remote, match whichever installation VS Code itself
  uses (`flatpak info --user com.visualstudio.code` succeeding means VS Code
  is user-installed → use `--user` for the extension too).
