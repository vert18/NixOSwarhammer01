{
  inputs,
  pkgs,
  pkgs-unstable,
  config,
  lib,
  ...
}:

let
  # 1. Global Jackify wrapper: runs the extracted AppImage inside steam-run
  jackify-wrapped = pkgs.writeShellScriptBin "jackify" ''
    exec ${pkgs.steam-run}/bin/steam-run /mnt/mylm/utils/jackify/jackify-extracted/AppRun "$@"
  '';

  # 2. Reusable prefix patcher
  fix-synthesis-prefix = pkgs.writeShellScriptBin "fix-synthesis-prefix" ''
    # ... keep your existing fix-synthesis-prefix body here ...
    APPID="''${1:-3982416457}"
    PFX="$HOME/.local/share/Steam/steamapps/compatdata/$APPID/pfx"

      if [ ! -d "$PFX" ]; then
        echo "Error: Prefix not found at $PFX"
        echo "Usage: fix-synthesis-prefix <Steam_AppID>"
        exit 1
      fi

        echo "Applying Synthesis NuGet & WPF fixes to prefix $APPID..."

        # Write trustedSigners NuGet.Config into the prefix
        mkdir -p "$PFX/drive_c/users/steamuser/AppData/Roaming/NuGet"
        mkdir -p "$PFX/drive_c/ProgramData/NuGet/Config"
        cat << 'EOF' > "$PFX/drive_c/users/steamuser/AppData/Roaming/NuGet/NuGet.Config"
<?xml version="1.0" encoding="utf-8"?>
<configuration>
  <packageSources>
    <add key="nuget.org" value="https://api.nuget.org/v3/index.json" protocolVersion="3" />
  </packageSources>
  <config>
    <add key="signatureValidationMode" value="accept" />
  </config>
  <trustedSigners>
    <author name="Microsoft">
      <certificate fingerprint="AA12DA22A49BCE7D5C1AE64CC1F3D892F150DA76140F210ABD2CBFFCA2C18A27" hashAlgorithm="SHA256" allowUntrustedRoot="true" />
      <certificate fingerprint="566A31882BE208BE4422F7CFD66ED09F5D4524A5994F50CCC8B05EC0528C1353" hashAlgorithm="SHA256" allowUntrustedRoot="true" />
    </author>
    <repository name="nuget.org" serviceIndex="https://api.nuget.org/v3/index.json">
      <certificate fingerprint="5A2901D6ADA3D18260B9C6DFE2133C95D74B9EEF6AE0E5DC334C8454D1477DF4" hashAlgorithm="SHA256" allowUntrustedRoot="true" />
      <certificate fingerprint="0E5F38F57DC1BCC806D8494F4F90FBCEDD988B46760709CBEEC6F4219AA6157D" hashAlgorithm="SHA256" allowUntrustedRoot="true" />
      <owners>Microsoft;aspnet;dotnetframework</owners>
    </repository>
  </trustedSigners>
</configuration>
EOF

    cp "$PFX/drive_c/users/steamuser/AppData/Roaming/NuGet/NuGet.Config" \
       "$PFX/drive_c/ProgramData/NuGet/Config/NuGet.Config"

    # Disable WPF hardware acceleration if not already present
    if ! grep -q "DisableHWAcceleration" "$PFX/user.reg"; then
      cat << 'EOF' >> "$PFX/user.reg"

[Software\\Microsoft\\Avalon.Graphics]
"DisableHWAcceleration"=dword:00000001
EOF
    fi

    echo "Done! Prefix $APPID is ready for Synthesis."
  '';

in

