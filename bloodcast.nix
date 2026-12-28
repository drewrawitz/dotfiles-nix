{ bloodcast, pkgs }:

rec {
  blood = pkgs.fetchzip {
    stripRoot = false;
    url = "https://github.com/anomalyco/blood/releases/download/v0.0.23/blood-0.0.23-macos-arm64.tar.gz";
    hash = "sha256-O7WsaGCjfo3Yl3FoYuuBFymmwkMJB0lNHyCUg9hrvxg=";
  };

  bloodcastPackage = pkgs.writeShellScriptBin "bloodcast" ''
    set -eu
    export PATH="${blood}:/usr/bin:/bin:/usr/sbin:/sbin"
    export BLOODCAST_WORKSPACE="$HOME/www/bloodcast"
    export BLOODCAST_REVISION="${bloodcast.rev}"
    exec ${bloodcast}/bin/bloodcast "$@"
  '';
}
