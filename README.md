# emily-workspace-downloads

Public release assets and pull-request installer build verification for EMILY Assistant Workspace.

## Current Windows Release

- Version: `2026.12.16.22` (tag `v2026.12.16.22`)
- One-Click Installer: `Install-EMILY-Workspace.exe` (embedded payload from `EMILY-Workspace-Update-2026.12.16.22.zip`)
- Archive: `EMILY-Workspace-Update-2026.12.16.22.zip` (163 files; `Install-EMILY.ps1` and `VERSION.txt` at root)
- Metadata: `manifest.json` (`package`, `version`, `channel`, `zip_name`, `sha256`, `size_bytes`, `license_server`, `zip_url`)
- SHA-256: `b7c223bad4470fceaf6df01742d23cd7068c3716b5d99a0c37e0dab62c01c6da`

## Release & Rollout Order

After PR review and workflow verification, attach the built `Install-EMILY-Workspace.exe` artifact to the `v2026.12.16.22` GitHub release **before** updating the Shopify page `https://amplifyaccessibility.org/pages/emily-workspace-download`. Do not publish or merge changes automatically.

## Install Usage

Double-click `Install-EMILY-Workspace.exe` to run the installer for `2026.12.16.22` (default target: `%LOCALAPPDATA%\EMILY`; self-elevates as needed). For manual ZIP installs, run `powershell -ExecutionPolicy Bypass -File .\Install-EMILY.ps1` with optional switches `-NoLaunch`, `-SkipVoskDownload`, `-NoWakeWord`, `-NoShortcuts`, `-SkipTailscale`.

## Pull Request Workflow

`.github/workflows/pr-build-installer.yml` runs on `windows-latest` with read-only permissions and no secrets: downloads and verifies `v2026.12.16.22`, compiles `Install-EMILY-Workspace.exe` via `.NET Framework` `csc.exe` with `System.Windows.Forms.dll`, `System.IO.Compression.dll`, and `System.IO.Compression.FileSystem.dll`, runs `--verify-only` via `Start-Process -Wait -PassThru`, executes `tests/verify-downloads.ps1`, and uploads the built executable artifact.