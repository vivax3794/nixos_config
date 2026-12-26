{
  host,
  inputs,
  lib,
  pkgs,
}:

let
  theme = import ../theme.nix;
  isLaptop = host == "laptop";

  laptopExternal = {
    mode = {
      width = 3840;
      height = 2160;
      refresh = 60.0;
    };
    scale = 1.5;
  };

  laptopBuiltin = {
    mode = {
      width = 1920;
      height = 1080;
      refresh = 60.0;
    };
    scale = 1.25;
  };

  # Niri positions outputs in logical (post-scale) pixels, not native ones.
  logical = output: {
    width = builtins.floor (output.mode.width / output.scale);
    height = builtins.floor (output.mode.height / output.scale);
  };

  setWallpaper = args: {
    command = [
      (toString (
        pkgs.writeShellScript "set-wallpaper" ''
          sleep 1
          ${lib.getExe pkgs.awww} img ${args}
        ''
      ))
    ];
  };

  setWallpaperForModel = model: image: {
    command = [
      (toString (
        pkgs.writeShellScript "set-wallpaper-by-model" ''
          sleep 1
          output=$(${lib.getExe pkgs.niri} msg --json outputs \
            | ${lib.getExe pkgs.jq} -r --arg m ${lib.escapeShellArg model} \
              'to_entries[] | select(.value.model == $m) | .key')
          if [ -n "$output" ]; then
            ${lib.getExe pkgs.awww} img -o "$output" ${image}
          fi
        ''
      ))
    ];
  };
