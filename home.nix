{
  config,
  pkgs,
  inputs,
  host,
  lib,
  ...
}:

let
  isDesktop = host == "desktop";
  isLaptop = host == "laptop";
  theme = import ./theme.nix;

  # Layered on via `--settings` by the `claude` fish wrapper; `vibe` launches without it.
  claudeReviewSettings = (pkgs.formats.json { }).generate "claude-review-settings.json" {
    permissions.ask = [ "Edit" ];
    autoMode.soft_deny = [
      "$defaults"
      "Unreviewed File Rewrite [named+specifics — **must name:** the file and the command]: Rewriting a file in the working tree with shell text processing instead of the Edit/Write tools — `sed -i`, `perl -pi`, in-place `awk`, `python`/`node` one-liners that open a file for writing, `tee` or `>`/`>>` redirection onto an existing file, or a throwaway script whose purpose is to patch files. The user reviews every file change as a diff and these rewrites bypass that review. Does not cover formatters and fix-mode linters (`cargo fmt`, `nixfmt`, `ruff --fix`), code generators, version-control commands, package managers writing their own lockfiles, or writes to scratch, cache, and build-output paths. Clears when the user asked for that specific command."
    ];
  };

  # Cura ships no in-app UI scale setting, so Qt has to be told out-of-band.
  curaScaled = pkgs.symlinkJoin {
    name = "cura-appimage-scaled";
    paths = [ pkgs.cura-appimage ];
    nativeBuildInputs = [ pkgs.makeBinaryWrapper ];
    postBuild = ''
      wrapProgram $out/bin/cura \
        --set QT_QPA_PLATFORM "wayland;xcb" \
        --set QT_SCALE_FACTOR 1.25
    '';
  };
