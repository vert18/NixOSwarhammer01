{ lib
, stdenv
, fetchurl
, autoPatchelfHook
, zlib
, ncurses
, libxml2
}:

let
  version = "0.2.6";
  host = "git.pika-os.com";
  repoPath = "general-packages/otr/releases/download";
  baseUrl = "https://${host}/${repoPath}/v${version}";
  part00 = fetchurl {
    url = "${baseUrl}/otr-x86_64-linux.tar.xz.00";
    curlOptsList = [ "-A" "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36" ];
    hash = "sha256-BXjF84IwCdHe2DPxiJ56uJFvSIkQguRnAhFVYfc7g8A=";
  };
  part01 = fetchurl {
    url = "${baseUrl}/otr-x86_64-linux.tar.xz.01";
    curlOptsList = [ "-A" "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36" ];
    hash = "sha256-RNr9UgC+P6qF8mOdxGZyTjWSj0PZ/AIOuzj3ZjQvIH8=";
  };
in
stdenv.mkDerivation {
  pname = "otr";
  inherit version;

  dontUnpack = true;

  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [ stdenv.cc.cc.lib zlib ncurses libxml2 ];

  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    cat "${part00}" "${part01}" | tar -xJf - -C "$out"

    mv "$out/lib/otr/llvm/bin/clang" "$out/lib/otr/llvm/bin/clang.real"
    cat > "$out/lib/otr/llvm/bin/clang" << 'WRAPPER'
#!/bin/sh
first=1
for arg in "$@"; do
  if [ "$first" = 1 ]; then
    set --
    first=0
  fi
  case "$arg" in
    -flto|-flto=*) ;;
    *) set -- "$@" "$arg" ;;
  esac
done
exec "$(dirname "$0")/clang.real" "$@"
WRAPPER
    chmod +x "$out/lib/otr/llvm/bin/clang"

    runHook postInstall
  '';
}
