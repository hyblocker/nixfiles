{
  pkgs ? import <nixpkgs> { },
  refreshRate ? 60, # in Hz
  sampleRate ? 44100, # in Hz
  quantum ? 32, # PipeWire buffer size in frames
}:

let
  pname = "sdvx7";
  version = "2026071400";

  desktopItems = [
    (pkgs.makeDesktopItem {
      name = "sdvx7";
      desktopName = "SOUND VOLTEX ∇ Nabla";
      exec = "sdvx7";
      icon = "sdvx7";
      categories = [ "Game" ];
    })
    (pkgs.makeDesktopItem {
      name = "sdvx7-config";
      desktopName = "SDVX Config (SpiceCfg)";
      exec = "sdvx7 --config";
      icon = "settings";
      categories = [ "Settings" ];
    })
    (pkgs.makeDesktopItem {
      name = "sdvx7-asphyxia";
      desktopName = "Asphyxia Core (SDVX Server)";
      exec = "sdvx7 --server";
      icon = "network-server";
      categories = [ "Utility" ];
    })
  ];

  gameAio = pkgs.requireFile {
    name = "KFC-2026071400.7z";
    sha256 = "sha256-Ws2XjnFXW2WIEauQpVeyI+sQMQiCg8f/dy5LQgYWEys=";
    message = "Add all in one archive: nix-store --add-fixed sha256 KFC-2026071400.7z";
  };

  asphyxiaSrc = pkgs.fetchzip {
    url = "https://github.com/asphyxia-core/core/releases/download/v1.60a/asphyxia-core-linux-x64.zip";
    sha256 = "sha256-JAfiTWJwkRGH88sONxwk68wWLN4nZwa4UnsGnC0aj84=";
    stripRoot = false;
  };

  kfcPlugin = pkgs.fetchzip {
    url = "https://github.com/22vv0/asphyxia_plugins/releases/download/kfc-7.1.7-fork/kfc-7.1.7-fork.zip";
    sha256 = "sha256-s4L0YBiaYe5d/ZH8LCfNQ2GuobFfsrvlo79NQuUtKDU=";
    stripRoot = false;
  };

  spiceSrc = pkgs.fetchzip {
    url = "https://github.com/spice2x/spice2x.github.io/releases/download/26-06-28/spice2x-26-06-28-full.zip";
    sha256 = "sha256-9q9Efxgoxe0FQwHNBh35JZyK+9h8Rr1Dk0jflT4L4LU=";
    stripRoot = false;
  };

  gameData = pkgs.stdenv.mkDerivation {
    name = "${pname}-data-${version}";
    srcs = [
      gameAio
    ];
    nativeBuildInputs = [ pkgs.p7zip ];
    unpackPhase = ''
      mkdir extract_stage

      echo "Extracting game data..."

      7z x ${gameAio} -oextract_stage -y > /dev/null &
      U_PID=$!

      while kill -0 $U_PID 2>/dev/null; do
        SIZE=$(du -sh extract_stage | cut -f1)
        echo "Extracting game data, extracted $SIZE"
        sleep 5
      done

      wait $U_PID
      echo "Extraction complete"

      mkdir -p $out

      # If archive has exactly one top-level dir, flatten it
      TOPLEVEL=$(find extract_stage -mindepth 1 -maxdepth 1 | wc -l)
      if [ "$TOPLEVEL" -eq 1 ] && [ -d "$(find extract_stage -mindepth 1 -maxdepth 1)" ]; then
        TOPDIR=$(find extract_stage -mindepth 1 -maxdepth 1)
        cp -a "$TOPDIR"/. "$out"/
      else
        cp -a extract_stage/. "$out"/
      fi
    '';
    installPhase = "true";
  };
