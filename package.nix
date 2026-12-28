{ lib, stdenvNoCC }:

let
  uuid = (lib.importJSON ./extension/metadata.json).uuid;
in
stdenvNoCC.mkDerivation {
  pname = "app-folder-fix";
  version = "1";

  src = ./extension;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share/gnome-shell/extensions"
    cp -r . "$out/share/gnome-shell/extensions/${uuid}"
    runHook postInstall
  '';

  passthru.extensionUuid = uuid;

  meta = {
    description = "GNOME Shell extension that stops app folders from getting stuck between pages";
    homepage = "https://github.com/KaleniG/app-folder-fix";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