in
{
  imports = [
    inputs.nixvim.homeModules.nixvim
    inputs.zen-browser.homeModules.twilight
    inputs.nix-flatpak.homeManagerModules.nix-flatpak
    ./features/smart-terminal.nix
    ./features/command-notify.nix
  ];

  home.username = "viv";
  home.homeDirectory = "/home/viv";

  services.syncthing = {
    enable = true;
    overrideDevices = false;
    overrideFolders = false;
    settings.devices.rpi = {
      id = "2LCIZEN-JBMQFCJ-LBWY22Z-GHY267K-ZB3XCLI-OXZYUQE-VJ2XCWA-ZS6DQA3";
      introducer = true;
    };
  };

  # Cursor (works across Wayland + XWayland)
  home.pointerCursor = {
    enable = true;
    package = pkgs.graphite-cursors;
    name = "graphite-dark-nord";
    size = 24;
    gtk.enable = true;
  };

  home.packages =
    with pkgs;
    [
      # Base packages
      cachix
      hyfetch
      nixfmt-tree
      killall
      eza
      ripgrep
      unzip
      noto-fonts

      # Visual/GUI packages

      mission-center
      obsidian
      nautilus
      keymapp
      inkscape
      curaScaled
      claude-code
      libresprite
      wineWow64Packages.stable
      winetricks
      proton-vpn
      trayscale
      # openscad-unstable
    ]
    ++ lib.optionals isLaptop [
      geteduroam

      # JAVA BS
      maven
      openjdk25
      moonlight-qt
    ]
    ++ lib.optionals isDesktop [
      nvtopPackages.amd
      lm_sensors
      rpi-imager
      dolphin-emu
      eden
      qbittorrent
    ];

  # Fastfetch
  programs.fastfetch = {
    enable = true;
    settings = import ./dotfiles/fastfetch.nix;
  };

  # Fish shell
  programs.fish = {
    enable = true;
    preferAbbrs = true;
    shellInit = ''
      set fish_greeting
      abbr --add nsp --set-cursor 'nix-shell -p % --run fish'
    ''
    + builtins.readFile (
      builtins.fetchurl {
        url = "https://raw.githubusercontent.com/folke/tokyonight.nvim/main/extras/fish/tokyonight_night.fish";
        sha256 = "030zs3fvznn83128ply1wk739p8ywfndnyx45jxnlmmqvm9s6r6r";
      }
    );
    shellAbbrs = {
      cat = "bat";
      cd = "z";
      ls = "eza -lh --total-size";
      grep = "rg";
    };
    functions = {
      nsr = "nix-shell -p $argv[1] --run $argv[1]";
      claude = "command claude --settings ${claudeReviewSettings} $argv";
      vibe = "command claude --permission-mode auto $argv";
    };
  };
  home.shell.enableFishIntegration = true;

  programs.starship = {
    enable = true;
    enableFishIntegration = true;
    settings = {
      format = "$hostname$directory$custom$cmd_duration\n$character";
      hostname.style = "bold ${theme.colors.orange}";
      direnv.disabled = false;
      custom.jj = {
        when = "${
          inputs.jj-starship.packages.${pkgs.stdenv.hostPlatform.system}.default
        }/bin/jj-starship detect";
        shell = [
          "${inputs.jj-starship.packages.${pkgs.stdenv.hostPlatform.system}.default}/bin/jj-starship"
        ];
        format = "$output ";
      };
    };
  };
  programs.ssh = lib.mkIf isLaptop {
    enable = true;
    enableDefaultConfig = false;
    matchBlocks."desktop desktop.vivax.dev 100.64.0.2".forwardAgent = true;
  };
  programs.bat = {
    enable = true;
    config.theme = "tokyonight_night";
  };
  programs.atuin = {
    enable = true;
    enableFishIntegration = true;
    settings = {
      style = "compact";
      inline_height = 20;
    };
  };
  programs.zoxide = {
    enable = true;
    enableFishIntegration = true;
  };
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # Neovim
  programs.nixvim =
    (import ./dotfiles/nvim.nix {
      inherit
        host
        lib
        inputs
        pkgs
        ;
    })
    // {
      nixpkgs.useGlobalPackages = true;
    };

  # Git
  programs.git.enable = true;
  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      line-numbers = true;
    };
  };
  programs.jujutsu = {
    enable = true;
    settings = {
      user = {
        email = "vivax3794@protonmail.com";
        name = "Viv";
      };
      ui = {
        default-command = "log";
        paginate = "auto";
        pager = "delta";
        diff-formatter = ":git";
        diff-editor = [
          "nvim"
          "-c"
          "DiffEditor $left $right $output"
        ];
      };
    };
  };
  programs.gh.enable = true;
  programs.gh-dash.enable = true;

  programs.btop = {
    enable = true;
    settings = {
      color_theme = "tokyo-night";
      theme_background = false;
      update_ms = 100;
      swap_disk = false;
    };
  };

  # Niri window manager
  programs.niri.settings = import ./dotfiles/niri.nix {
    inherit
      host
      inputs
      lib
      pkgs
      ;
  };
  # niri-flake's typed `settings` rejects options only the niri fork knows about, so they live in
  # a separate KDL file. mkOptionDefault appends the include to the document rendered from `settings`.
  programs.niri.config = lib.mkOptionDefault [
    (inputs.niri.lib.kdl.leaf "include" "${pkgs.writeText "niri-fork.kdl" (import ./dotfiles/niri-fork.nix)}")
  ];
  services.awww.enable = true;

  # Terminal
  programs.kitty = {
    enable = true;
    shellIntegration.enableFishIntegration = true;
    font.package = pkgs.nerd-fonts.fira-code;
    font.name = theme.font;
    settings = {
      font_size = 12;
      background_opacity = 0.9;
      background_blur = 0;
      placement_strategy = "top-left";
      cursor_trail = 3;
      cursor_trail_decays = "0.1 0.4";
      # Bump ANSI "bright black" — the theme default (#414868) is too dim
      # to read against the background at reduced opacity (fish autosuggestions, etc.)
      color8 = theme.colors.comment;
    };
    themeFile = "tokyo_night_night";
  };

  # Browsers
  programs.zen-browser = {
    enable = true;
  };
  programs.chromium.enable = true;

  # Notifications
  services.mako = {
    enable = true;
    settings = {
      font = "${theme.font} 11";
      background-color = theme.colors.background;
      text-color = theme.colors.foreground;
      border-color = theme.colors.blue;
      border-size = 2;
      border-radius = 12;
      default-timeout = 5000;
    };
  };

  # Battery notifications
  services.batsignal = lib.mkIf isLaptop {
    enable = true;
    extraArgs = [
      "-w"
      "30"
      "-c"
      "15"
      "-d"
      "5"
    ];
  };

  # Waybar
  programs.waybar = import ./dotfiles/waybar.nix { inherit host lib; };

  # Launcher
  programs.anyrun = import ./dotfiles/anyrun.nix { inherit pkgs; };

  # Discord
  programs.vesktop = {
    enable = true;
    vencord.useSystem = true;
    settings = {
      transperencyOption = "acrylic";
      audio.onlySpeakers = true;
      arRPC = true;
    };
    vencord.settings = {
      autoUpdate = false;
      autoUpdateNotification = false;
      plugins = {
        petpet.enabled = true;
        SilentTyping = {
          enabled = true;
          showIcon = true;
          contextMenu = false;
        };
        AnonymiseFileNames.enabled = true;
        BetterGifPicker.enabled = true;
        ClearURLs.enabled = true;
        MentionAvatars.enabled = true;
        # BetterFolders.enabled = true;
      };
    };
  };

  # Laptop-specific
  programs.swaylock = lib.mkIf isLaptop {
    enable = true;
    package = pkgs.swaylock-effects;
    settings =
      let
        c = lib.mapAttrs (_: lib.removePrefix "#") theme.colors;
      in
      {
        font = theme.font;
        font-size = 24;

        screenshot = true;
        effect-blur = "20x3";
        effect-vignette = "0.8:0.8";
        effect-greyscale = true;

        clock = true;
        timestr = "%H:%M";
        datestr = "%a, %b %d";

        inside-color = "${c.background}00";
        ring-color = c.blue;
        key-hl-color = c.green;
        bs-hl-color = c.red;
        text-color = c.foreground;
        line-color = "00000000";
        separator-color = "00000000";
        inside-clear-color = "${c.background}00";
        ring-clear-color = c.yellow;
        text-clear-color = c.foreground;
        inside-ver-color = "${c.background}00";
        ring-ver-color = c.purple;
        text-ver-color = c.foreground;
        inside-wrong-color = "${c.background}00";
        ring-wrong-color = c.red;
        text-wrong-color = c.red;

        indicator = true;
        indicator-radius = 100;
        indicator-thickness = 7;
        ignore-empty-password = true;
        show-failed-attempts = true;
      };
  };

  home.sessionVariables = {
    XDG_DATA_DIRS = "$XDG_DATA_DIRS:$HOME/.local/share/flatpak/exports/share";
  };

  # Claude Code user-level config
  home.file.".claude/CLAUDE.md".source = ./dotfiles/claude-global.md;
  home.file.".claude/commands".source = ./dotfiles/claude_commands;
  home.file.".claude/skills/writing-for-readers".source =
    ./dotfiles/claude_skills/writing-for-readers;
  home.file.".claude/skills/greenfield-interview".source =
    ./dotfiles/claude_skills/greenfield-interview;
  home.file.".claude/settings.json".text = builtins.toJSON {
    showThinkingSummaries = true;
    effortLevel = "high";
    permissions.allow = [
      "Bash(ruff format --check *)"
      "Bash(ruff check)"
      "Bash(cargo fmt --check *)"
      "Bash(adb devices)"
      "Bash(adb logcat *)"
      "Bash(jj log *)"
      "Bash(jj st *)"
      "Bash(jj status *)"
      "Bash(jj diff *)"
      "Bash(jj show *)"
      "Bash(jj bookmark list *)"
      "Bash(jj op log *)"
    ];
    sandbox = {
      enabled = true;
      autoAllowBashIfSandboxed = true;
      # `nix develop` / `nix-shell` talk to the daemon to build and fetch.
      network.allowUnixSockets = [ "/nix/var/nix/daemon-socket/socket" ];
    };
  };

  fonts.fontconfig.enable = true;

  home.stateVersion = "25.05";
}
