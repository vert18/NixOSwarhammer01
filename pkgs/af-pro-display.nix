{ lib
, stdenv
, autoPatchelfHook
, makeWrapper
}:

stdenv.mkDerivation {
  pname = "af-pro-display";
  version = "1.0.0";

  dontUnpack = true;

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = [
    stdenv.cc.cc.lib
  ];

  installPhase = ''
    runHook preInstall
    install -Dm755 ${../bin/af-pro-display} $out/bin/af-pro-display
    wrapProgram $out/bin/af-pro-display \
      --prefix LD_LIBRARY_PATH : /run/opengl-driver/lib
    runHook postInstall
  '';
}

