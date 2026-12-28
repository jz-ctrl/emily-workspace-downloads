# emily-workspace-downloads

Public release assets and pull-request installer build verification for EMILY Assistant Workspace.

## Current Windows Release

- Version: `2026.12.16.22` (tag `v2026.12.16.22`)
- Current public download: `EMILY-Workspace-Update-2026.12.16.22.zip` (163 files; `Install-EMILY.ps1` and `VERSION.txt` at root)
  https://github.com/jz-ctrl/emily-workspace-downloads/releases/download/v2026.12.16.22/EMILY-Workspace-Update-2026.12.16.22.zip
- Standalone installer: `Install-EMILY-Workspace.exe` is **not** attached to the `v2026.12.16.22` GitHub release yet. The pull request workflow builds it only as a GitHub Actions artifact, which the public cannot download (anonymous download returns 401). The proposed download page therefore does not link it.
- Metadata: `manifest.json` (`package`, `version`, `channel`, `zip_name`, `sha256`, `size_bytes`, `license_server`, `zip_url`)
- Zip SHA-256: `b7c223bad4470fceaf6df01742d23cd7068c3716b5d99a0c37e0dab62c01c6da`

## Live Shopify Page Scope

This pull request **does not** change the live Shopify page (`https://amplifyaccessibility.org/pages/emily-workspace-download`) and does not attach anything to any GitHub release. The live page content is the Shopify page body. What must change there is listed in the pull request description, and those edits must be made separately in Shopify Admin after review.

## Release & Rollout Order

Keep the zip as the public download until `Install-EMILY-Workspace.exe` is reviewed, full-install tested (beyond `--verify-only`), and attached to the `v2026.12.16.22` GitHub release and its link returns 200. Only then should the installer be offered again. Do not publish or merge changes automatically.

## Install Usage

Download `EMILY-Workspace-Update-2026.12.16.22.zip`, extract it using **Extract All** (Shift+F10 or Applications key in File Explorer), open the extracted folder, select `Install-EMILY.ps1`, choose **Run with PowerShell**, press Yes on the administrator approval prompt, then follow the EMILY setup screens and enter your license key. Optional switches: `-NoLaunch`, `-SkipVoskDownload`, `-NoWakeWord`, `-NoShortcuts`, `-SkipTailscale`.

## Pull Request Workflow

`.github/workflows/pr-build-installer.yml` runs on `windows-latest` with read-only permissions and no secrets: downloads and verifies `v2026.12.16.22`, compiles `Install-EMILY-Workspace.exe` via `.NET Framework` `csc.exe` with `System.Windows.Forms.dll`, `System.IO.Compression.dll`, and `System.IO.Compression.FileSystem.dll`, runs `--verify-only` via `Start-Process -Wait -PassThru`, executes `tests/verify-downloads.ps1`, and uploads the built executable artifact for review.
