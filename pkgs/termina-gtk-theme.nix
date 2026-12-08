# Termina GTK 3/4 theme. Vendored from Tokyonight-GTK-Theme (Fausto-Korpsvart,
# GPL-3.0-or-later), dark storm variant, renamed to Termina.
{ lib, stdenvNoCC }:

stdenvNoCC.mkDerivation {
  pname = "termina-gtk-theme";
  version = "1.0";

  src = ../gtk/Termina;

  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/themes/Termina
    cp -r . $out/share/themes/Termina
    runHook postInstall
  '';

  meta = {
    description = "Termina GTK theme";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
  };
}
