{ lib
, stdenv
, pkg-config
, autoPatchelfHook
, makeWrapper
, lld
, otr
, zoolander
, gnutar
, xz
, gzip
, fontconfig
, libxkbcommon
, wayland
, pam
, libwebp
, libjpeg
}:

stdenv.mkDerivation rec {
  pname = "otter-greeter";
  version = "0.13.46";

  srcs = [
    ./otter-greeter-main.tar.gz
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
    pam
    libwebp
    libjpeg
  ];

  postUnpack = ''
    for d in otter-greeter otter-conf otter-config-types otter-desktop otter-geo otter-http otter-lua otter-rec otter-render otter-theme otter-tools-core otter-ui otter-utils otter-wayland; do
      if [ ! -d "$d" ]; then
        mv "$d"-* "$d"
      fi
    done
  '';

  patchPhase = ''
    runHook prePatch

    substituteInPlace otter-render/otr/font/family.otr \
      --replace-quiet "/usr/share/fonts/otter-shell/" "$out/share/otter-greeter/fonts/" \
      --replace-quiet "/usr/share/fonts/truetype/inter-vf/InterVariable.ttf" "$out/share/otter-greeter/fonts/DejaVuSans.ttf"

    runHook postPatch
  '';

  buildPhase = ''
    runHook preBuild

    export HOME="$TMPDIR"
    export LIBRARY_PATH="${lib.makeLibraryPath buildInputs}"
    export CPATH="${lib.makeSearchPathOutput "dev" "include" buildInputs}"
    export OTR_CDEPS_CACHE="${./otter-cdeps}"

    sh otter-render/otr/c-deps/fetch.sh

    mkdir -p otter-greeter/otr-out
    cd otter-greeter/otr-out

    otr build ../otr/main_daemon.otr --release-fast --cpu baseline \
      -I ${lib.getDev pam}/include -L ${lib.getLib pam}/lib \
      -o otter-greeterd

    otr build ../otr/ui/main.otr --release-fast --cpu baseline \
      -o otter-greeter-ui

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/bin" \
      "$out/share/otter-greeter/skel/otter-shell/layouts" \
      "$out/share/otter-greeter/skel/otter-shell/spacing" \
      "$out/share/otter-greeter/data"

    cp otter-greeterd otter-greeter-ui "$out/bin/"
    cp -r ../../otter-render/fonts "$out/share/otter-greeter/"
    cp ../data/otter-greeter.conf ../data/otter-greeter-hyprland.lua ../data/otter-greeter-zoolander.lua "$out/share/otter-greeter/data/"
    cp ../data/greeter-home/theme.conf ../data/greeter-home/otter-theme-gen.conf ../data/greeter-home/generated-colors.conf "$out/share/otter-greeter/skel/otter-shell/"
    cp ../data/greeter-home/layouts/current.conf "$out/share/otter-greeter/skel/otter-shell/layouts/"
    cp ../data/greeter-home/spacing/standard.conf "$out/share/otter-greeter/skel/otter-shell/spacing/"

    wrapProgram "$out/bin/otter-greeter-ui" \
      --chdir "$out/share/otter-greeter" \
      --set FONTCONFIG_FILE /etc/fonts/fonts.conf

    wrapProgram "$out/bin/otter-greeterd" \
      --prefix PATH : "$out/bin:${zoolander}/bin"

    runHook postInstall
  '';
}

