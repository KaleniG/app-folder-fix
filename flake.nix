{
  description = "app-folder-fix: stops GNOME's app folders from getting stuck between pages";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAll = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAll (pkgs: rec {
        app-folder-fix = pkgs.callPackage ./package.nix { };
        default = app-folder-fix;
      });

      overlays.default = final: _prev: {
        app-folder-fix = final.callPackage ./package.nix { };
      };

      # programs.app-folder-fix.enable = true;  → installed and turned on
      homeManagerModules.default = import ./nix/hm-module.nix;

      checks = forAll (pkgs: {
        build = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
        shellcheck = pkgs.runCommand "app-folder-fix-shellcheck" { nativeBuildInputs = [ pkgs.shellcheck ]; } ''
          shellcheck -S warning ${./tests}/*.sh
          touch $out
        '';
      });
    };
}
