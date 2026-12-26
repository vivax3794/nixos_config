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

  # The `claude` fish wrapper is for sessions where every diff gets reviewed, so it layers
  # on these settings and this prompt; `vibe` launches without them.
  claudeReviewPrompt = pkgs.writeText "claude-review-prompt.md" ''
    Always modify files with the Edit/Write tools, never through `sed -i`, `perl -pi`, shell redirection, or a throwaway python script. This holds for repetitive multi-file edits too, where a script would be cheaper: the user reviews every diff, and in-place shell edits hide it.
  '';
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

  # magpie's build script looks for its vendored nvtop at `$OUT_DIR/../../native`.
  # nixpkgs stages it in `build/native`, but cargo's newer build-dir layout nests
  # OUT_DIR one level deeper, so without this link the script tries to download it.
  missionCenter = pkgs.mission-center.overrideAttrs (old: {
    postPatch = old.postPatch + ''
      buildDir=$NIX_BUILD_TOP/source/build/subprojects/magpie/src/debug/build
      mkdir -p "$buildDir/magpie-platform-linux"
      ln -s ../native "$buildDir/magpie-platform-linux/native"
    '';
  });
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
      nix-output-monitor
      killall
      eza
      ripgrep
      unzip
      noto-fonts

      # Visual/GUI packages

      missionCenter
      obsidian
      nautilus
      keymapp
      inkscape
      curaScaled
      claude-code
      libresprite
      wineWow64Packages.stable
      winetricks
      # Its pname differs from the upstream project name, which fails the
      # metadata check.
      (proton-vpn.overrideAttrs { dontCheckPythonMetadata = true; })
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
      nvtop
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
      abbr --add nsp --set-cursor 'nom-shell -p % --run fish'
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
      ls = "eza -lh";
      grep = "rg";
    };
    functions = {
      nsr = "nom-shell -p $argv[1] --run $argv[1]";
      claude = "command claude --settings ${claudeReviewSettings} --append-system-prompt-file ${claudeReviewPrompt} $argv";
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
    settings."desktop desktop.vivax.dev 100.64.0.2".ForwardAgent = true;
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
    # Wraps nix-direnv's internal `_nix` so building a dev shell draws through nom. stdout
    # stays on fd 3 because nix-direnv captures the printed environment from it. If
    # nix-direnv drops `_nix`, this definition goes unused and builds show plain logs again.
    stdlib = ''
      _nix() {
        if [[ $1 == print-dev-env ]]; then
          { "$_nix_direnv_nix" --no-warn-dirty --extra-experimental-features "nix-command flakes" \
              --log-format internal-json -v "$@" 2>&1 >&3 \
              | ${lib.getExe pkgs.nix-output-monitor} --json >&2; } 3>&1
          return "''${PIPESTATUS[0]}"
        fi
        "$_nix_direnv_nix" --no-warn-dirty --extra-experimental-features "nix-command flakes" "$@"
      }
    '';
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

  programs.opencode =
    let
      llamaSwap = inputs.self.nixosConfigurations.desktop.config.services.llama-swap;
      llamaSwapHost = if isDesktop then "localhost" else "desktop";
      localModel = "llama-swap/qwen4-35b-a3b";
      # Merged over the defaults OpenCode derives for each llama-swap model.
      localModelOverrides = {
        # Qwen4's chat template accepts only these reasoning efforts.
        qwen4-35b-a3b.variants = {
          medium.disabled = true;
          xhigh.reasoningEffort = "xhigh";
        };
      };
      # Paid from the monthly Claude API credit, via OpenRouter BYOK.
      sonnet = "openrouter/anthropic/claude-sonnet-5.5";
      # These sit in OpenAI's free daily token pools for data-shared traffic.
      gptMini = "openrouter/openai/gpt-5.4-mini";
      gptNano = "openrouter/openai/gpt-5.4-nano";
      githubTokenVar = "OPENCODE_GITHUB_TOKEN";
      # Reads the token from the gh login at launch so it never lands in the Nix store. The
      # formatters are appended to PATH so a project's own toolchain (via direnv) wins.
      opencodeWithGithubToken = pkgs.symlinkJoin {
        name = "opencode-with-github-token";
        paths = [ pkgs.opencode ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/opencode \
            --run 'export ${githubTokenVar}="$(${lib.getExe config.programs.gh.package} auth token 2>/dev/null)"' \
            --suffix PATH : ${
              lib.makeBinPath [
                pkgs.nixfmt
                pkgs.ruff
                pkgs.rustfmt
              ]
            }
        '';
        inherit (pkgs.opencode) version passthru meta;
      };
    in
    {
      enable = true;
      package = opencodeWithGithubToken;
      commands.implement = ./dotfiles/opencode_commands/implement.md;
      # CLAUDE.md and ~/.claude/skills are read by OpenCode's Claude Code compatibility.
      # opencode.json can't be validated: its schema $refs models.dev, which the build sandbox can't fetch.
      validateFiles.cli = true;
      settings = {
        model = localModel;
        small_model = gptNano;
        formatter = true;
        # The native providers are paid APIs; search goes through the SearXNG MCP instead.
        websearch = false;
        agents = {
          plan = {
            model = sonnet;
            system = builtins.readFile ./dotfiles/opencode-plan.md;
          };
          compaction.model = gptMini;
          explore.model = gptMini;
          title.model = gptNano;
          summary.model = gptNano;
        };
        provider.llama-swap = {
          npm = "@ai-sdk/openai-compatible";
          name = "llama-swap";
          options.baseURL = "http://${llamaSwapHost}:${toString llamaSwap.port}/v1";
          models = lib.mapAttrs (
            name: _: { inherit name; } // localModelOverrides.${name} or { }
          ) llamaSwap.settings.models;
        };
        mcp.searxng = {
          type = "local";
          command = [ (lib.getExe pkgs.mcp-searxng) ];
          environment.SEARXNG_URL = "http://pi:8999";
          # Plain tools rather than calls through the JS `execute` tool, which local models handle worse.
          codemode = false;
        };
        mcp.github = {
          type = "remote";
          url = "https://api.githubcopilot.com/mcp/";
          oauth = false;
          headers = {
            Authorization = "Bearer {env:${githubTokenVar}}";
            # Narrows ~50 tools to 9 read-only ones, few enough to expose directly.
            X-MCP-Toolsets = "issues,pull_requests";
            X-MCP-Readonly = "true";
          };
          codemode = false;
        };
      };
      cli = {
        theme = {
          name = "tokyonight";
          mode = "dark";
        };
        session.verbosity = "high";
      };
    };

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
    (inputs.niri.lib.kdl.leaf "include" "${pkgs.writeText "niri-fork.kdl" (
      import ./dotfiles/niri-fork.nix
    )}")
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
  home.file.".claude/skills/writing-for-readers".source =
    ./dotfiles/claude_skills/writing-for-readers;
  home.file.".claude/skills/greenfield-interview".source =
    ./dotfiles/claude_skills/greenfield-interview;
  home.file.".claude/skills/docs-reader-test".source =
    ./dotfiles/claude_skills/docs-reader-test;
  home.file.".claude/skills/annoyances-to-plan".source =
    ./dotfiles/claude_skills/annoyances-to-plan;
  home.file.".claude/settings.json".text = builtins.toJSON {
    showThinkingSummaries = true;
    effortLevel = "high";
    autoCompactWindow = 1000000;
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
