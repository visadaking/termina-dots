{
  lib,
  stdenvNoCC,
}:

# Termina cursor themes are shipped as prebuilt Xcursor themes in ../cursors so
# the white/lavender fill, navy outline, blue glow and ring spinners stay
# reproducible without the Nix build needing SVG tooling at rebuild time.
stdenvNoCC.mkDerivation {
  pname = "termina-cursors";
  version = "0-unstable-2026-12-19";

  src = ../cursors;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share/icons"
    cp -a Termina-Morning Termina-Night "$out/share/icons/"
    runHook postInstall
  '';

  meta = {
    description = "Termina cursors (Termina-Morning, Termina-Night)";
    homepage = "https://github.com/visadaking/termina-dots";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
  };
}
