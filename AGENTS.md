# Project instructions

## Repository structure

- `flake.nix` automatically imports every `.nix` file under `config/`, `modules/`, and `packages/`. Do not place scratch files, backups, fixtures, or standalone Nix expressions in those directories.
- Everything under `home/` is deployed to the corresponding path in the user's home directory using live out-of-store symlinks. Do not place unrelated artifacts in this directory; edits to existing files may take effect without a rebuild.
- Keep platform boundaries explicit. Shared modules belong in `flake.commonModules` and must evaluate on both NixOS and nix-darwin. Platform-specific options belong in `flake.nixosModules` or `flake.darwinModules`.
- Treat `hosts/*/hardware.nix` as generated, machine-specific configuration. Put deliberate host configuration in the host's `default.nix` or a reusable module unless the task specifically requires regenerating hardware configuration. Disko declares host disks, so regenerate with `--no-filesystems`.
- This repository uses an allowlist `.gitignore`. When adding a new top-level file or directory, add the corresponding exception to `.gitignore`.

## Local configuration

- `config/secrets.nix` is generated from the tracked `config/secrets.nix.age` and is intentionally gitignored.
- Before evaluating the main flake, ensure the plaintext file exists with `just decrypt` and use an explicit `path:.` flake reference so Nix includes it.
- Prefer the matching Just recipe when one exists; recipes that evaluate the main flake handle decryption.
- If a task explicitly changes `config/secrets.nix`, run `just encrypt` so the tracked encrypted file is updated.

## Remote builds

When not on valhalla, build x86_64-linux outputs there if `ssh -o BatchMode=yes -o ConnectTimeout=5 valhalla true` succeeds; otherwise build locally and say so. Use `just build-remote` for system configurations and add `--store ssh-ng://valhalla --eval-store auto` to `nix build`.

## Updating the flake

When asked to update the flake, follow these steps. If an update, package build, or configuration build fails, stop and report the error and suggested fixes. Do not attempt fixes unless asked.

Follow these instructions directly and efficiently. Stay focused on the update; avoid unnecessary research, codebase inspection, or rediscovery of documented conventions. Apply the same guidance to delegated tasks.

1. Run `jj git fetch`, then inspect the working-copy change (`@`). If it is both empty and has no description, stay on the current change. Otherwise, run `jj new` to start a new change on top of `@`.
2. Check upstream online for any version-pinned flake inputs in `flake.nix` (such as release tags) and update them to the latest version on their existing release channel. Stop if an update cannot be determined reliably.
3. Run `just update` (which runs `nix flake update`).
4. Check upstream online and update all pinned software under `packages/` to the latest version on its existing release channel. Edit the package Nix files, updating versions, URLs, revisions, and source/dependency hashes for all platforms. Stop if an update cannot be determined reliably.
5. After both flake-input and local-package updates, if the working-copy diff is empty, stop and report that there are no updates; do not build or commit.
6. Build all version-changed local packages supported on the current platform with `nix build --no-link path:.#<package>`, then run `just build`, following "Remote builds". Report any packages that could not be built. Do not activate the configuration.
7. If the required builds succeed, describe the change as "Update flake".
8. Compare the pre-update and post-update configurations and write a self-contained HTML report named `<hostname>-flake-<YYYY-MM-DD>.html`. When running as a `sesh` task agent, save it in the task root (`~/tasks/<task-id>/`); otherwise, use `~/Downloads/`. Use a readable, responsive layout with links to each application section.
   - Start with a version overview, including all user-facing package changes, additions, and removals. Put breaking changes, required actions, and security impacts near the top.
   - Group components of the same application and identify supplying inputs where verified. Omit dependency-only changes unless they have a notable user-facing impact.
   - Read and link upstream release notes covering the old-to-new version range. Briefly explain concrete features, behavior changes, and fixes for each changed package, prioritizing relevance to this configuration. Give major releases more detail.
   - End with a table of changed flake inputs showing old and new revisions, with links to upstream comparisons where available.
9. Open the report in my default browser (`xdg-open` on Linux, `open` on macOS). Stop at the open command. Do not use Browser Relay or any other browser automation to open or verify the report. Keep the chat reply brief: link to the local report and flag anything that needs my attention rather than repeating the report.
