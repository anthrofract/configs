# configs

![](https://i0.wp.com/globalpragmatica.com/wp-content/uploads/2010/10/Mandelbrot.jpeg)

My personal configs for NixOS, KDE Plasma, Neovim, Tmux, Ghostty, Nushell, and more.

## NixOS setup

Hosts are installed over the network with [nixos-anywhere](https://github.com/nix-community/nixos-anywhere), driven from a machine that already has this repo. The host's [disko](https://github.com/nix-community/disko) config partitions the target, so **its disks are wiped**.

### Requirements

- On the installing machine: this repo and the YubiKey, which decrypts the secrets.
- A host config in `hosts/<host>/` with its disko layout and `hardware.nix`.
- The repo pushed to GitHub. The target gets a fresh clone of `origin`.

### Flash the installer

Plug in a USB drive, then run:

```sh
just flash-minimal-iso
```

This downloads the latest NixOS minimal ISO, verifies its checksum, and asks which USB drive to erase and flash.

### Boot the target

Boot the target from the USB drive, then run these on its console:

```bash
nmtui              # Wi-Fi only
sudo passwd root   # nixos-anywhere asks for this once
ip -4 addr         # note the IP
```

### Install

On the installing machine:

```sh
just install-anywhere <host> <ip>
```

This sets up the host's SSH key, wipes the target's disks, copies the repo to `~/projects/configs/default`, installs the host's system, then reboots.

### After the first boot

1. Log in with the password from `initialHashedPassword` in `config/secrets.nix`.
2. If the host was installed before, delete its old node in the Tailscale admin console. Then run `sudo tailscale up`.
3. Set the host's `syncthing.id` under `config.machines` in `config/secrets.nix` to the output of `syncthing device-id --home ~/.config/syncthing`.
4. Run `just encrypt` and push up the changes.

## Gimle: ephemeral offline system

Gimle is a live system for sensitive offline work. Networking, Bluetooth, and audio are disabled, and nothing persists after shutdown. It boots into the Hyprland desktop with Dux, and includes YubiKey and OpenPGP tools, KeePassXC, and Sparrow.

Plug in a USB drive, then build the ISO and flash it:

```sh
just flash-gimle-iso
```
