{
  description = "fearless main flake";

  nixConfig = {
    extra-substituters = [ "https://umbriel.cachix.org" "https://noctalia.cachix.org" ];
    extra-trusted-public-keys = [
      "umbriel.cachix.org-1:JfNq/2yg2S6D6z4Z2dVSZrZlDPQTKtexB6GAVLD98nw="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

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

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nixos-hardware, disko, helium, umbriel, noctalia, nixpkgs-unstable, home-manager, ... }@inputs:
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
          disko.nixosModules.disko
          ./disko-config.nix
          helium.nixosModules.default
          {
            nixpkgs.overlays = [ helium.overlays.default ];
            programs.helium = {
              enable = true;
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

      nixosConfigurations.framework16 = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs pkgs-unstable; };
        modules = [
          nixos-hardware.nixosModules.framework-16-amd-ai-300-series-nvidia
          inputs.umbriel.nixosModules.default
          ./hosts/framework16/default.nix
          helium.nixosModules.default
           {
             nixpkgs.overlays = [ helium.overlays.default ];
             programs.helium = {
               enable = true;
               flags = [ "--ozone-platform-hint=auto" ];
              };
            }
          
          home-manager.nixosModules.home-manager {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = { inherit inputs pkgs-unstable; };
            home-manager.backupFileExtension = "hm-backup";
            home-manager.users.fearless = import ./hosts/framework16/home.nix;
          }
        ];
      };
    };
}

