{
  lib,
  appimageTools,
  fetchurl,
  glib-networking,
  makeWrapper,
  withNvidiaGLWorkaround ? false,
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

    # AppRun's automatic Zink setup assumes an FHS path for Mesa's EGL manifest.
    # Use the host driver path when enabling the nixpkgs NVIDIA workaround.
    source ${makeWrapper}/nix-support/setup-hook
    wrapperArgs=(
      --set-default ZINK_DISABLE_OVERRIDE 1
      --set-default __EGL_EXTERNAL_PLATFORM_CONFIG_DIRS /run/opengl-driver/share/egl/egl_external_platform.d
      --set-default SSL_CERT_FILE /etc/ssl/certs/ca-bundle.crt
      --prefix GIO_EXTRA_MODULES : ${glib-networking}/lib/gio/modules
      ${lib.optionalString withNvidiaGLWorkaround ''
        --set __GLX_VENDOR_LIBRARY_NAME mesa
        --set __EGL_VENDOR_LIBRARY_FILENAMES /run/opengl-driver/share/glvnd/egl_vendor.d/50_mesa.json
        --set MESA_LOADER_DRIVER_OVERRIDE zink
        --set GALLIUM_DRIVER zink
        --set WEBKIT_DISABLE_DMABUF_RENDERER 1
        --set WEBKIT_DISABLE_COMPOSITING_MODE 1
      ''}
    )
    wrapProgram "$out/bin/${pname}" "''${wrapperArgs[@]}"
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
