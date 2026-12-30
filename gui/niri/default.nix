{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:

{
  nixpkgs.overlays = [ inputs.niri.overlays.niri ];
  programs.niri.package = pkgs.niri-unstable;

  programs.niri.enable = true;
  environment.variables = {
    NIXOS_OZONE_WL = "1";
    XDG_MENU_PREFIX = "plasma-"; # fixes dolphin not finding mime-types
    QT_QPA_PLATFORM = "wayland;xcb";
  };
  qt = {
    enable = true;
    platformTheme = "kde";
    style = "breeze";
  };
  environment.systemPackages = with pkgs; [
    wl-clipboard
    wayland-utils
    libsecret
    cage
    gamescope
    xwayland-satellite-unstable
    playerctl
    brightnessctl
    fuzzel
    mako # notification daemon

    qt6.qtwayland
    qt5.qtwayland

    gnome-themes-extra
    kdePackages.breeze
    adwaita-qt
    adwaita-qt6
    adwaita-icon-theme
  ];

  # darkmode
  programs.dconf = {
    enable = true;
    profiles.user.databases = [
      {
        settings = {
          "org/gnome/desktop/interface" = {
            color-scheme = "prefer-dark";
            gtk-theme = "Adwaita-dark";
          };
        };
      }
    ];
  };
  environment.etc = {
    "xdg/gtk-3.0/settings.ini".text = ''
      [Settings]
      gtk-application-prefer-dark-theme=1
    '';
    "xdg/gtk-4.0/settings.ini".text = ''
      [Settings]
      gtk-application-prefer-dark-theme=1
    '';
    "xdg/kdeglobals".text = ''
      [General]
      ColorScheme=BreezeDark

      [KDE]
      LookAndFeelPackage=org.kde.breezedark.desktop
    '';
  };

  # polkit systemd setup https://yalter.github.io/niri/Important-Software.html#authentication-agent
  security.polkit.enable = true;
  # disable niri flake polkit agent
  systemd.user.services.niri-flake-polkit.enable = false;

  systemd.user.services.polkit-gnome-authentication-agent-1 = {
    description = "polkit-gnome authentication agent";
    partOf = [ "graphical-session.target" ];
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
      Restart = "on-failure";
      RestartSec = 1;
    };
  };

  # pls boot into niri on cold boot :3
  services.displayManager.defaultSession = "niri";

  services.gnome.gnome-keyring.enable = true;
  security.pam.services.login.enableGnomeKeyring = true;
  security.pam.services.sddm.enableGnomeKeyring = true;
  security.pam.services.niri.enableGnomeKeyring = true;
  programs.seahorse.enable = true;
  programs.ssh.askPassword = lib.mkForce "${pkgs.gnome-flashback}/libexec/seahorse/ssh-askpass";

  # Give SDDM permission to read LUKS password for autologin
  systemd.services.display-manager.serviceConfig.KeyringMode = "inherit";

  xdg = {
    autostart.enable = true;
    menus.enable = true;
    mime.enable = true;
    icons.enable = true;
    portal = {
      enable = true;
      extraPortals = [
        pkgs.xdg-desktop-portal-gtk
      ];
      config = {
        common = {
          default = [ "gtk" ];
        };
        niri = {
          default = [ "gtk" ];
          "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
          "org.freedesktop.impl.portal.ScreenCast" = [ "gnome" ];
          "org.freedesktop.impl.portal.Screenshot" = [ "gnome" ];
          "org.freedesktop.impl.portal.Settings" = [
            "gtk"
          ];
          "org.freedesktop.impl.portal.OpenURI" = [ "gtk" ];
        };
      };
    };
  };

  imports = [
    ./noctalia.nix
  ];

  home-manager.users.lux =
    { pkgs, ... }:
    {
      gtk = {
        enable = true;
        theme = {
          name = "Adwaita-dark";
          package = pkgs.gnome-themes-extra;
        };
        gtk3.extraConfig = {
          gtk-application-prefer-dark-theme = 1;
        };
        gtk4.extraConfig = {
          gtk-application-prefer-dark-theme = 1;
        };
      };

      qt = {
        enable = true;
        platformTheme.name = "kde";
        style.name = "breeze";
      };

      dconf.settings."org/gnome/desktop/interface" = {
        color-scheme = "prefer-dark";
      };
      home.pointerCursor = {
        enable = true;
        package = pkgs.adwaita-icon-theme;
        name = "Adwaita";
        size = 24;
        gtk.enable = true;
        x11.enable = true;
      };
      gtk.gtk2.force = true;

      # gtk apps crash when u open kde shit ????
      xdg.configFile."kded6rc" = {
        force = true;
        text = ''
          [Module-gtkconfig]
          autoload=false

          [PlasmaBrowserIntegration]
          shownCount=4
        '';
      };

      programs.niri = {
        settings = {
          includes = [ ./niri-config.kdl ];
          cursor = {
            theme = "Adwaita";
            size = 24;
          };
          xwayland-satellite = {
            enable = true;
            path = "${pkgs.xwayland-satellite-unstable}/bin/xwayland-satellite";
          };
        };
      };
    };
}
