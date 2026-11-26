{
  lib,
  appimageTools,
  fetchurl,
  glib-networking,
  makeWrapper,
}:
let
  pname = "orca-slicer-bin";
  version = "2.5.2";
  desktopFile = "com.orcaslicer.OrcaSlicer.desktop";

  src = fetchurl {
    url = "https://github.com/OrcaSlicer/OrcaSlicer/releases/download/v${version}/OrcaSlicer_Linux_AppImage_Ubuntu2404_V${version}.AppImage";
    hash = "sha256-IvqIiE3sP9vSnpDLqZEvz/b7V6YLG9wabBicYaawqHA=";
  };

  contents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  # Keep the app running when the desktop launcher's helper exits.
  dieWithParent = false;

  extraPkgs =
    pkgs: with pkgs; [
      glib-networking
      gst_all_1.gst-libav
      gst_all_1.gst-plugins-bad
      gst_all_1.gst-plugins-base
      gst_all_1.gst-plugins-good
      libsoup_3
      webkitgtk_4_1
    ];

  extraInstallCommands = ''
    install -Dm444 ${contents}/${desktopFile} $out/share/applications/${desktopFile}
    substituteInPlace $out/share/applications/${desktopFile} \
      --replace-fail 'Exec=AppRun' 'Exec='"$out/bin/${pname}"
    cp -r --no-preserve=mode ${contents}/usr/share/icons $out/share/
    install -Dm444 ${contents}/OrcaSlicer.png \
      $out/share/icons/hicolor/256x256/apps/OrcaSlicer.png

    # Point WebKit at the NixOS CA bundle and GIO TLS backend.
    source ${makeWrapper}/nix-support/setup-hook
    wrapProgram $out/bin/${pname} \
      --set-default SSL_CERT_FILE /etc/ssl/certs/ca-bundle.crt \
      --prefix GIO_EXTRA_MODULES : ${glib-networking}/lib/gio/modules
  '';

  meta = {
    description = "Orca Slicer AppImage";
    homepage = "https://github.com/OrcaSlicer/OrcaSlicer";
    license = lib.licenses.agpl3Only;
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
