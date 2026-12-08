{

  description = "Nix configuration for VZ's machines";

  nixConfig = {
    extra-substituters = [ "https://vzstless-flake.cachix.org" ];
    extra-trusted-public-keys = [
      "vzstless-flake.cachix.org-1:BxShzFfr0XRLOwvZS9gcBZ6uehdAIugIDV050f+Ovac="
    ];
  };

  inputs = {

    # disko is a decalarative disk partition and formatting tool
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # firefox in nixpkgs always has a lower version so use flake-firefox-nightly instead
    firefox.url = "github:nix-community/flake-firefox-nightly";

    # nh, yet another nix helper
    nh.url = "github:nix-community/nh";

    # niri as a window manager
    niri.url = "github:sodiboo/niri-flake";

    # lsp for nix
    nixd.url = "github:nix-community/nixd";

    # nixpkgs url
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # nixvim, a neovim configured using nix
    nixvim.url = "github:nix-community/nixvim";

    # noctalia-shell for niri
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs"; # this line is optional, prevents downloading two versions of nixpkgs but disables cache
    };

    # Nix User Repo
    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # personal NUR repo (provides nixosModules.openuuyc)
    nur-repo = {
      url = "github:VZstless/NUR-repo";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # treefmt is using for formatting this flake
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      nur,
      nur-repo,
      ...
    }:

    let
      lib = nixpkgs.lib;
      osModules = import ./modules { inherit lib; };
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      eachSystem = lib.genAttrs systems;
      mkPkgs = system: import inputs.nixpkgs { inherit system; };
      mkTreefmt = system: inputs.treefmt-nix.lib.evalModule (mkPkgs system) ./treefmt.nix;
    in
    {
      formatter = eachSystem (system: (mkTreefmt system).config.build.wrapper);

      checks = eachSystem (system: {
        formatting = (mkTreefmt system).config.build.check self;
      });

      nixosConfigurations.Aineias = nixpkgs.lib.nixosSystem {

        system = "x86_64-linux";

        specialArgs = {
          inherit inputs;
          inherit osModules;
        };

        modules = [
          inputs.disko.nixosModules.disko
          ./hosts/Aineias
          {
            nixpkgs.overlays = [
              inputs.niri.overlays.niri
              inputs.nixd.overlays.default
              inputs.nur.overlays.default
            ];
          }
          nur-repo.nixosModules.openuuyc
          {
            services.openuuyc.enable = true;
            services.openuuyc.vkms.enable = true;
          }
          {
            nix.settings.trusted-users = [ "vzstless" ];
          }
        ];
      };

    };
}