{

  home.username = "fearless";
  home.homeDirectory = "/home/fearless";
  home.stateVersion = "26.05";

  imports = [    
    inputs.nix-index-database.homeModules.nix-index    
  ];

  # 1. Disable strict automatic generation to avoid syntax battles  
  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-hyprland
      xdg-desktop-portal-gtk
      xdg-desktop-portal-wlr
    ];
    config = {
      common = {
        default = [ "gtk" ];
        "org.freedesktop.impl.portal.Screenshot" = [ "wlr" ];
        "org.freedesktop.impl.portal.ScreenCast" = [ "wlr" ];
      };
      hyprland = {
        default = [ "hyprland" "gtk" ];
        "org.freedesktop.impl.portal.Screenshot" = [ "hyprland" ];
        "org.freedesktop.impl.portal.ScreenCast" = [ "hyprland" ];
      };
    };
  };

  # 2. Tell Home Manager to link to normal, writeable files in your config directory
  xdg.configFile = {
    "umbriel/config.toml".source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/dotfiles/umbriel/umbriel-config.toml";
    "umbriel/display-config.toml".source = ./dotfiles/af-pro-display-config.toml;
    "noctalia/config.toml".source = ./dotfiles/noctalia/noctalia-config.toml;
    "yazi/yazi.toml".source = ./dotfiles/yazi/yazi.toml;
    "hypr/hyprland.lua".source = config.lib.file.mkOutOfStoreSymlink "/home/fearless/nixos-config/dotfiles/hypr/hyprland.lua";
  };

  xdg.configFile."zoolander" = {
    source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/dotfiles/zoolander";
    force = true;
   };
      

  # Write standalone configuration maps forcing Adwaita-dark system-wide
  xdg.configFile."qt5ct/qt5ct.conf".text = ''
    [Appearance]
    style=adwaita-dark
  '';

  # RESTORED: Vital for modern Qt6 applications like Dolphin
  xdg.configFile."qt6ct/qt6ct.conf".text = ''
    [Appearance]
    style=adwaita-dark
  '';

  # FORCES DOLPHIN'S LAYOUT PARSER TO LOAD BREEZE DARK OVERRIDES
  xdg.configFile."dolphinrc".text = ''
    [UiSettings]
    ColorScheme=BreezeDark
  '';

  # FORCES DOLPHIN INTO THE NATIVE ADWAITA DARK MODE COLOR PROFILE WITH WHITE TYPOGRAPHY
  xdg.configFile."kdeglobals".text = ''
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

  # FORCES ALL CORES SYSTEMS AND QT6 PORTALS INTO HARD DARK MODE NATIVELY
  dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
    };
  };

  gtk = {
    enable = true;
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme;
    };
  };

 # User Workspace Applications Layer
  home.packages = with pkgs; [
    jackify-wrapped
    fix-synthesis-prefix
  #  sseedit-x11
  # Terminal & Command-Line Shell Utilities
    #kitty # Your core fast GPU-accelerated terminal
    fzf # Interactive fuzzy finder utility
    eza
    bat # High-contrast syntax highlighting cat clone
    btop # High-contrast interactive system process monitor
    fastfetch # Clean modern system specification fetch layout
    wl-clipboard # Native wayland clipboard copy/paste utilities
    libnotify # Wayland background system notification daemon
    nix-search-tv    

    # File Managers & Desktop Management Tools
    doublecmd # Double Commander file manager (with Kitty/VSCodium integrations)
    yazi # Fast asynchronous terminal file browser
    flameshot # Desktop snapshot/screengrab selection interface
    pkgs-unstable.luciole
    grim
    slurp
    networkmanagerapplet # Graphical network management utility tray panel
    lxqt.lxqt-policykit # Handles administrative visual authentication loops
    pkgs-unstable.oculante
    pkgs.xdg-utils
    ffmpeg
    poppler-utils
    popsicle
    papirus-icon-theme

    # Communication & General Applications
    firefox # Primary web browser
    #brave # Secondary privacy browser
    #discord # Messaging platform
    protonmail-desktop # Dedicated desktop client application
    # vscodium # Your streamlined asynchronous IDE workspace

(pkgs.discord.override {
  unwrappedDiscord = pkgs.discord.unwrappedDiscord.overrideAttrs (prev: {
    postInstall = (prev.postInstall or "") + ''
      ${pkgs.jq}/bin/jq --arg p "$out/opt/Discord/modules" '. + {disableUpdater:true,localModulesRoot:$p}' "$out/opt/Discord/resources/build_info.json" > b.json && mv b.json "$out/opt/Discord/resources/build_info.json"
    '';
  });
})

    # Development & Script Compilation Layers
    gjs # Gnome JavaScript platform bindings
    bun # Extremely fast JS/TS bundler engine
    aichat # Fast command-line local chat companion app

    # Gaming Frameworks, Launchers & Runners
    steam # Native Linux gaming storefront architecture
    heroic # Open-source launcher for Epic, GOG, and Amazon titles
    protonup-qt # Graphical management tool for custom Proton-GE layers
    protontricks # Essential automated runtime script engine for Wine prefixes
    wineWow64Packages.unstableFull # Comprehensive layers handling 32/64 bit system titles
    winetricks # Manual DLL dependencies component modifier tools
    steam-run # Isolates and executes standalone unmanaged binaries natively
    p7zip # Multi-format deep archive compression engine
    unrar # Archive extraction dependency tools
    unzip

    # Core CLI Audio Streamers
    #mpv
    #yt-dlp
    pkgs-unstable.deno
    yewtube

    # Desktop Privacy YouTube Client
    freetube
    # Zoolander Wayland Compositor (Isolated test build)
    (pkgs.callPackage ./pkgs/zoolander.nix {
      otr = pkgs.callPackage ./pkgs/otr.nix { };
    })
    (pkgs.callPackage ./pkgs/zoolander-settings.nix {
      otr = pkgs.callPackage ./pkgs/otr.nix { };
    }) 
  ];

  programs.kitty = {
    enable = true;
    font = {
    name = "Fira Code Nerd Font";
    size = 13; # Default is 11; try 12.5 or 13 to match Foot at 1.5x scale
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
  

  home.activation.wine4kDpi = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    for PFX in "$HOME/.local/share/Steam/steamapps/compatdata/"*/pfx \
               "/mnt/mylm/SteamLibrary/steamapps/compatdata/"*/pfx; do
      if [ -f "$PFX/user.reg" ]; then
        # Clean up any malformed Control PanelDesktop section from earlier
        $DRY_RUN_CMD sed -i '/^\[Control PanelDesktop\]/,+2d' "$PFX/user.reg"

        # If [Software\\Wine\\Fonts] already exists, update its LogPixels value to 0x60 (144 DPI)
        if grep -q '^\[Software\\\\Wine\\\\Fonts\]' "$PFX/user.reg"; then
          $DRY_RUN_CMD sed -i '/^\[Software\\\\Wine\\\\Fonts\]/,/^\[/ s/"LogPixels"=dword:[0-9a-fA-F]*/"LogPixels"=dword:00000060/' "$PFX/user.reg"
        else
          $DRY_RUN_CMD sh -c 'printf "\n[Software\\\\Wine\\\\Fonts]\n\"LogPixels\"=dword:00000060\n" >> "$1"' _ "$PFX/user.reg"
        fi
      fi
    done
  '';
  
  programs.chromium = {
    enable = true;
    package = pkgs.brave;
    commandLineArgs = [
      "--ozone-platform-hint=auto"
      "--no-default-browser-check"
    ];
  };

  # Enable nix-index and its command-not-found hook
  programs.nix-index = {
    enable = true;
    enableBashIntegration = true; # Set to true if you use Bash
    enableZshIntegration = true;  # Set to true if you use Zsh
    enableFishIntegration = false; # Set to true if you use Fish
  };

  # Optional: standard nix-index can conflict with the default NixOS command-not-found script.
  # If you see conflicts during activation, you may want to disable the system-wide one 
  # in your system-level configuration.nix:
  # programs.command-not-found.enable = false;

  # Set Vim as the universal default editor across Yazi and your shell profile
  home.sessionVariables = {
    EDITOR = "nvim";
    BROWSER = "helium";
  };

  # Automatically creates a convenient ~/Storage symlink pointing to your LVM drive
  home.file."Storage".source = config.lib.file.mkOutOfStoreSymlink "/mnt/mylm";

  # FORCES SYSTEMD TO GENERATE AND ENABLE THE ANTEC DISPLAY SERVICE DIRECTLY
  # xdg.configFile."systemd/user/antec-display.service".text = ''
  #  [Unit]
  #  Description=Antec Flux Pro Case Screen Temp Tracker
  #  After=default.target
  #
  #  [Service]
  #  Type=simple
  #  Environment=LD_LIBRARY_PATH=/run/opengl-driver/lib
  #  ExecStart=${pkgs.callPackage ./pkgs/af-pro-display.nix {}}/bin/af-pro-display
  #  Restart=always
  #  RestartSec=5sec
  #
  #  [Install]
  #  WantedBy=default.target
  #'';

  systemd.user.services.antec-display = {
    Unit = {
      Description = "Antec Flux Pro Case Screen Temp Tracker";
      After = [ "graphical-session.target" ];
    };
    Service = {
      Type = "simple";
      ExecStart = "${pkgs.callPackage ./pkgs/af-pro-display.nix {}}/bin/af-pro-display";
      Restart = "always";
      RestartSec = "5s";
    };
    Install = {
      WantedBy = [ "default.target" ];
    };
  };

# Out-of-store link for the case display config file
xdg.configFile."af-pro-display/config.toml".source =
  config.lib.file.mkOutOfStoreSymlink "/home/fearless/nixos-config/dotfiles/af-pro-display-config.toml";
  
  # DEPLOY NEOVIM WITH LOCAL AI AUTO-SUGGESTIONS BINDINGS
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;

    # Restores your high-contrast eye-comfort editor defaults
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

    # Automatically fetches local AI integration modules
    plugins = with pkgs.vimPlugins; [
      {
        plugin = gen-nvim;
        type = "lua";
        config = ''
          require('gen').setup({
            model = 'qwen2.5-coder:14b', -- Locks onto your ultra-fast 14B model natively
            display = true,              -- Streams the code output live right into a split pane
            show_prompt = true,          -- Displays what the AI is analyzing
          })

          -- INSTANT ACCESS HOTKEY: Press 'Space + a' in visual highlight mode to call Qwen
          vim.keymap.set({'v', 'n'}, '<space>a', ':gen<CR>', { silent = true })
        '';
      }

      # NEW: Separate, isolated configuration block for gp-nvim mapping to your llama3 core
      {
        plugin = pkgs.vimUtils.buildVimPlugin {
          pname = "gp.nvim";
          version = "latest";
          src = pkgs.fetchFromGitHub {
            owner = "Robitx";
            repo = "gp.nvim";
            rev = "b32327fe4ee65d24acbab0f645747c113eb935c0";
            sha256 = "sha256-obYQyy1aHQXdf23NRNe8EPleP8KtKSisijgAQ7Ckkzo=";
          };
        };
        type = "lua";
        config = ''
          require("gp").setup({
            default_chat_agent = "LocalChat",
            default_command_agent = "LocalCode",
            
            providers = {
              openai = { disable = true; };
              
              ollama = {
                endpoint = "http://localhost:11434/v1/chat/completions";
              };
              
              copilot = { disable = true; };
              anthropic = { disable = true; };
              googleai = { disable = true; };
            },
            agents = {
              {
                name = "LocalChat",
                chat = true,
                command = false,
                provider = "ollama",
                model = { model = "llama3:latest" },
                system_prompt = "You are a helpful, concise local AI assistant.",
              },
              {
                name = "LocalCode",
                chat = false,
                command = true,
                provider = "ollama",
                model = { model = "qwen2.5-coder:14b" },
                system_prompt = "You are an expert AI programmer. Output only code changes.",
              },
            },
          })

          -- HOTKEYS: Side chat pane via Ctrl+G+C, and inline code injection changes via Ctrl+G+R
          vim.keymap.set({"n", "i"}, "<C-g>c", "<cmd>GpChatToggle<cr>", { silent = true })
          vim.keymap.set("v", "<C-g>r", ":<C-u>'<,'>GpRewrite<cr>", { silent = true })
        '';
      }

    ];
  };

  programs.vscodium = {
    enable = true;

    # FIXED: Wrapped extensions and settings under the default profile block
    profiles.default = {
      extensions = with pkgs.vscode-extensions; [
        jnoortheen.nix-ide
        vscodevim.vim
      ];

      # This replaces your manual settings.json file entirely!
      userSettings = {
        # "editor.fontFamily" = "'Fira Code Nerd Font', 'mononoki Nerd Font', monospace";
        "editor.fontFamily" = "'Fira Code Nerd Font', monospace";
        # "editor.fontFamily" = "'mononoki Nerd Font', monospace";
        "editor.fontLigatures" = true;

        "nix.enableLanguageServer" = true;
        "nix.serverPath" = "nixd";
        "nix.serverSettings" = {
          "nixd" = {
            "formatting" = {
              "command" = [ "nixfmt" ];
            };
            "nixos" = {
              "expr" =
                "import (builtins.getFlake \"/home/fearless/nixos-config\").nixosConfigurations.warhammer.options";
            };
            "home-manager" = {
              "expr" =
                "import (builtins.getFlake \"/home/fearless/nixos-config\").homeConfigurations.fearless.options";
            };
          };
        };

        # Auto-formatting preferences
        "editor.formatOnSave" = true;
        "[nix]" = {
          "editor.defaultFormatter" = "jnoortheen.nix-ide";
          "editor.formatOnSave" = true;
        };
      };
    };
  }; # lol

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

  xdg.desktopEntries."com.jackify.app" = {
    name = "Jackify";
    comment = "Wabbajack modlist manager for Linux";
    exec = "jackify %U";
    icon = "com.jackify.app";
    terminal = false;
    type = "Application";
    categories = [ "Game" "Utility" ];
  };

  systemd.user.services.af-pro-display = {
    Unit = {
      Description = "Antec Flux Pro Case Display Daemon";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      Environment = [ "LD_LIBRARY_PATH=/run/opengl-driver/lib" ];
      ExecStart = "${pkgs.steam-run}/bin/steam-run ${config.home.homeDirectory}/nixos-config/bin/af-pro-display --config ${config.home.homeDirectory}/.config/af-pro-display/config.toml";
      Restart = "on-failure";
      RestartSec = 3;
    };
    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
  };
  
  # QUICK BUILD ALIASES
  programs.bash = {
    enable = true;
    shellAliases = {
      ssh = "kitten ssh";
      remake = "cd ~/nixos-config && git add -A && sudo nixos-rebuild switch --flake .#warhammer";
      remake-fw = "cd ~/nixos-config && git add -A && (git diff-index --quiet HEAD || (git commit -m 'update' && git push)) && nixos-rebuild switch --flake .#framework16 --target-host fearless@framework16.local --build-host fearless@framework16.local --sudo --ask-sudo-password && ssh fearless@framework16.local 'cd ~/nixos-config && git fetch origin && git reset --hard origin/main'";
      remakeboth = "remake-fw && remake";
      nixsave = "cd ~/nixos-config && git add -A && git commit -m 'update' && git push";
      ls = "eza --color=always --icons=always --group-directories-first";
      la = "eza -la --color=always --icons=always --group-directories-first";
      lt = "eza --tree --color=always --icons=always --group-directories-first";
      wrye-ooo = ''WINEPREFIX="/home/fearless/.local/share/Steam/steamapps/compatdata/4055286034/pfx" steam-run protontricks-launch --appid 4055286034 "/mnt/mylm/games/oooA93/Mopy/Wrye Bash.exe"'';
      xedit-ooo = ''PROTON_USE_XALIA=0 WINEPREFIX="/home/fearless/.local/share/Steam/steamapps/compatdata/4055286034/pfx" steam-run protontricks-launch --appid 4055286034 "/mnt/mylm/games/oooA93/xEdit-4.1.5s/xTESEdit.exe" -TES4R -D:"Z:\mnt\mylm\games\oooA93\OblivionRemastered\Content\Dev\ObvData\Data" -C:"Z:\mnt\mylm\games\oooA93\xEdit-4.1.5s\cache"'';
   };

    initExtra = ''
      # Search YouTube and play top results as a playlist in mpv
      yt() {
        local query="''${*// /+}"
        mpv --no-video "https://youtube.com"
      }

      # Clean Brave/YouTube tracking junk after '&' and play URL
      music() {
        local clean_url="''${1%%&*}"
        mpv --no-video "$clean_url"
      }
    '';
  };
}
