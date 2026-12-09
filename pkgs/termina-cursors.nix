{
  lib,
  stdenvNoCC,
  fetchFromGitLab,
  fetchFromGitHub,
  python3,
  librsvg,
  xcursorgen,
  colorSchemes ? [
    "Termina-Night"
    "Termina-Morning"
  ],
}:

# Termina cursor themes:
# - Base set built from Simp1e (the capitaine successor) + pinned cursor-generator.
# - Classic Windows arrow (left_ptr), hand/pointer (hand), grab/grabbing (openhand,
#   closedhand, dnd-move), and ring spinners (left_ptr_watch, watch) built from
#   Win10OS-cursors and recolored to the exact Termina palettes.
stdenvNoCC.mkDerivation {
  pname = "termina-cursors";
  version = "0-unstable-2026-12-09";

  src = fetchFromGitLab {
    owner = "cursors";
    repo = "simp1e";
    rev = "f8f8f3c09dd0aa31cc9bc5499c683aad025984be";
    hash = "sha256-clBfwor+3GKHl+Vt98diHDlkCnC/UQfIkObsUkUO7eg=";
  };

  cursorGenerator = fetchFromGitLab {
    owner = "cursors";
    repo = "cursor-generator";
    rev = "dd4a730c4a45c73c580220658bd1f21f141f8a55";
    hash = "sha256-6qF0IWwsNYrMPLG48UH8zX7YETQh+XIqYyUkcOh8PNg=";
  };

  win10Src = fetchFromGitHub {
    owner = "yeyushengfan258";
    repo = "Win10OS-cursors";
    rev = "79d13bb90eb9346a40a2da5a1f5cb24cb919f256";
    hash = "sha256-fwnTC1jZl88orC4sBsMglmMlA2N1SlD/6qT5FBPpL4c=";
  };

  nativeBuildInputs = [
    (python3.withPackages (ps: [ ps.pillow ]))
    librsvg
    xcursorgen
  ];

  env.LC_ALL = "C.UTF-8";

  buildPhase = ''
        runHook preBuild

        # 1. Build base Simp1e themes
        rm -rf cursor-generator
        cp -a "$cursorGenerator" cursor-generator

        install -m 644 ${./Termina-Night.txt} src/color_schemes/Termina-Night.txt
        install -m 644 ${./Termina-Morning.txt} src/color_schemes/Termina-Morning.txt

        bash build.sh --include=cursors.svg,${lib.concatMapStringsSep "," (s: "${s}.txt") colorSchemes}

        # 2. Overlay Win10OS arrow, hand, grab, and ring spinners recolored to Termina palettes
        python3 - "$win10Src" ${lib.escapeShellArgs colorSchemes} <<'PY'
    import glob
    import os
    import re
    import subprocess
    import sys
    import xml.etree.ElementTree as ET

    win10_src = sys.argv[1]
    schemes = sys.argv[2:]

    # Map Win10OS cursor configs -> Simp1e primary cursor filenames
    WIN10_OVERRIDES = {
        "default": ["left_ptr"],
        "pointer": ["hand"],
        "openhand": ["openhand"],
        "dnd-move": ["closedhand", "dnd-move"],
        "progress": ["left_ptr_watch"],
        "wait": ["watch"],
    }

    NEEDED_SVGS = (
        ["default.svg", "pointer.svg", "openhand.svg", "dnd-move.svg"]
        + [f"progress-{i:02d}.svg" for i in range(1, 24)]
        + [f"wait-{i:02d}.svg" for i in range(1, 24)]
    )


    def parse_scheme(path):
        raw = {}
        with open(path, "r", encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if not line or ":" not in line:
                    continue
                k, v = line.split(":", 1)
                raw[k.strip()] = v.strip()

        def c(key, fallback):
            v = raw.get(key, fallback)
            return v if v.startswith("#") else f"#{v}"

        border = c("cursor_border", "1a1b26")
        bg = c("default_cursor_bg", "ffffff")
        q_bg = c("question_mark_bg", "2ac3de")
        return {
            "shadow": c("shadow", "1a1b26"),
            "border": border,
            "bg": bg,
            "hand_bg": c("hand_bg", bg),
            "spinner_fg1": q_bg,
            "spinner_fg2": c("spinner_fg2", border),
        }


    def set_fill(el, color):
        if "style" in el.attrib and "fill:" in el.attrib["style"]:
            el.attrib["style"] = re.sub(r"fill\s*:\s*[^;]+", f"fill:{color}", el.attrib["style"])
        else:
            el.attrib["fill"] = color


    def set_stroke(el, color):
        if "style" in el.attrib and "stroke:" in el.attrib["style"]:
            el.attrib["style"] = re.sub(r"stroke\s*:\s*[^;]+", f"stroke:{color}", el.attrib["style"])
        else:
            el.attrib["stroke"] = color


    def get_fill(el):
        if "style" in el.attrib:
            m = re.search(r"fill\s*:\s*([^;]+)", el.attrib["style"])
            if m:
                return m.group(1).strip().lower()
        return el.attrib.get("fill", "").strip().lower()


    def get_stroke(el):
        if "style" in el.attrib:
            m = re.search(r"stroke\s*:\s*([^;]+)", el.attrib["style"])
            if m:
                return m.group(1).strip().lower()
        return el.attrib.get("stroke", "").strip().lower()


    def has_filter(el):
        if el.attrib.get("filter"):
            return True
        if "filter:" in el.attrib.get("style", ""):
            return True
        return False


    def recolor_svg(src_path, dst_path, s):
        name = os.path.basename(src_path)
        tree = ET.parse(src_path)
        root = tree.getroot()

        def walk(el, in_filter=False):
            tag = el.tag.split("}")[-1]
            if tag in ("metadata", "defs", "namedview", "style"):
                return
            filt = in_filter or has_filter(el)
            fill = get_fill(el)
            stroke = get_stroke(el)

            if filt:
                if tag in ("path", "rect", "circle", "g"):
                    if fill not in ("none", ""):
                        set_fill(el, s["shadow"])
                    elif tag in ("path", "rect", "circle") and fill == "":
                        set_fill(el, s["shadow"])
                    if stroke not in ("none", ""):
                        set_stroke(el, s["shadow"])
            else:
                if name in ("pointer.svg", "openhand.svg", "dnd-move.svg"):
                    if fill in ("#fff", "#ffffff"):
                        set_fill(el, s["border"])
                    elif fill == "#141414":
                        set_fill(el, s["hand_bg"])
                elif name.startswith("progress") or name.startswith("wait"):
                    if stroke in ("#fff", "#ffffff"):
                        set_stroke(el, s["border"])
                    elif fill == "#141414":
                        set_fill(el, s["bg"])
                    elif fill == "#0078d7":
                        set_fill(el, s["spinner_fg2"])
                    elif fill == "#23e6fa":
                        set_fill(el, s["spinner_fg1"])
                else:
                    if stroke in ("#fff", "#ffffff", "#fefefe"):
                        set_stroke(el, s["border"])
                    if fill in ("#fff", "#ffffff", "#fefefe"):
                        set_fill(el, s["border"])
                    elif fill in ("#141414", "#151515", "#1a1a1a", "#000000", "#000"):
                        set_fill(el, s["bg"])

            for c in el:
                walk(c, filt)

        walk(root)
        tree.write(dst_path)


    sizes = [("x1", 32), ("x1_25", 40), ("x1_5", 48), ("x2", 64)]

    for scheme in schemes:
        palette = parse_scheme(f"src/color_schemes/{scheme}.txt")
        work = os.path.abspath(f"win10_build_{scheme}")
        svg_dir = os.path.join(work, "svg")
        os.makedirs(svg_dir, exist_ok=True)
        for d, _ in sizes:
            os.makedirs(os.path.join(work, d), exist_ok=True)

        for svg_name in NEEDED_SVGS:
            src_svg = os.path.join(win10_src, "src", "svg", svg_name)
            dst_svg = os.path.join(svg_dir, svg_name)
            recolor_svg(src_svg, dst_svg, palette)
            stem = svg_name[:-4]
            for d, px in sizes:
                out_png = os.path.join(work, d, f"{stem}.png")
                subprocess.run(
                    ["rsvg-convert", "-w", str(px), "-h", str(px), dst_svg, "-o", out_png],
                    check=True,
                )

        cursors_dir = os.path.abspath(os.path.join("built_themes", scheme, "cursors"))
        for win10_cfg, target_names in WIN10_OVERRIDES.items():
            cfg_path = os.path.join(win10_src, "src", "config", f"{win10_cfg}.cursor")
            for target_name in target_names:
                out_cursor = os.path.join(cursors_dir, target_name)
                if os.path.lexists(out_cursor):
                    os.remove(out_cursor)
                subprocess.run(
                    ["xcursorgen", "-p", work, cfg_path, out_cursor],
                    check=True,
                )
    PY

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
    description = "Termina cursors (${lib.concatStringsSep ", " colorSchemes})";
    homepage = "https://gitlab.com/cursors/simp1e";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
  };
}
