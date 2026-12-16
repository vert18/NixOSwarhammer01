{
  inputs,
  pkgs,
  pkgs-unstable,
  config,
  lib,
  ...
}:

{
  home.username = "fearless";
  home.homeDirectory = "/home/fearless";
  home.stateVersion = "26.11";

  imports = [
    inputs.umbriel.homeModules.default
    inputs.noctalia.homeModules.default
    inputs.nix-index-database.homeModules.nix-index
    inputs.luciole.homeModules.default
  ];

  programs.umbriel.enable = false;
  programs.noctalia.enable = false;
  programs.luciole.enable = true;

  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      xdg-desktop-portal-wlr
    ];
    config.common = {
      default = [ "gtk" ];
      "org.freedesktop.impl.portal.Screenshot" = [ "wlr" ];
      "org.freedesktop.impl.portal.ScreenCast" = [ "wlr" ];
    };
  };

  # Dotfiles (Nix-store sourced so they work immediately without cloning repo to laptop yet)
  xdg.configFile = {
    "umbriel/config.toml".source = ../../dotfiles/umbriel/umbriel-config.toml;
    "noctalia/config.toml".source = ../../dotfiles/noctalia/noctalia-config.toml;
    "yazi/yazi.toml".source = ../../dotfiles/yazi/yazi.toml;

    "qt5ct/qt5ct.conf".text = ''
      [Appearance]
      style=adwaita-dark
    '';
    "qt6ct/qt6ct.conf".text = ''
      [Appearance]
      style=adwaita-dark
    '';
    "dolphinrc".text = ''
      [UiSettings]
      ColorScheme=BreezeDark
    '';
    "kdeglobals".text = ''
      [Colors:View]
      BackgroundNormal=30,30,30
      BackgroundAlternate=40,40,40
      ForegroundNormal=255,255,255
      ForegroundLink=41,128,185
      ForegroundVisited=127,140,141
      [Colors:Window]
      BackgroundNormal=30,30,30
      ForegroundNormal=255,255,255
      [Colors:Button]
      BackgroundNormal=45,45,45
      ForegroundNormal=255,255,255
      [Colors:Selection]
      BackgroundNormal=14,112,192
      ForegroundNormal=255,255,255
      [Colors:Header]
      BackgroundNormal=35,35,35
      ForegroundNormal=255,255,255
    '';
  };

  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

  home.packages = with pkgs; [
    # Terminal & CLI
    fzf
    eza
    bat
    btop
    fastfetch
    wl-clipboard
    libnotify
    nix-search-tv
    alsa-utils # Gives you speaker-test & alsamixer

    # File Managers & Utilities
    doublecmd
    yazi
    flameshot
    grim
    slurp
    networkmanagerapplet
    lxqt.lxqt-policykit
    pkgs-unstable.oculante
    xdg-utils
    ffmpeg
    poppler-utils
    p7zip
    unrar
    unzip

    # Browsers & Communication
    firefox
    protonmail-desktop
    freetube
    (pkgs.discord.override {
      unwrappedDiscord = pkgs.discord.unwrappedDiscord.overrideAttrs (prev: {
        postInstall = (prev.postInstall or "") + ''
          ${pkgs.jq}/bin/jq --arg p "$out/opt/Discord/modules" '. + {disableUpdater:true,localModulesRoot:$p}' "$out/opt/Discord/resources/build_info.json" > b.json && mv b.json "$out/opt/Discord/resources/build_info.json"
        '';
      });
    })

    # Media
    pkgs-unstable.deno
    yewtube
  ];

  programs.chromium = {
    enable = true;
    package = pkgs.brave;
    commandLineArgs = [
      "--ozone-platform-hint=auto"
      "--no-default-browser-check"
    ];
  };

  programs.kitty = {
    enable = true;
    font = {
      name = "Fira Code Nerd Font";
      size = 15;
    };
  };

  programs.foot = {
    enable = true;
    settings.main = {
      font = "Fira Code Nerd Font:size=13.5";
    };
  };

  programs.mpv = {
    enable = true;
    config = {
      ytdl-format = "bestaudio/best";
      ytdl-raw-options = "cookies-from-browser=brave";
      msg-level = "ffmpeg=fatal";
    };
  };

  programs.yt-dlp = {
    enable = true;
    settings = {
      cookies-from-browser = "brave";
      js-runtimes = "deno";
    };
  };

  programs.nix-index = {
    enable = true;
    enableBashIntegration = true;
    enableZshIntegration = true;
    enableFishIntegration = false;
  };

  home.sessionVariables = {
    EDITOR = "nvim";
    BROWSER = "helium";
  };

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    extraConfig = ''
      syntax on
      colorscheme desert
      set number
      set relativenumber
      set expandtab
      set shiftwidth=4
      set tabstop=4
      set smartindent
    '';
  };

  programs.vscodium = {
    enable = true;
    profiles.default = {
      extensions = with pkgs.vscode-extensions; [
        jnoortheen.nix-ide
        vscodevim.vim
      ];
      userSettings = {
        "editor.fontFamily" = "'Fira Code Nerd Font', monospace";
        "editor.fontLigatures" = true;
        "nix.enableLanguageServer" = true;
        "nix.serverPath" = "nixd";
        "editor.formatOnSave" = true;
        "[nix]" = {
          "editor.defaultFormatter" = "jnoortheen.nix-ide";
          "editor.formatOnSave" = true;
        };
      };
    };
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "inode/directory" = [ "dev.noctalia.luciole.desktop" ];
      "text/html" = [ "helium.desktop" ];
      "x-scheme-handler/http" = [ "helium.desktop" ];
      "x-scheme-handler/https" = [ "helium.desktop" ];
      "x-scheme-handler/about" = [ "helium.desktop" ];
      "x-scheme-handler/unknown" = [ "helium.desktop" ];
      "image/png" = [ "oculante.desktop" ];
      "image/jpeg" = [ "oculante.desktop" ];
      "image/webp" = [ "oculante.desktop" ];
      "image/gif" = [ "oculante.desktop" ];
      "image/bmp" = [ "oculante.desktop" ];
      "image/tiff" = [ "oculante.desktop" ];
      "image/jxl" = [ "oculante.desktop" ];
    };
  };

  programs.bash = {
    enable = true;
    shellAliases = {
      ssh = "kitten ssh";
      remake = "cd ~/nixos-config && git pull --rebase; git add -A && sudo nixos-rebuild switch --flake .#framework16";
      nixsave = "cd ~/nixos-config && git add -A && git commit -m 'laptop update' && git push";
      ls = "eza --color=always --icons=always --group-directories-first";
      la = "eza -la --color=always --icons=always --group-directories-first";
      lt = "eza --tree --color=always --icons=always --group-directories-first";
    };
  };
}

