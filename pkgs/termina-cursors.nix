{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  python3,
  librsvg,
  xcursorgen,
  colorSchemes ? [
    "Termina-Night"
    "Termina-Morning"
  ],
}:

# Termina cursor themes (based on Win10OS-cursors, recolored to the Termina
# Tokyo Night Storm / Morning palette from Termina-Night.txt and Termina-Morning.txt).
stdenvNoCC.mkDerivation {
  pname = "termina-cursors";
  version = "0-unstable-2026-12-09";

  src = fetchFromGitHub {
    owner = "yeyushengfan258";
    repo = "Win10OS-cursors";
    rev = "79d13bb90eb9346a40a2da5a1f5cb24cb919f256";
    hash = "sha256-fwnTC1jZl88orC4sBsMglmMlA2N1SlD/6qT5FBPpL4c=";
  };

  nativeBuildInputs = [
    python3
    librsvg
    xcursorgen
  ];

  env.LC_ALL = "C.UTF-8";

  buildPhase = ''
        runHook preBuild

        install -m 644 ${./Termina-Night.txt} Termina-Night.txt
        install -m 644 ${./Termina-Morning.txt} Termina-Morning.txt

        python3 - ${lib.escapeShellArgs colorSchemes} <<'PY'
    import glob
    import os
    import re
    import shutil
    import subprocess
    import sys
    import xml.etree.ElementTree as ET

    EXTRA_ALIASES = [
        ("028006030e0e7ebffc7f7070c0600140", "sb_h_double_arrow"),
        ("03b6e0fcb3499374a867d041f52298f0", "dnd-no-drop"),
        ("0426c94ea35c87780ff01dc239897213", "watch"),
        ("043a9f68147c53184671403ffa811cc5", "col-resize"),
        ("048008013003cff3c00c801001200000", "vertical-text"),
        ("0876e1c15ff2fc01f906f1c363074c0f", "link"),
        ("08ffe1cb5fe6fc01f906f1c063814ccf", "copy"),
        ("08ffe1e65f80fcfdf9fff11263e74c48", "context-menu"),
        ("14fef782d02440884392942c11205230", "col-resize"),
        ("208530c400c041818281048008011002", "closedhand"),
        ("2870a09082c103050810ffdffffe0204", "row-resize"),
        ("38c5dff7c7b8962045400281044508d2", "bd_double_arrow"),
        ("50585d75b494802d0151028115016902", "fd_double_arrow"),
        ("5aca4d189052212118709018842178c0", "openhand"),
        ("9116a3ea924ed2162ecab71ba103b17f", "left_ptr_watch"),
        ("X_cursor", "x-cursor"),
        ("based_arrow_down", "sb_v_double_arrow"),
        ("based_arrow_up", "sb_v_double_arrow"),
        ("bd_double_arrow", "size_fdiag"),
        ("bottom_tee", "bottom_side"),
        ("c07385c7190e701020ff7ffffd08103c", "row-resize"),
        ("c7088f0f3e6c8088236ef8e1e3e70000", "bd_double_arrow"),
        ("clock", "watch"),
        ("cross_reverse", "cross"),
        ("diamond_cross", "cross"),
        ("dnd-ask", "help"),
        ("dnd-link", "alias"),
        ("dot", "default"),
        ("dot_box_mask", "dotbox"),
        ("dotbox", "fleur"),
        ("double_arrow", "sb_v_double_arrow"),
        ("draped_box", "dotbox"),
        ("ew-resize", "sb_h_double_arrow"),
        ("f41c0e382c94c0958e07017e42b00462", "zoom-in"),
        ("f41c0e382c97c0938e07017e42800402", "zoom-out"),
        ("fcf1c3c7cd4491d801f1e1c78f100000", "fd_double_arrow"),
        ("fd_double_arrow", "size_bdiag"),
        ("gumby", "help"),
        ("hand", "pointer"),
        ("icon", "dotbox"),
        ("kill", "pirate"),
        ("left_arrow", "left_ptr"),
        ("left_tee", "left_side"),
        ("ns-resize", "sb_v_double_arrow"),
        ("pointer-move", "dnd-move"),
        ("right_arrow", "right_ptr"),
        ("right_tee", "right_side"),
        ("sb_down_arrow", "down-arrow"),
        ("sb_left_arrow", "left-arrow"),
        ("sb_right_arrow", "right-arrow"),
        ("sb_up_arrow", "up-arrow"),
        ("size-bdiag", "fd_double_arrow"),
        ("size-fdiag", "bd_double_arrow"),
        ("size-hor", "sb_h_double_arrow"),
        ("size-ver", "sb_v_double_arrow"),
        ("target", "cross"),
        ("tcross", "crosshair"),
        ("top_left_arrow", "left_ptr"),
        ("top_tee", "top_side"),
        ("zoom_in", "zoom-in"),
        ("zoom_out", "zoom-out"),
    ]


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
            "question_bg": q_bg,
            "question_fg": c("question_mark_fg", border),
            "plus_bg": c("plus_bg", "9ece6a"),
            "plus_fg": c("plus_fg", border),
            "link_bg": c("link_bg", "bb9af7"),
            "link_fg": c("link_fg", border),
            "move_bg": c("move_bg", "e0af68"),
            "move_fg": c("move_fg", border),
            "context_bg": c("context_menu_bg", "7dcfff"),
            "context_fg": c("context_menu_fg", border),
            "forbidden_bg": c("forbidden_bg", bg),
            "forbidden_fg": c("forbidden_fg", "f7768e"),
            "magnifier_bg": c("magnifier_bg", bg),
            "magnifier_fg": c("magnifier_fg", border),
            "skull_bg": c("skull_bg", bg),
            "skull_eye": c("skull_eye", border),
            "spinner_fg1": q_bg,
            "spinner_fg2": c("spinner_fg2", border),
            "orange": "#ff9e64",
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

        if name == "pirate.svg":
            for el in root.iter():
                if el.tag.split("}")[-1] == "stop":
                    el.attrib["stop-color"] = s["skull_bg"]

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
                if name in ("zoom-in.svg", "zoom-out.svg"):
                    if tag == "path" and fill == "#151515":
                        set_fill(el, s["border"])
                    elif tag == "path" and fill == "#fff" and "855.38" in el.attrib.get("d", ""):
                        set_fill(el, s["bg"])
                    elif tag == "circle" and fill == "#151515":
                        set_fill(el, s["magnifier_bg"])
                    elif fill == "#fff":
                        set_fill(el, s["magnifier_fg"])
                elif name == "alias.svg":
                    if stroke in ("#fff", "#ffffff"):
                        set_stroke(el, s["border"])
                    elif fill == "#141414":
                        set_fill(el, s["bg"])
                    elif tag == "circle" and fill == "#fff":
                        set_fill(el, s["border"])
                    elif fill == "#0078d7":
                        set_fill(el, s["link_bg"])
                    elif fill == "#fff":
                        set_fill(el, s["link_fg"])
                elif name == "context-menu.svg":
                    if stroke in ("#fff", "#ffffff"):
                        set_stroke(el, s["border"])
                    elif fill == "#141414":
                        set_fill(el, s["bg"])
                    elif tag == "circle" and fill == "#fff":
                        set_fill(el, s["border"])
                    elif fill == "#0078d7":
                        set_fill(el, s["context_bg"])
                    elif fill == "#fff":
                        set_fill(el, s["context_fg"])
                elif name == "copy.svg":
                    if stroke in ("#fff", "#ffffff"):
                        set_stroke(el, s["border"])
                    elif fill == "#141414":
                        set_fill(el, s["bg"])
                    elif tag == "circle" and fill == "#fff":
                        set_fill(el, s["border"])
                    elif fill == "#1eb428":
                        set_fill(el, s["plus_bg"])
                    elif fill == "#fff":
                        set_fill(el, s["plus_fg"])
                elif name == "help.svg":
                    if stroke in ("#fff", "#ffffff"):
                        set_stroke(el, s["border"])
                    elif fill == "#141414":
                        set_fill(el, s["bg"])
                    elif tag == "circle" and fill == "#fff":
                        set_fill(el, s["border"])
                    elif fill == "#0078d7":
                        set_fill(el, s["question_bg"])
                    elif fill == "#fff":
                        set_fill(el, s["question_fg"])
                elif name in ("no-drop.svg", "dnd-no-drop.svg", "not-allowed.svg"):
                    if stroke in ("#fff", "#ffffff"):
                        set_stroke(el, s["border"])
                    elif tag == "circle" and fill in ("#fff", "#ffffff"):
                        set_fill(el, s["forbidden_bg"])
                        set_stroke(el, s["border"])
                        el.attrib["stroke-width"] = "1"
                    elif fill in ("#fff", "#ffffff"):
                        set_fill(el, s["border"])
                    elif fill == "#141414":
                        set_fill(el, s["bg"])
                    elif fill in ("#fa1919", "#dc1919", "#ed1515"):
                        set_fill(el, s["forbidden_fg"])
                elif name in ("pointer.svg", "openhand.svg", "dnd-move.svg"):
                    if fill in ("#fff", "#ffffff"):
                        set_fill(el, s["border"])
                    elif fill == "#141414":
                        set_fill(el, s["hand_bg"])
                elif name == "wayland-cursor.svg":
                    if tag == "circle" and fill == "#ffffff":
                        set_fill(el, s["border"])
                    elif fill == "#f67400":
                        set_fill(el, s["orange"])
                    elif tag == "path" and fill == "#ffffff":
                        set_fill(el, s["shadow"])
                elif name == "x-cursor.svg":
                    if fill in ("#fff", "#ffffff"):
                        set_fill(el, s["border"])
                    elif fill in ("#1a1a1a", "#141414"):
                        set_fill(el, s["bg"])
                    elif fill == "#f67400":
                        set_fill(el, s["orange"])
                elif name.startswith("progress") or name.startswith("wait"):
                    if stroke in ("#fff", "#ffffff"):
                        set_stroke(el, s["border"])
                    elif fill == "#141414":
                        set_fill(el, s["bg"])
                    elif fill == "#0078d7":
                        set_fill(el, s["spinner_fg2"])
                    elif fill == "#23e6fa":
                        set_fill(el, s["spinner_fg1"])
                elif name == "crosshair.svg":
                    if stroke in ("#fff", "#ffffff"):
                        set_stroke(el, s["border"])
                    elif tag == "path" and fill == "":
                        set_fill(el, s["bg"])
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

    for scheme in sys.argv[1:]:
        palette = parse_scheme(f"{scheme}.txt")
        work = os.path.abspath(f"build_{scheme}")
        svg_dir = os.path.join(work, "svg")
        os.makedirs(svg_dir, exist_ok=True)
        for d, _ in sizes:
            os.makedirs(os.path.join(work, d), exist_ok=True)

        for src_svg in sorted(glob.glob("src/svg/*.svg")):
            base = os.path.basename(src_svg)
            dst_svg = os.path.join(svg_dir, base)
            recolor_svg(src_svg, dst_svg, palette)
            stem = base[:-4]
            for d, px in sizes:
                out_png = os.path.join(work, d, f"{stem}.png")
                subprocess.run(
                    ["rsvg-convert", "-w", str(px), "-h", str(px), dst_svg, "-o", out_png],
                    check=True,
                )

        theme_dir = os.path.abspath(os.path.join("built_themes", scheme))
        cursors_dir = os.path.join(theme_dir, "cursors")
        os.makedirs(cursors_dir, exist_ok=True)

        for cur_cfg in sorted(glob.glob("src/config/*.cursor")):
            cur_name = os.path.splitext(os.path.basename(cur_cfg))[0]
            subprocess.run(
                ["xcursorgen", "-p", work, cur_cfg, os.path.join(cursors_dir, cur_name)],
                check=True,
            )

        with open("src/cursorList", "r", encoding="utf-8") as f:
            for line in f:
                parts = line.strip().split()
                if len(parts) == 2:
                    link_name, target = parts
                    dst = os.path.join(cursors_dir, link_name)
                    if not os.path.lexists(dst):
                        os.symlink(target, dst)

        for link_name, target in EXTRA_ALIASES:
            dst = os.path.join(cursors_dir, link_name)
            if not os.path.lexists(dst):
                os.symlink(target, dst)

        with open(os.path.join(theme_dir, "index.theme"), "w", encoding="utf-8") as f:
            f.write(f'[Icon Theme]\nName="{scheme}"\n')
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
    homepage = "https://github.com/yeyushengfan258/Win10OS-cursors";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
  };
}
