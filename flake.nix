{
  description = "Arknights (and Endfield) themes on top of SilentSDDM on top of SDDM.";

  inputs = {
    assets = {
      url = "github:axelmychro/assets";
      flake = false;
    };
    devel.url = "github:axelmychro/devel";
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
  };

  outputs =
    {
      self,
      assets,
      devel,
      nixpkgs,
      ...
    }:
    let
      system_architecture = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system_architecture};

      dev = devel.lib.mkDevel {
        src = self;

        extra_hooks.qmlformat = {
          enable = true;

          name = "qmlformat";
          entry = "${pkgs.kdePackages.qtdeclarative}/bin/qmlformat -i";
          files = "\\.qml$";
        };
      };
    in
    {
      inherit (dev) checks formatter devShells;

      nixosModules =
        let
          akdm = nixpkgs.lib.modules.importApply ./nix/module.nix { inherit assets; };
        in
        {
          inherit akdm;
          default = akdm;
        };

      packages.${system_architecture} = rec {
        inherit (default) test;

        default = pkgs.callPackage ./nix/package.nix {
          inherit assets;
          # accurate versioning based on git rev for non tagged releases
          gitRev = self.rev or self.dirtyRev or "unknown";
        };

        # NOTE: Please use the nixosModule instead.
        #       this is preserved for historical and educational reasons.
        # TEST: With `nix run .#default.test` or `nix run .#example.test`.
        example =
          # declare aditional backgrounds
          #let
          #  zero-bg = pkgs.fetchurl {
          #    url = "https://www.desktophut.com/files/kV1sBGwNvy-Wallpaperghgh2Prob4.mp4";
          #    hash = "sha256-VkOAkmFrK9L00+CeYR7BKyij/R1b/WhWuYf0nWjsIkM=";
          #  };
          #in
          default.override {
            # one of configs/*.conf
            theme = "default";

            # use the additional backggrounds
            #extraBackgrounds = [ zero-bg ];

            # override options set by the conf file
            #theme-overrides = {
            #  # Available options: https://github.com/uiriansan/SilentSDDM/wiki/Options
            #  "LoginScreen.LoginArea.Avatar" = {
            #    shape = "circle";
            #    active-border-color = "#ffcfce";
            #  };
            #  "LoginScreen" = {
            #    background = "${zero-bg.name}";
            #  };
            #  "LockScreen" = {
            #    background = "${zero-bg.name}";
            #  };
            #};
          };
      };
    };
}
