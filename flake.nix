{
  description = "dotfiles";

  inputs = {
    # Use `github:NixOS/nixpkgs/nixpkgs-26.05-darwin` to use Nixpkgs 26.05.
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
    # Use `github:nix-darwin/nix-darwin/nix-darwin-26.05` to use Nixpkgs 26.05.
    nix-darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    # Pinned for Homebrew 7.0.4 and newer cask syntax.
    nix-homebrew.url = "github:zhaofengli/nix-homebrew/c11cccfdd36dd69b5323d70d354b2853379c2426";

    bloodcast = {
      url = "github:drewrawitz/bloodcast/main";
      flake = false;
    };

    skillshare.url = "github:runkids/skillshare";
    skillshare.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, bloodcast, nix-darwin, nix-homebrew, home-manager, nixpkgs, skillshare }:
    let
      # The one username line to change if this isn't your machine.
      # bootstrap.sh offers to rewrite this for you if your macOS username differs.
      user = "drewrawitz";
      inherit (import ./bloodcast.nix {
        inherit bloodcast;
        pkgs = nixpkgs.legacyPackages.aarch64-darwin;
      }) blood bloodcastPackage;
    in
    {
      packages.aarch64-darwin.bloodcast = bloodcastPackage;

      darwinConfigurations."mac" = nix-darwin.lib.darwinSystem {
        specialArgs = { inherit user; };
        modules = [
          ./configuration.nix
          { nixpkgs.overlays = [ skillshare.overlays.default ]; }  # adds pkgs.skillshare
          nix-homebrew.darwinModules.nix-homebrew
          home-manager.darwinModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = { inherit user blood bloodcastPackage; };
            home-manager.users.${user} = import ./home.nix;
          }
        ];
      };
    };
}