in
pkgs.buildFHSEnv {
  inherit pname;
  name = "${pname}-${version}";

  targetPkgs =
    pkgs: with pkgs; [
      glibcLocales
      winetricks
      wineWow64Packages.stableFull
      wineasio
      vulkan-loader
      vulkan-tools
      nodejs
      p7zip
      niri
      jq
      libGL
      pipewire.jack
      alsa-lib
      libx11
      libxext
      libxrender
      lndir
      fontconfig
      noto-fonts-cjk-sans
      ipafont
      ffmpeg
      libva
      libva-utils
      gst_all_1.gstreamer
      gst_all_1.gst-plugins-base
      gst_all_1.gst-plugins-good
      gst_all_1.gst-plugins-bad
      gst_all_1.gst-plugins-ugly
      gst_all_1.gst-libav
    ];

  extraInstallCommands = ''
    mkdir -p $out/share/applications
    ${pkgs.lib.concatMapStrings (item: ''
      cp ${item}/share/applications/* $out/share/applications/
    '') desktopItems}

    # install icon
    mkdir -p $out/share/icons/hicolor/512x512/apps
    cp ${./game-icon.png} $out/share/icons/hicolor/512x512/apps/sdvx7.png
  '';

  runScript = pkgs.writeShellScript "sdvx-launcher" ''
    export SDVX_HOME="$HOME/.local/share/sdvx-arcade"
    export SPICECFGPATH="$SDVX_HOME/spicetools.xml"
    export PULSE_LATENCY_MSEC=37
    export WINEARCH="win64"
    export WINEPREFIX="$SDVX_HOME/wine"
    # export WINEDLLOVERRIDES="dxgi,d3d9,d3d11,mfplat,evr,wineasio=n,b"
    export WINEDLLOVERRIDES="dxgi,d3d9,d3d11,mfplat,evr,wineasio=n,b;winealsa.drv=d"
    # export WINEDEBUG=-all
    export WINEDEBUG="''${WINEDEBUG:--all}"
    export DXVK_STATE_CACHE=1
    export DXVK_LOG_LEVEL=none
    export GST_PLUGIN_SYSTEM_PATH_1_0="${pkgs.gst_all_1.gstreamer.out}/lib/gstreamer-1.0:${pkgs.gst_all_1.gst-plugins-base}/lib/gstreamer-1.0:${pkgs.gst_all_1.gst-plugins-good}/lib/gstreamer-1.0:${pkgs.gst_all_1.gst-plugins-bad}/lib/gstreamer-1.0:${pkgs.gst_all_1.gst-plugins-ugly}/lib/gstreamer-1.0:${pkgs.gst_all_1.gst-libav}/lib/gstreamer-1.0"

    if ! command -v wine >/dev/null; then
      echo "ERROR: wine not found"
      exit 1
    fi

    # setup game shit
    mkdir -p "$SDVX_HOME/game/modules"
    CURRENT_LINK=$(readlink -f "$SDVX_HOME/game/modules/soundvoltex.dll" 2>/dev/null || echo "")
    if [ "$CURRENT_LINK" != "${gameData}/modules/soundvoltex.dll" ]; then
        echo "Game data is out of date. Updating symlinks..."
        find "$SDVX_HOME/game" -type l -delete
        lndir -silent "${gameData}" "$SDVX_HOME/game" > /dev/null 2>&1
    fi
    cp -f "${spiceSrc}/extras/linux/spice64.exe" "$SDVX_HOME/game/"
    cp -f "${spiceSrc}/extras/linux/spicecfg.exe" "$SDVX_HOME/game/"
    cp -f "${spiceSrc}/stubs/64/"*.dll "$SDVX_HOME/game/modules/"

    if [ ! -d "$SDVX_HOME/asphyxia" ]; then
      echo "Initializing mutable Asphyxia directory..."
      mkdir -p "$SDVX_HOME/asphyxia"
      mkdir -p "$SDVX_HOME/asphyxia/savedata"
      cp -a "${asphyxiaSrc}/." "$SDVX_HOME/asphyxia/"
      chmod -R u+rwX "$SDVX_HOME/asphyxia"
    fi

    if [ ! -d "$SDVX_HOME/asphyxia/plugins/sdvx@asphyxia" ]; then
      echo "Installing KFC plugin..."
      chown -R $USER:$USER "$SDVX_HOME/asphyxia/plugins"
      chmod -R u+rwX "$SDVX_HOME/asphyxia/plugins"
      mkdir -p "$SDVX_HOME/asphyxia/plugins/sdvx@asphyxia"
      cp -a "${kfcPlugin}/." "$SDVX_HOME/asphyxia/plugins/sdvx@asphyxia/"
      chmod -R u+rwX "$SDVX_HOME/asphyxia/plugins/sdvx@asphyxia"
    fi

    if [ ! -f "$WINEPREFIX/.sdvx-setup-done" ]; then
      echo "Setting up Wine prefix..."
      wineboot --init
      
      echo "Installing d3dcompiler..."
      winetricks -q d3dcompiler_43 d3dcompiler_46 d3dcompiler_47
      echo "Installing DXVK..."
      winetricks -q dxvk
      echo "Installing vkd3d..."
      winetricks -q vkd3d
      echo "Installing d3d9..."
      winetricks -q d3dx9 d3dx9_24 d3dx9_25 d3dx9_26 d3dx9_27 d3dx9_28 d3dx9_29 d3dx9_30 d3dx9_31 d3dx9_32 d3dx9_33 d3dx9_34 d3dx9_35 d3dx9_36 d3dx9_37 d3dx9_38 d3dx9_39 d3dx9_40 d3dx9_41 d3dx9_42 d3dx9_43
      echo "Installing fonts..."
      winetricks -q cjkfonts

      # setup WineASIO
      WINEASIO64_SO="${pkgs.wineasio}/lib/wine/x86_64-unix/wineasio64.dll.so"
      DEST64="$WINEPREFIX/drive_c/windows/system32/wineasio64.dll"
      ln -sf "$WINEASIO64_SO" "$DEST64"
      wine 'C:\windows\system32\regsvr32.exe' /s 'C:\windows\system32\wineasio64.dll'
      touch "$WINEPREFIX/.sdvx-setup-done"

    fi

    # script may invoke either asphyxia, spicecfg, wineasio settings (for latency tuning) or the game
    if [[ "$1" == "--server" ]]; then
      echo "Starting Asphyxia Core only..."
      cd "$SDVX_HOME/asphyxia"
      ./asphyxia-core
    elif [[ "$1" == "--wineasio" ]]; then
      echo "Starting wineasio-settings..."
      cd "$SDVX_HOME/game"
      pw-jack wineasio-settings
    elif [[ "$1" == "--wine" ]]; then
      shift
      wine "$@"
    elif [[ "$1" == "--config" ]]; then
      # for better compat temporarily set locale to japan
      export LANG="ja_JP.UTF-8"
      export LC_ALL="ja_JP.UTF-8"

      echo "Starting Spice Configuration..."
      cd "$SDVX_HOME/game"
      wine spicecfg.exe -cfgpath $SPICECFGPATH
      wineserver -w
      echo "spicecfg exited with code $?"
    else
      # for better compat temporarily set locale to japan
      export LANG="ja_JP.UTF-8"
      export LC_ALL="ja_JP.UTF-8"
      # Launch game
      MONITOR=$(niri msg -j outputs | jq -r 'keys | .[0]')
      ORIG_WIDTH=$(niri msg -j outputs | jq -r ".\"$MONITOR\".modes[0].width")
      ORIG_HEIGHT=$(niri msg -j outputs | jq -r ".\"$MONITOR\".modes[0].height")
      ORIG_RATE=$(niri msg -j outputs | jq -r ".\"$MONITOR\".modes[0].refresh_rate")

      restore_display() {
        niri msg output "$MONITOR" transform normal
        niri msg output "$MONITOR" mode "''${ORIG_WIDTH}x''${ORIG_HEIGHT}@''${ORIG_RATE}"
      }

      # force audio config to match game
      pw-metadata -n settings 0 clock.force-rate ${toString sampleRate}
      pw-metadata -n settings 0 clock.force-quantum ${toString quantum}

      niri msg output "$MONITOR" transform 90
      niri msg output "$MONITOR" mode 1920x1080@${toString (refreshRate * 1000)}

      cd "$SDVX_HOME/asphyxia"
      ./asphyxia-core > /dev/null 2>&1 &
      ASPHYXIA_PID=$!
      sleep 5

      echo "Launching SOUND VOLTEX ∇ Nabla..."
      cd "$SDVX_HOME/game"
      # pipe output into iconv as the game dumps CP932 (win32 Shift-JIS) to make the output utf8 and readable in terminal
      PIPEWIRE_RATE=${toString sampleRate} PIPEWIRE_LATENCY="${toString quantum}/${toString sampleRate}" pw-jack wine spice64.exe -cfgpath $SPICECFGPATH 2>&1 | iconv -f cp932 -t utf-8 -c &
      WINE_PID=$!
      wait $WINE_PID
      wineserver -w

      # game closed, kill asphyxia and restore displays
      kill $ASPHYXIA_PID
      restore_display

      # restore audio settings
      pw-metadata -n settings 0 clock.force-rate 0
      pw-metadata -n settings 0 clock.force-quantum 0
    fi
  '';
}
