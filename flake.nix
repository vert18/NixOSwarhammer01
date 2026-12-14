{
  description = "fearless main flake";

  nixConfig = {
    extra-substituters = [ "https://umbriel.cachix.org" ];
    extra-trusted-public-keys = [ "umbriel.cachix.org-1:JfNq/2yg2S6D6z4Z2dVSZrZlDPQTKtexB6GAVLD98nw=" ];
  };
    
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    # ADD THE DISKO INPUT COMPONENT HERE
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # 1. ADD HELIUM TO INPUTS
    helium = {
      url = "github:oxcl/nix-flake-helium-browser";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    umbriel.url = "github:noctalia-dev/umbriel";
    noctalia.url = "github:noctalia-dev/noctalia";

    luciole = {
      url = "github:noctalia-dev/luciole/cachix";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Add the weekly pre-compiled index database
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };    
  };  

  outputs = { self, nixpkgs, disko, helium, umbriel, noctalia, nixpkgs-unstable, home-manager, ... }@inputs:
    let
      system = "x86_64-linux";
      pkgs-unstable = import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
      };
    in
    {
    nixosConfigurations.warhammer = nixpkgs.lib.nixosSystem {
      specialArgs = { inherit inputs pkgs-unstable; };
      modules = [
        # IMPORT THE DISKO MODULE AND YOUR DISKO TARGET FILE HERE
        disko.nixosModules.disko
        ./disko-config.nix

        # 3. ADD THE HELIUM MODULE AND CONFIGURATION
        helium.nixosModules.default
        {
        nixpkgs.overlays = [ helium.overlays.default ];
          programs.helium = {
            enable = true;
            # Optional flags (e.g., for Wayland support)
            # flags = [ "--ozone-platform-hint=auto" ];
            flags = [ 
              "--ozone-platform=x11"
              "--force-device-scale-factor=1.5" 
              ];
            };
          }
        
        ./configuration.nix
        home-manager.nixosModules.home-manager {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.extraSpecialArgs = { inherit inputs pkgs-unstable; };
          home-manager.backupFileExtension = "hm-backup";
          home-manager.users.fearless = import ./home.nix;
        }
      ];
    };
  };
}
