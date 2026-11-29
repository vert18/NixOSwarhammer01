{ lib
, stdenv
, pkg-config
, autoPatchelfHook
, makeWrapper
, lld
, otr
, gnutar
, xz
, gzip
, fontconfig
, libxkbcommon
, wayland
, inter
}:

stdenv.mkDerivation rec {
  pname = "zoolander-settings";
  version = "0.13.54";

  srcs = [
    ./zoolander-settings.tar.gz
    ./otter-libs/otter-conf.tar.gz
    ./otter-libs/otter-config-types.tar.gz
    ./otter-libs/otter-desktop.tar.gz
    ./otter-libs/otter-geo.tar.gz
    ./otter-libs/otter-http.tar.gz
    ./otter-libs/otter-lua.tar.gz
    ./otter-libs/otter-rec.tar.gz
    ./otter-libs/otter-render.tar.gz
    ./otter-libs/otter-theme.tar.gz
    ./otter-libs/otter-tools-core.tar.gz
    ./otter-libs/otter-ui.tar.gz
    ./otter-libs/otter-utils.tar.gz
    ./otter-libs/otter-wayland.tar.gz
  ];

  sourceRoot = ".";

  nativeBuildInputs = [ pkg-config autoPatchelfHook makeWrapper lld otr gnutar xz gzip ];
  buildInputs = [
    stdenv.cc.cc.lib
    fontconfig
    libxkbcommon
    wayland
  ];

  postUnpack = ''
    for d in zoolander-settings otter-conf otter-config-types otter-desktop otter-geo otter-http otter-lua otter-rec otter-render otter-theme otter-tools-core otter-ui otter-utils otter-wayland; do
      if [ ! -d "$d" ]; then
        mv "$d"-* "$d"
      fi
    done
  '';

  patchPhase = ''
    runHook prePatch

    substituteInPlace otter-render/otr/font/family.otr \
      --replace-quiet "/usr/share/fonts/otter-shell/" "$out/share/zoolander-settings/fonts/" \
      --replace-quiet "/usr/share/fonts/truetype/inter-vf/InterVariable.ttf" "$out/share/zoolander-settings/fonts/DejaVuSans.ttf"

    runHook postPatch
  '';

  buildPhase = ''
    runHook preBuild

    export HOME="$TMPDIR"
    export OTR_CDEPS_CACHE="${./otter-cdeps}"

    sh otter-render/otr/c-deps/fetch.sh

    mkdir -p zoolander-settings/otr-out
    cd zoolander-settings/otr-out
    otr build ../otr/main.otr --release-fast --cpu baseline -o zoolander-settings

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/bin" "$out/share/icons" "$out/share/zoolander-settings"
    cp zoolander-settings "$out/bin/"
    cp -r ../data/applications "$out/share/"
    cp -r ../data/icons/hicolor "$out/share/icons/"
    cp -r ../../otter-render/fonts "$out/share/zoolander-settings/"

    wrapProgram "$out/bin/zoolander-settings" \
      --chdir "$out/share/zoolander-settings" \
      --set FONTCONFIG_FILE /etc/fonts/fonts.conf
    
    runHook postInstall
  '';
  
}

