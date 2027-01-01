{ assets }:
{
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (lib)
    pipe
    flatten
    flip
    elem
    assertMsg
    mkIf
    mkEnableOption
    mkOption
    literalExpression
    ;
  inherit (lib.types)
    enum
    attrsWith
    path
    attrs
    package
    ;
  inherit (lib.strings) removeSuffix;
  inherit (lib.attrsets)
    attrNames
    attrValues
    mapAttrs
    filterAttrs
    ;
  inherit (lib.filesystem) listFilesRecursive;

  users = attrNames config.users.users;
  configs = pipe (listFilesRecursive ../configs) [
    (map baseNameOf)
    (map (removeSuffix ".conf"))
  ];

  # TODO: Pass gitRev somehow? (maybe like quickshell?)
  #       this is done this way to be independent of the flake
  akdm = pkgs.callPackage ./package.nix { inherit assets; };
  cfg = config.services.displayManager.akdm;
  akdm' = cfg.package'; # silent with configuration applied
in
{
  options.services.displayManager.akdm = {
    enable = mkEnableOption "Arknights and Endfield themed SDDM.";

    package = mkOption {
      type = package;
      default = akdm;
      description = "AKDM package to use.";
    };
    theme = mkOption {
      type = enum configs;
      default = "default";
      example = "amiya";
      description = "The builtin theme to use.";
    };
    wayland = mkOption {
      type = attrs;
      default = {
        enable = !config.services.xserver.enable;
        # NOTE: Default configured by the plasma6 NixOS module as well.
        #       Setting it to kwin will prevent issues with mouse cursors
        #       not appearing on minimal installs that
        #       do not install the enable plasma6 suite.
        compositor = "kwin";
      };
    };
    backgrounds = mkOption {
      type = attrsWith {
        placeholder = "image";
        elemType = path;
      };
      default = { };
      example = literalExpression ''
        {
          reze = pkgs.fetchurl {
            name = "hana.jpg";
            url = "https://cdn.donmai.us/original/b8/a2/__reze_chainsaw_man_drawn_by_busuttt__b8a2fd187890a40b9d293dacbd6da2b0.jpg";
            hash = "sha256-xF/1Rx/x4BLaj0mA8rWa67cq/+K6NdkOcCAB7R11+M0=";
          };
          kokomi = "/images/kokomi/kokomi96024.png";
          boring = "''${pkgs.gnome-backgrounds}/share/backgrounds/gnome/symbolic-d.png";
        }
      '';
      description = "Attrset containing drvs or absolute path to wallpapers.";
    };
    profileIcons = mkOption {
      type = attrsWith {
        placeholder = "image";
        elemType = path;
      };
      default = { };
      example = literalExpression ''
        {
          # <username> = <path / drv>
          kokomi = "/images/kokomi/kokomi96024.png";
          rexies = fetchurl {
            url = "https://upload-os-bbs.hoyolab.com/upload/2021/09/22/84300862/129d3f6ded12d26d20ea4e4fa3e098d7_9177972037247649366.jpg";
            hash = ""
          };
        }
      '';
      description = "Attrset containing username and profile image map,";
    };
    settings = mkOption {
      type = attrs;
      default = { };
      example = literalExpression ''
        {
            "LoginScreen.LoginArea.Avatar" = {
              shape = "circle";
              active-border-color = "#ffcfce";
            };
            "LoginScreen" = {
              background = "hana.jpg";
            };
            "LockScreen" = {
              background = "kokomi96024.png";
            };
        }
      '';
      description = ''
        Attrset containing silent sddm configuration.
        These settings overwrite the defaults set by the theme.
        See https://github.com/uiriansan/SilentSDDM/wiki/Options.
      '';
    };
    package' = mkOption {
      internal = true;
      readOnly = true;
      visible = false;
      default = cfg.package.override {
        inherit (cfg) theme;
        extraBackgrounds = attrValues cfg.backgrounds;
        theme-overrides = cfg.settings;
      };
      description = "AKDM package with configuration applied. INTERNAL USE ONLY!";
    };
    profileIcons' = mkOption {
      internal = true;
      readOnly = true;
      visible = false;
      default = cfg.profileIcons;
      apply = flip pipe [
        (filterAttrs (
          user: _:
          assertMsg (elem user users) "services.displayManager.akdm.profileIcons: '${user}' is not a valid user"
        ))
        (mapAttrs (
          user: icon: [
            "f+ /var/lib/AccountsService/users/${user}  0600 root root -  [User]\\nIcon=/var/inputs.lib/AccountsService/icons/${user}\\n"
            "L+ /var/lib/AccountsService/icons/${user}  -    -    -    -  ${icon}"
          ]
        ))
        attrValues
        flatten
      ];
      description = "Converts profileIcons attrset into systemd tmpfiles expressions.";
    };
  };
  config = mkIf cfg.enable {
    environment.systemPackages = [
      akdm'
      akdm'.test
    ];
    qt.enable = true;
    systemd.services.display-manager.enable = true;
    services.displayManager.sddm = {
      inherit (cfg) wayland;
      enable = lib.mkDefault true;
      package = lib.mkDefault pkgs.kdePackages.sddm;
      theme = "akdm";
      # requires reboot to take effect
      extraPackages = akdm'.propagatedBuildInputs;
      # required for styling the virtual keyboard
      settings.General = {
        GreeterEnvironment = "QML2_IMPORT_PATH=${akdm'}/share/sddm/themes/akdm/components/,QT_IM_MODULE=qtvirtualkeyboard";
        InputMethod = "qtvirtualkeyboard";
      };
    };
    fonts.packages = [
      (pkgs.callPackage ./fonts.nix { })
    ];
    # setup profile pictures
    systemd.tmpfiles.rules = mkIf (cfg.profileIcons != { }) cfg.profileIcons';
  };
}
