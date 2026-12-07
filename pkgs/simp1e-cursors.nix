{
  lib,
  stdenvNoCC,
  fetchFromGitLab,
  python3,
  librsvg,
  xcursorgen,
  colorSchemes ? [
    "Simp1e-Tokyo-Night-Storm"
    "Simp1e-Tokyo-Night-White"
  ],
}:

# Simp1e cursor theme (capitaine successor).
# Built from the upstream simp1e source + pinned cursor-generator submodule.
# `colorSchemes` are upstream color scheme names from src/color_schemes, except
# "Simp1e-Tokyo-Night-White" which is our white take on the storm scheme and is
# dropped into the source tree before building. All of them are installed so
# they can be picked in system settings.
stdenvNoCC.mkDerivation {
  pname = "simp1e-cursors";
  version = "0-unstable-2024-10-11";

  src = fetchFromGitLab {
    owner = "cursors";
    repo = "simp1e";
    rev = "f8f8f3c09dd0aa31cc9bc5499c683aad025984be";
    hash = "sha256-clBfwor+3GKHl+Vt98diHDlkCnC/UQfIkObsUkUO7eg=";
  };

  # pinned by simp1e at the rev above (git submodule)
  cursorGenerator = fetchFromGitLab {
    owner = "cursors";
    repo = "cursor-generator";
    rev = "dd4a730c4a45c73c580220658bd1f21f141f8a55";
    hash = "sha256-6qF0IWwsNYrMPLG48UH8zX7YETQh+XIqYyUkcOh8PNg=";
  };

  nativeBuildInputs = [
    (python3.withPackages (ps: [ ps.pillow ]))
    librsvg
    xcursorgen
  ];

  env.LC_ALL = "C.UTF-8";

  buildPhase = ''
    runHook preBuild

    # populate the pinned cursor-generator submodule (build.sh then skips git submodule update)
    # (fetchFromGitLab strips the archive root, so $cursorGenerator is the tree itself)
    rm -rf cursor-generator
    cp -a "$cursorGenerator" cursor-generator

    # local scheme that isn't upstream
    install -m 644 ${./Simp1e-Tokyo-Night-White.txt} src/color_schemes/Simp1e-Tokyo-Night-White.txt

    # build only the requested color schemes (right-handed cursors.svg template)
    bash build.sh --include=cursors.svg,${lib.concatMapStringsSep "," (s: "${s}.txt") colorSchemes}

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/share/icons"
    for theme in ${lib.escapeShellArgs colorSchemes}; do
      cp -a "built_themes/$theme" "$out/share/icons/"
    done
    runHook postInstall
  '';

  meta = {
    description = "Simp1e cursors (${lib.concatStringsSep ", " colorSchemes})";
    homepage = "https://gitlab.com/cursors/simp1e";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
  };
}
