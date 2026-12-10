# kwin-rectangle: macOS Rectangle-style window placement for KWin (halves, thirds,
# two-thirds, quarters, ...) by keyboard. Not in nixpkgs.
#
# Patched so that:
#   - no shortcut has a default key: dotfiles.plasma binds the ones it uses, and the
#     script's own Ctrl+Meta defaults would collide with them;
#   - six full-height columns exist (for an ultrawide), which the script lacks: its
#     "sixths" are a 3x2 grid.
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:
stdenvNoCC.mkDerivation {
  pname = "kwin-rectangle";
  version = "1.5.0-unstable-2026-08-26";

  src = fetchFromGitHub {
    owner = "acristoffers";
    repo = "kwin-rectangle";
    rev = "7096e66169e2df817c1c7cc98d5fb546d748524c";
    hash = "sha256-uhAoKeATRjksdtpTlw67KY4r/J+JPFK2hnPd+tWrvIE=";
  };

  postPatch = ''
    substituteInPlace contents/code/main.js \
      --replace-fail "shortcut = 'Ctrl+Meta+' + shortcut" "shortcut = '''"
    for i in 1 2 3 4 5 6; do
      echo "shortcut('Column Sixth: ($i)', ''', $((i - 1)), 1, 1, 1, 6)" >>contents/code/main.js
    done
  '';

  dontBuild = true;
  installPhase = ''
    runHook preInstall
    dir=$out/share/kwin/scripts/kwin-rectangle
    mkdir -p $dir
    cp -r metadata.json contents $dir/
    runHook postInstall
  '';

  meta = {
    description = "Rectangle-style window placement shortcuts for KWin";
    homepage = "https://github.com/acristoffers/kwin-rectangle";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
  };
}