in
{
  input = {
    keyboard = {
      xkb = lib.mkIf (host == "laptop") {
        options = "caps:escape";
      };
      numlock = true;
    };

    touchpad = {
      dwt = true;
      tap = true;
      natural-scroll = true;
    };

    warp-mouse-to-focus.enable = true;
  };

  overview = {
    workspace-shadow = {
      enable = false;
    };
  };

  layout = {
    gaps = 8;
    # center-focused-column = "on-overflow";
    background-color = "transparent";
    default-column-width = {
      proportion = 0.5;
    };
    focus-ring = {
      width = 4;
      active.color = theme.colors.blue;
      inactive.color = theme.colors.inactive;
    };
    struts = {
      left = 16;
      right = 16;
      top = 0;
      bottom = 4;
    };

    preset-column-widths = [
      { proportion = 0.25; }
      { proportion = 0.33333; }
      { proportion = 0.5; }
      { proportion = 0.66666; }
    ];

    tab-indicator = {
      position = "top";
      place-within-column = true;
      width = 8;
      gap = 8;
      corner-radius = 20;
    };
  };

  environment = {
    DISPLAY = ":0";
  }
  // lib.optionalAttrs (host == "desktop") {
    LIBVA_DRIVER_NAME = "radeonsi";
    NIXOS_OZONE_WL = "1";
  };

  spawn-at-startup = [
    { command = [ (lib.getExe pkgs.waybar) ]; }
    {
      command = [
        (lib.getExe inputs.matrix-wallpaper.packages.${pkgs.stdenv.hostPlatform.system}.default)
      ];
    }
    {
      command = [
        (toString (
          pkgs.writeShellScript "cliphist-watch" ''
            ${pkgs.wl-clipboard}/bin/wl-paste --type text --watch ${lib.getExe pkgs.cliphist} store &
            ${pkgs.wl-clipboard}/bin/wl-paste --type image --watch ${lib.getExe pkgs.cliphist} store
          ''
        ))
      ];
    }
  ]
  ++ lib.optionals (host == "laptop") [
    (setWallpaper "${../wallpapers/laptop.jpeg}")
  ]
  ++ lib.optionals (host == "desktop") [
    (setWallpaperForModel "HP E27 G4" "${../wallpapers/laptop.jpeg}")
    (setWallpaperForModel "S34CG50" "${../wallpapers/wide.jpeg}")
  ];

  prefer-no-csd = true;
  screenshot-path = "~/Pictures/Screenshots/Screenshot from %Y-%m-%d %H-%M-%S.png";

  animations = { };

  window-rules = [
    {
      matches = [
        {
          app-id = "zen-browser$";
          title = "^Picture-in-Picture$";
        }
      ];
      open-floating = true;
    }
    # {
    #   matches = [
    #     {
    #       title = "^$";
    #     }
    #   ];
    #   open-floating = true;
    # }
    {
      matches = [
        {
          app-id = "^stellaris$";
        }
      ];
      open-on-output = "DP-3";
      open-fullscreen = true;
    }
    {
      geometry-corner-radius =
        let
          radius = 12.0;
        in
        {
          bottom-left = radius;
          bottom-right = radius;
          top-left = radius;
          top-right = radius;
        };
      clip-to-geometry = true;
      draw-border-with-background = false;
    }
  ];
  layer-rules = [
    {
      matches = [ { namespace = "^awww-daemon$"; } ];
      place-within-backdrop = true;
    }
    {
      matches = [ { namespace = "^vitals-rain$"; } ];
      place-within-backdrop = true;
    }
    {
      matches = [ { namespace = "^anyrun$"; } ];
      block-out-from = "screencast";
    }
  ];

  binds = {
    "Mod+Shift+W".action.show-hotkey-overlay = { };
    "Mod+R".action.spawn = [ "${lib.getExe pkgs.anyrun}" ];

    "Mod+O" = {
      action.toggle-overview = { };
      repeat = false;
    };
    "Mod+Q".action.close-window = { };

    # Focus bindings
    "Mod+H".action.focus-column-or-monitor-left = { };
    "Mod+J".action.focus-window-or-workspace-down = { };
    "Mod+K".action.focus-window-or-workspace-up = { };
    "Mod+L".action.focus-column-or-monitor-right = { };
    "Mod+Shift+H".action =
      if isLaptop then { focus-monitor-down = { }; } else { focus-monitor-left = { }; };
    "Mod+Shift+L".action =
      if isLaptop then { focus-monitor-up = { }; } else { focus-monitor-right = { }; };

    # Move bindings
    "Mod+Ctrl+H".action.move-column-left-or-to-monitor-left = { };
    "Mod+Ctrl+J".action.move-window-down-or-to-workspace-down = { };
    "Mod+Ctrl+K".action.move-window-up-or-to-workspace-up = { };
    "Mod+Ctrl+L".action.move-column-right-or-to-monitor-right = { };
    "Mod+Ctrl+Shift+H".action =
      if isLaptop then { move-column-to-monitor-down = { }; } else { move-column-to-monitor-left = { }; };
    "Mod+Ctrl+Shift+L".action =
      if isLaptop then { move-column-to-monitor-up = { }; } else { move-column-to-monitor-right = { }; };

    # Column navigation
    "Mod+Home".action.focus-column-first = { };
    "Mod+End".action.focus-column-last = { };
    "Mod+Ctrl+Home".action.move-column-to-first = { };
    "Mod+Ctrl+End".action.move-column-to-last = { };

    # Workspace navigation
    "Mod+U".action.focus-workspace-down = { };
    "Mod+I".action.focus-workspace-up = { };
    "Mod+Ctrl+Page_Down".action.move-column-to-workspace-down = { };
    "Mod+Ctrl+Page_Up".action.move-column-to-workspace-up = { };
    "Mod+Ctrl+U".action.move-column-to-workspace-down = { };
    "Mod+Ctrl+I".action.move-column-to-workspace-up = { };

    "Mod+Shift+Page_Down".action.move-workspace-down = { };
    "Mod+Shift+Page_Up".action.move-workspace-up = { };
    "Mod+Shift+U".action.move-workspace-down = { };
    "Mod+Shift+I".action.move-workspace-up = { };

    # Mouse wheel bindings
    "Mod+WheelScrollDown" = {
      action.focus-workspace-down = { };
      cooldown-ms = 150;
    };
    "Mod+WheelScrollUp" = {
      action.focus-workspace-up = { };
      cooldown-ms = 150;
    };
    "Mod+Ctrl+WheelScrollDown" = {
      action.move-column-to-workspace-down = { };
      cooldown-ms = 150;
    };
    "Mod+Ctrl+WheelScrollUp" = {
      action.move-column-to-workspace-up = { };
      cooldown-ms = 150;
    };

    "Mod+WheelScrollRight".action.focus-column-right = { };
    "Mod+WheelScrollLeft".action.focus-column-left = { };
    "Mod+Ctrl+WheelScrollRight".action.move-column-right = { };
    "Mod+Ctrl+WheelScrollLeft".action.move-column-left = { };

    "Mod+Shift+WheelScrollDown".action.focus-column-right = { };
    "Mod+Shift+WheelScrollUp".action.focus-column-left = { };
    "Mod+Ctrl+Shift+WheelScrollDown".action.move-column-right = { };
    "Mod+Ctrl+Shift+WheelScrollUp".action.move-column-left = { };

    # Workspace numbers
    "Mod+1".action.focus-workspace = 1;
    "Mod+2".action.focus-workspace = 2;
    "Mod+3".action.focus-workspace = 3;
    "Mod+4".action.focus-workspace = 4;
    "Mod+5".action.focus-workspace = 5;
    "Mod+6".action.focus-workspace = 6;
    "Mod+7".action.focus-workspace = 7;
    "Mod+8".action.focus-workspace = 8;
    "Mod+9".action.focus-workspace = 9;

    "Mod+Ctrl+1".action.move-column-to-workspace = 1;
    "Mod+Ctrl+2".action.move-column-to-workspace = 2;
    "Mod+Ctrl+3".action.move-column-to-workspace = 3;
    "Mod+Ctrl+4".action.move-column-to-workspace = 4;
    "Mod+Ctrl+5".action.move-column-to-workspace = 5;
    "Mod+Ctrl+6".action.move-column-to-workspace = 6;
    "Mod+Ctrl+7".action.move-column-to-workspace = 7;
    "Mod+Ctrl+8".action.move-column-to-workspace = 8;
    "Mod+Ctrl+9".action.move-column-to-workspace = 9;

    # Window management
    "Mod+BracketLeft".action.consume-or-expel-window-left = { };
    "Mod+BracketRight".action.consume-or-expel-window-right = { };

    "Mod+Comma".action.consume-window-into-column = { };
    "Mod+Period".action.expel-window-from-column = { };

    "Mod+S".action.switch-preset-column-width = { };
    "Mod+F".action.maximize-column = { };
    "Mod+Shift+F".action.fullscreen-window = { };
    "Mod+Ctrl+F".action.spawn = [
      "sh"
      "-c"
      "niri msg action toggle-column-tabbed-display && niri msg action maximize-column"
    ];

    "Mod+C".action.center-column = { };
    "Mod+Ctrl+C".action.center-visible-columns = { };

    "Mod+Minus".action.set-column-width = "-10%";
    "Mod+Equal".action.set-column-width = "+10%";

    "Mod+Shift+Minus".action.set-window-height = "-10%";
    "Mod+Shift+Equal".action.set-window-height = "+10%";

    "Mod+V".action.toggle-window-floating = { };
    "Mod+Shift+V".action.switch-focus-between-floating-and-tiling = { };

    "Mod+W".action.toggle-column-tabbed-display = { };
    "Mod+Shift+S".action.spawn = [
      (toString (
        let
          selectRegion = pkgs.writeShellScript "screenshot-select-region" ''
            ${lib.getExe pkgs.grim} -g "$(${lib.getExe pkgs.slurp})" "$1"
            ${lib.getExe' pkgs.procps "pkill"} -x wayfreeze
          '';
        in
        pkgs.writeShellScript "screenshot-satty" ''
          capture=$(mktemp --suffix .png)
          trap 'rm -f "$capture"' EXIT
          ${lib.getExe pkgs.wayfreeze} --after-freeze-cmd "${selectRegion} $capture"
          [ -s "$capture" ] && ${lib.getExe pkgs.satty} --filename "$capture" --output-filename ~/Pictures/Screenshots/satty-$(date +%Y%m%d-%H%M%S).png
        ''
      ))
    ];
    "Ctrl+Print".action.screenshot-screen = { };
    "Alt+Print".action.screenshot-window = { };

    "Mod+Escape" = {
      action.toggle-keyboard-shortcuts-inhibit = { };
      allow-inhibiting = false;
    };
    "Mod+Shift+E".action.spawn = [
      (toString (
        pkgs.writeShellScript "power-menu" ''
          selected=$(printf "${
            lib.optionalString (host == "laptop") "🔒  Lock\\n"
          }🔄  Reboot\n⏻  Shutdown" | ${lib.getExe pkgs.anyrun} --plugins ${pkgs.anyrun}/lib/libstdin.so)
          case "$selected" in
            ${lib.optionalString (host == "laptop") "*Lock*) ${lib.getExe pkgs.swaylock-effects} ;;"}
            *Reboot*) ${pkgs.systemd}/bin/systemctl reboot ;;
            *Shutdown*) ${pkgs.systemd}/bin/systemctl poweroff ;;
          esac
        ''
      ))
    ];
    "Ctrl+Alt+Delete".action.quit = { };
    "Mod+Shift+P".action.power-off-monitors = { };
    "Mod+Shift+C".action.spawn = [
      (toString (
        pkgs.writeShellScript "cliphist-pick" ''
          ${lib.getExe pkgs.cliphist} list | ${lib.getExe pkgs.anyrun} --plugins ${pkgs.anyrun}/lib/libstdin.so | ${lib.getExe pkgs.cliphist} decode | ${pkgs.wl-clipboard}/bin/wl-copy
        ''
      ))
    ];
  }
  # Headsets send either key for the same button, depending on the playback
  # state they assume, so both toggle.
  // lib.genAttrs [ "XF86AudioPlay" "XF86AudioPause" ] (_: {
    action.spawn = [
      (lib.getExe pkgs.playerctl)
      "play-pause"
    ];
    allow-when-locked = true;
  })
  // lib.optionalAttrs (host == "laptop") {
    "XF86MonBrightnessUp".action.spawn = [
      "${lib.getExe pkgs.brightnessctl}"
      "set"
      "+5%"
    ];
    "XF86MonBrightnessDown".action.spawn = [
      "${lib.getExe pkgs.brightnessctl}"
      "set"
      "5%-"
    ];
  };

  outputs = lib.mkMerge [
    (lib.mkIf (host == "laptop") {
      "DP-1" = laptopExternal // {
        position = {
          x = 0;
          y = 0;
        };
      };
      "eDP-1" = laptopBuiltin // {
        position = {
          x = ((logical laptopExternal).width - (logical laptopBuiltin).width) / 2;
          y = (logical laptopExternal).height;
        };
      };
    })
    (lib.mkIf (host == "desktop") {
      "HP Inc. HP E27 G4 CNK1451WNL" = {
        mode = {
          width = 1920;
          height = 1080;
          refresh = 60.0;
        };
        scale = 1.0;
        position = {
          x = 0;
          y = 36;
        };
      };
      "Samsung Electric Company S34CG50 HNBX701094" = {
        mode = {
          width = 3440;
          height = 1440;
          refresh = 100.0;
        };
        scale = 1.25;
        position = {
          x = 1920;
          y = 0;
        };
      };
    })
  ];
}
