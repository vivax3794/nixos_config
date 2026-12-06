# KDL for options only the niri fork (~/coding/niri) understands.
let
  theme = import ../theme.nix;
in
''
  layout {
      anchor-right-on-shrink
  }

  window-rule {
      match app-id="^kitty$" title="^nvim( |$)"
      filler true
  }

  window-rule {
      match is-filler=true
      focus-ring {
          active-color "${theme.colors.purple}"
      }
  }

  binds {
      Mod+Ctrl+R { toggle-column-filler; }
  }
''
