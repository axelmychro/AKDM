{ stdenv, ... }:
stdenv.mkDerivation {
  pname = "fonts";
  version = "dummy";

  src = ../fonts;
  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/fonts/opentype
    mkdir -p $out/share/fonts/truetype
    install -Dm644 $src/go/*.ttf -t $out/share/fonts/truetype
    runHook postInstall
  '';
}
