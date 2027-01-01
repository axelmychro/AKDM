{
  lib,
  stdenvNoCC,
  makeWrapper,
  kdePackages,
  pkg,
  # override the below to false if not on wayland
  withWayland ? true,
  withLayerShellQt ? true,
}:
stdenvNoCC.mkDerivation (final: {
  name = "test-akdm";
  dontUnpack = true;

  sddm-wrapped = kdePackages.sddm.override {
    extraPackages =
      pkg.propagatedBuildInputs
      ++ lib.optionals withWayland [ kdePackages.qtwayland ]
      ++ lib.optionals withLayerShellQt [ kdePackages.layer-shell-qt ];
  };

  nativeBuildInputs = [ makeWrapper ];
  installPhase = ''
    makeWrapper ${final.sddm-wrapped}/bin/sddm-greeter-qt6 $out/bin/test-akdm \
      --suffix QML2_IMPORT_PATH ':' ${pkg}/share/sddm/themes/${pkg.pname}/components \
      --set QT_IM_MODULE qtvirtualkeyboard \
      --add-flags '--test-mode --theme ${pkg}/share/sddm/themes/${pkg.pname}'
  '';
})
