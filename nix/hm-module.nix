# Home Manager module: install App Folder Fix and turn it on.
{ config, lib, pkgs, ... }:

let
  cfg = config.programs.app-folder-fix;
in
{
  options.programs.app-folder-fix = {
    enable = lib.mkEnableOption "App Folder Fix, which stops GNOME's app folders from getting stuck between pages";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ../package.nix { };
      defaultText = lib.literalExpression "pkgs.callPackage ./package.nix { }";
      description = "The App Folder Fix package.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];
    # Lists from several modules are concatenated, so this adds to the others.
    dconf.settings."org/gnome/shell".enabled-extensions = [ cfg.package.extensionUuid ];
  };
}
