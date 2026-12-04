# Smart terminal feature:
# - Mod+T: If kitty is focused, open a new os-window in the focused window's cwd; otherwise launch kitty
# - Ctrl+T in kitty: Open new os-window in current dir (kitty-native)
# - `ssh` goes through the ssh kitten, so both bindings open the new window on the same remote host and
#   directory, reusing the existing connection.
# Requires kitty remote control (socket-only) so Mod+T can ask the focused kitty instance to do the launch.
{ pkgs, lib, ... }:

let
  kittySocket = "unix:/tmp/kitty-{kitty_pid}";

  smartTerminal = pkgs.writeShellScript "smart-terminal" ''
    focused=$(${lib.getExe pkgs.niri-unstable} msg focused-window 2>/dev/null)
    if echo "$focused" | ${lib.getExe pkgs.ripgrep} -q 'App ID: "kitty"'; then
      kitty_pid=$(echo "$focused" | ${pkgs.gawk}/bin/awk '/PID:/ {print $2}')
      ${lib.getExe pkgs.kitty} @ --to "unix:/tmp/kitty-$kitty_pid" \
        launch --type=os-window --cwd=current >/dev/null 2>&1 && exit 0
    fi
    exec ${lib.getExe pkgs.kitty}
  '';
in
{
  programs.niri.settings.binds."Mod+T".action.spawn = [ "${smartTerminal}" ];
  programs.kitty.keybindings."ctrl+t" = "launch --cwd=current --type=os-window";
  programs.kitty.settings = {
    allow_remote_control = "socket-only";
    listen_on = kittySocket;
  };
  programs.fish.functions.ssh = "kitten ssh $argv";
}
