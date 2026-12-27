{ lib, pkgs, ... }:

let
  source = pkgs.fetchFromGitHub {
    owner = "drewrawitz";
    repo = "bloodcast";
    rev = "ecbc18aa5e2664da3b71448ae891a60083b8b9fa";
    hash = "sha256-z6RmffmkVxknELHp9EmVqDytTGOCIxGAr6Fzf2HaXxQ=";
  };
  blood = pkgs.fetchzip {
    url = "https://github.com/anomalyco/blood/releases/download/v0.0.23/blood-0.0.23-macos-arm64.tar.gz";
    hash = "sha256-O7WsaGCjfo3Yl3FoYuuBFymmwkMJB0lNHyCUg9hrvxg=";
  };

  # Run upstream's signing step as the user with access to the login keychain.
  install = pkgs.writeShellScript "install-bloodcast" ''
    set -euo pipefail
    export PATH="${blood}:/usr/bin:/bin:/usr/sbin:/sbin"
    app="$HOME/Applications/Bloodcast.app"
    cert="$HOME/Library/Application Support/Bloodcast/signing.pem"
    signing=adhoc
    if [[ -e "$cert" || -L "$cert" ]]; then
      signing=$(shasum -a 256 < "$cert")
    fi

    # Keep the build marker with the bundle, outside its signed contents.
    marker=dev.bloodcast.dotfiles
    inputs="${source} ${blood} $signing"
    if [[ -e "$app" || -L "$app" ]]; then
      if ! installed=$(xattr -p "$marker" "$app"); then
        echo "Move the unmanaged $app aside before installing Bloodcast." >&2
        exit 1
      fi
      if [[ "$installed" == "$inputs" ]] && codesign --verify --strict "$app"; then
        exit 0
      fi
      if pgrep -f "^$app/Contents/MacOS/Bloodcast" >/dev/null; then
        echo "Quit $app and rebuild to update Bloodcast." >&2
        exit 1
      fi
    fi

    mkdir -p "$HOME/Applications"
    work=$(mktemp -d "$HOME/Applications/.bloodcast.XXXXXX")
    trap 'rm -rf "$work"' EXIT
    cd "$work"
    cp -R ${source}/. .
    chmod -R u+w .
    make app
    xattr -w "$marker" "$inputs" build/Bloodcast.app
    if [[ -d "$app" ]]; then
      mv "$app" previous.app
    fi
    if ! mv build/Bloodcast.app "$app"; then
      [[ ! -d previous.app ]] || mv previous.app "$app"
      exit 1
    fi
  '';
in
{
  home.activation.installBloodcast = lib.mkIf pkgs.stdenv.hostPlatform.isAarch64 (
    lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      run ${install}
    ''
  );
}
