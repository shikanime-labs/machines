{
  adw-gtk3,
  fetchFromGitHub,
  fprintd,
  gnome-desktop,
  gobject-introspection,
  gsettings-desktop-schemas,
  kde-material-you-colors,
  kdePackages,
  lib,
  python3,
  qt6,
  quickshell,
  runCommand,
  stdenvNoCC,
  writeText,
  xkeyboard_config,
}:

let
  pythonEnv = python3.withPackages (
    ps: with ps; [
      click
      google-auth
      kde-material-you-colors
      loguru
      materialyoucolor
      numpy
      opencv4
      pillow
      pygobject3
      requests
      tqdm
    ]
  );
  activate = writeText "activate" ''
    _OLD_PATH="$PATH"
    PATH="${pythonEnv}/bin:${kdePackages.plasma-workspace}/bin:$PATH"
    deactivate() {
      PATH="$_OLD_PATH"
      unset _OLD_PATH
    }
  '';
  virtualEnv = runCommand "dots-hyprland-venv" { } ''
    mkdir -p $out/bin
    ln -s ${activate} $out/bin/activate
  '';
in
stdenvNoCC.mkDerivation {
  buildInputs = [
    kdePackages.kirigami
    kdePackages.syntax-highlighting
    qt6.qt5compat
    qt6.qtimageformats
    qt6.qtmultimedia
    qt6.qtpositioning
    qt6.qtsvg
    qt6.qtwayland
  ];
  dontBuild = true;
  dontPatchShebangs = true;
  dontWrapQtApps = true;
  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/dots-hyprland
    cp -r dots/.config/hypr/hyprland $out/share/dots-hyprland/hypr
    cp -r dots/.config/matugen $out/share/dots-hyprland/matugen
    cp -r dots/.config/quickshell/ii $out/share/dots-hyprland/quickshell
    rm -r $out/share/dots-hyprland/hypr/{colors.lua,env.lua,execs.lua,services,shellOverrides}
    makeQtWrapper ${lib.getExe quickshell} $out/bin/qs \
      --prefix GI_TYPELIB_PATH : ${lib.makeSearchPath "lib/girepository-1.0" [ gnome-desktop ]} \
      --prefix XDG_DATA_DIRS : ${adw-gtk3}/share:${gsettings-desktop-schemas}/share/gsettings-schemas/${gsettings-desktop-schemas.name} \
      --set ILLOGICAL_IMPULSE_VIRTUAL_ENV ${virtualEnv}
    runHook postInstall
  '';
  meta = {
    description = "Material You desktop shell for Hyprland";
    homepage = "https://github.com/end-4/dots-hyprland";
    license = lib.licenses.gpl3Only;
    mainProgram = "qs";
    platforms = lib.platforms.linux;
  };
  nativeBuildInputs = [
    gobject-introspection
    qt6.wrapQtAppsHook
  ];
  pname = "dots-hyprland";
  postPatch = ''
    substituteInPlace dots/.config/hypr/hyprland/keybinds.lua \
      --replace-fail 'killall ydotool qs quickshell; qs -c $qsConfig &' 'systemctl --user restart quickshell.service'
    substituteInPlace dots/.config/quickshell/ii/modules/common/Config.qml \
      --replace-fail '"Google Sans Flex"' '"Rubik"' \
      --replace-fail '"Space Grotesk"' '"Hanken Grotesk"' \
      --replace-fail '"kcmshell6 kcm_bluetooth"' '"XDG_CURRENT_DESKTOP=GNOME gnome-control-center bluetooth"' \
      --replace-fail '"kcmshell6 kcm_users"' '"XDG_CURRENT_DESKTOP=GNOME gnome-control-center system users"' \
      --replace-fail '"kitty -1 --hold=yes fish -i -c '"'passwd'"'"' '"ghostty -e passwd"' \
      --replace-fail '"org.kde.dolphin", "kitty",]' '"org.gnome.Nautilus", "com.mitchellh.ghostty"]' \
      --replace-fail '"org.kde.dolphin", "kitty", "cmake-gui"]' '"org.gnome.Nautilus", "com.mitchellh.ghostty"]' \
      --replace-fail '"plasma-systemmonitor --page-name Processes"' '"gnome-system-monitor"' \
      --replace-fail 'network: "kcmshell6 kcm_networkmanagement"' 'network: "XDG_CURRENT_DESKTOP=GNOME gnome-control-center wifi"' \
      --replace-fail 'networkEthernet: "kcmshell6 kcm_networkmanagement"' 'networkEthernet: "XDG_CURRENT_DESKTOP=GNOME gnome-control-center network"' \
      --replace-fail 'terminal: "kitty -1"' 'terminal: "ghostty"'
    substituteInPlace dots/.config/quickshell/ii/modules/common/panels/lock/LockContext.qml \
      --replace-fail 'id: pam' 'id: pam; config: "quickshell"'
    substituteInPlace dots/.config/quickshell/ii/modules/common/panels/lock/pam/fprintd.conf \
      --replace-fail pam_fprintd.so ${fprintd}/lib/security/pam_fprintd.so
    substituteInPlace dots/.config/quickshell/ii/services/HyprlandXkb.qml \
      --replace-fail /usr/share/X11/xkb ${xkeyboard_config}/etc/X11/xkb
    substituteInPlace dots/.config/quickshell/ii/scripts/colors/generate_colors_material.py \
      --replace-fail primary_paletteKeyColor primaryPaletteKeyColor
  '';
  src = fetchFromGitHub {
    fetchSubmodules = true;
    hash = "sha256-ChdFh2FaLUeMCAyUVfPSJGaUrGWFhyWCivVG6/nz2Cc=";
    owner = "end-4";
    repo = "dots-hyprland";
    rev = "cbd6bd02f80547431d0e68b095f1d3ae4aeab201";
  };
  version = "0-unstable-2026-12-06";
}
