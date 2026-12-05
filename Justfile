set shell := ["nu", "-c"]

host := `hostname`
minimal-iso := "/tmp/nixos-minimal-x86_64-linux.iso"
repo-link := ".local/state/configs"

[script('nu')]
default:
  match (uname | get kernel-name) {
    "Linux" => { just switch },
    "Darwin" => { just darwin-switch },
    _ => { print "Unsupported OS"; exit 1 }
  }

fmt:
  fd -e nix -X nixfmt

# Decrypt only missing or outdated files with this host's key, so sudo is needed only when the config changed
[script('nu')]
decrypt:
  glob config/*.age | each {|f|
    let plain = $f | str replace '.age' ''
    if not ($plain | path exists) or (ls $plain).modified.0 < (ls $f).modified.0 {
      # A failed decrypt would leave an empty file, so write to a temporary one first
      let tmp = mktemp --tmpdir-path config
      sudo rage --decrypt --identity /etc/ssh/ssh_host_ed25519_key $f | save --force $tmp
      mv --force $tmp $plain
    }
  } | ignore

# Encrypt to every host key. Touch the plaintext afterwards so decrypt sees it as up to date
[script('nu')]
encrypt:
  let recipients = glob hosts/*/ssh_host_ed25519_key.pub | each {|key| [--recipients-file $key] } | flatten
  glob config/*.nix | each {|f|
    rage --armor ...$recipients --output ($f ++ ".age") $f
    touch $f
  } | ignore

# Re-encrypt every secret to the current host keys
[script('nu')]
rekey:
  let recipients = glob hosts/*/ssh_host_ed25519_key.pub | each {|key| [--recipients-file $key] } | flatten
  glob "{config,secrets}/*.age" | each {|f|
    let tmp = mktemp --tmpdir
    sudo rage --decrypt --identity /etc/ssh/ssh_host_ed25519_key $f | rage --encrypt --armor ...$recipients --output $tmp
    mv --force $tmp $f
  } | ignore

[script('nu')]
link:
  let current = jj workspace root --ignore-working-copy | str trim
  let default = jj workspace root --name default --ignore-working-copy | str trim
  if $current != $default {
    error make { msg: $"Must be run from the default workspace: ($default)" }
  }
  let link = $env.HOME | path join '{{repo-link}}'
  mkdir ($link | path dirname)
  ln -sfn $default $link

test: decrypt link
  nh os test path:. -H {{host}}

build: decrypt
  nh os build path:. -H {{host}}

build-remote builder="valhalla": decrypt
  nh os build path:. -H {{host}} --build-host {{builder}} --use-substitutes

switch: decrypt link
  nh os switch path:. -H {{host}}

switch-remote builder="valhalla": decrypt link
  nh os switch path:. -H {{host}} --build-host {{builder}} --use-substitutes

boot: decrypt link
  nh os boot path:. -H {{host}}

deploy target: decrypt
  nh os switch path:. -H {{target}} --target-host {{target}} --use-substitutes

deploy-boot target: decrypt
  nh os boot path:. -H {{target}} --target-host {{target}} --use-substitutes
  ssh -t {{target}} sudo systemctl reboot

update: decrypt
  nix flake update

darwin-switch: decrypt link
  nh darwin switch path:. -H {{host}}

[script('nu')]
download-minimal-iso:
  let url = "https://channels.nixos.org/nixos-unstable/latest-nixos-minimal-x86_64-linux.iso"
  let expected = curl --fail --silent --location $"($url).sha256" | split row " " | first
  curl --fail --location --output {{minimal-iso}} $url
  if (sha256sum {{minimal-iso}} | split row " " | first) != $expected {
    rm {{minimal-iso}}
    error make { msg: "The downloaded ISO doesn't match its published checksum, try again" }
  }

[script('nu')]
_pick-usb:
  let drive = lsblk --json --bytes --nodeps --output PATH,SIZE,MODEL,TRAN,DISK-SEQ | from json | get blockdevices
    | where tran == "usb" and size > 0
    | input list --display {|d| $"($d.path)  ($d.size | into filesize)  ($d.model)" } "Erase and flash which USB drive?"
  if $drive != null {
    print --stderr $"Selected: ($drive.path)  ($drive.size | into filesize)  ($drive.model)"
    print $"/dev/disk/by-diskseq/($drive.disk-seq)"
  }

[positional-arguments]
[script('nu')]
flash iso device:
  def main [iso: path, device: path] {
    sudo -v
    pv $iso | sudo dd $"of=($device)" bs=4M iflag=fullblock oflag=dsync conv=nocreat status=none
  }

[script('nu')]
flash-minimal-iso: download-minimal-iso
  let device = just _pick-usb | str trim
  if $device != "" { just flash {{minimal-iso}} $device }

[script('nu')]
flash-gimle-iso:
  let device = just _pick-usb | str trim
  if $device == "" { return }
  sudo -v
  just decrypt
  nix build path:.#nixosConfigurations.gimle.config.system.build.isoImage
  just flash $"result/(nix eval --raw path:.#nixosConfigurations.gimle.config.image.filePath)" $device

[script('nu')]
install-anywhere host target: decrypt
  let files = mktemp --directory
  let host_key = $"($files)/etc/ssh/ssh_host_ed25519_key"
  mkdir ($host_key | path dirname)
  ssh-keygen -q -t ed25519 -N "" -f $host_key
  let public_key = open --raw $"($host_key).pub" | split row " " | first 2 | str join " "
  $"($public_key)\n" | save --force hosts/{{host}}/ssh_host_ed25519_key.pub
  just rekey
  let home = $"($files)/home/($env.USER)"
  let origin = jj git remote list | parse "{name} {url}" | where name == "origin" | get url.0
  let repo = "projects/configs/default"
  mkdir ($"($home)/($repo)" | path dirname)
  chmod 700 $home
  jj git clone --colocate $origin $"($home)/($repo)"
  mkdir ($"($home)/{{repo-link}}" | path dirname)
  ln -s $"/home/($env.USER)/($repo)" $"($home)/{{repo-link}}"
  let ok = try {
    nix run nixpkgs#nixos-anywhere -- --flake path:.#{{host}} --target-host root@{{target}} --extra-files $files --chown $"/home/($env.USER)" 1000:100
    true
  } catch { false }
  rm --recursive $files
  if not $ok { exit 1 }
