{
  description = "nix-darwin and home-manager configurations for satoshiyamamoto/dotfiles";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Phase 5: stow replaced by home-manager (modules/home). Paired with
    # nixpkgs the same way nix-darwin is, so each host gets the home-manager
    # that matches its channel.
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/preview.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # Keys match `scutil --get LocalHostName` -- not `hostname -s`, which can
  # differ in case -- so `darwin-rebuild switch --flake <this directory>` needs
  # no host argument.
  outputs =
    inputs@{
      home-manager,
      nix-darwin,
      nixpkgs,
      ...
    }:
    let
      mkDarwin =
        darwin: hm: hostModule:
        darwin.lib.darwinSystem {
          specialArgs = { inherit inputs; };
          modules = [
            hostModule
            hm.darwinModules.home-manager
            ./modules/darwin/environment.nix
            ./modules/darwin/home-manager.nix
            ./modules/darwin/homebrew.nix
            ./modules/darwin/system.nix
            ./modules/darwin/rex.nix
          ];
        };

      # Linux hosts run home-manager on its own over a distribution's Nix, so
      # only the platform-neutral core plus the Linux glue applies. useGlobalPkgs
      # is a nix-darwin notion; here the unfree list goes straight into pkgs.
      mkHome =
        system: hostModule:
        home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfreePredicate =
              pkg: builtins.elem (nixpkgs.lib.getName pkg) (import ./lib/unfree.nix);
          };
          extraSpecialArgs = { inherit inputs; };
          modules = [
            hostModule
            ./modules/home
            ./modules/home/linux.nix
          ];
        };
    in
    {
      # The Linux installer roots the system daemon independently of user generations.
      packages.x86_64-linux.tailscale = nixpkgs.legacyPackages.x86_64-linux.tailscale;

      # Keys are "$USER@$(hostname -s)", one of the names `home-manager switch
      # --flake <this directory>` tries on its own.
      homeConfigurations = {
        "satoshi_yamamoto@devcontainer01" = mkHome "x86_64-linux" ./hosts/linux/devcontainer01.nix;
      };

      darwinConfigurations = {
        "CA-20040831" = mkDarwin nix-darwin home-manager ./hosts/darwin/CA-20040831.nix;
        "CA-20040386" = mkDarwin nix-darwin home-manager ./hosts/darwin/CA-20040386.nix;
      };
    };
}
