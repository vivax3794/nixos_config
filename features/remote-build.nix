{
  config,
  pkgs,
  lib,
  host,
  ...
}:

let
  isDesktop = host == "desktop";
  isLaptop = host == "laptop";

  # The laptop's nix-daemon runs as root and can't use viv's agent-backed key, so it
  # authenticates with its own passphrase-less key kept at builderKey on the laptop.
  builderKey = "/etc/nix/builder_ed25519";
  builderPubKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPVvlUiHVcfGaoox2ieJyhWIaOFGAidbPMSacbbG9kev root@laptop nix builder";
  builderUser = "nixremote";

  # Tailscale MagicDNS name; sshd on the desktop only listens through tailscale0.
  desktopHost = "desktop";
  desktopHostKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMv+zvRb2iUPSvCaDe4qXo+AMM6kvyXNUj5zBkvFdf7h";
  # One job per desktop thread, since most builds use only part of the CPU.
  desktopMaxJobs = 32;
  # Fails fast when the desktop is off instead of stalling on SSH.
  connectTimeoutSeconds = 3;
in
lib.mkMerge [
    (lib.mkIf isDesktop {
      users.users.${builderUser} = {
        isSystemUser = true;
        group = builderUser;
        # sshd runs the forced command through the login shell, which nologin refuses.
        useDefaultShell = true;
        openssh.authorizedKeys.keys = [
          ''restrict,command="${config.nix.package}/bin/nix-daemon --stdio" ${builderPubKey}''
        ];
      };
      users.groups.${builderUser} = { };
      services.openssh.settings.AllowUsers = [ builderUser ];
      # Lets the laptop upload the unsigned, locally built inputs of a build.
      nix.settings.trusted-users = [ builderUser ];
    })
    (lib.mkIf isLaptop {
      nix.distributedBuilds = true;
      # With local slots free, Nix builds locally whenever the desktop is momentarily
      # full, which lands arbitrary large builds on the laptop. Building only remotely
      # keeps them on the desktop; when it's unreachable, pass `--max-jobs auto`.
      nix.settings.max-jobs = 0;
      nix.settings.builders-use-substitutes = true;
      nix.buildMachines = [
        {
          hostName = desktopHost;
          sshUser = builderUser;
          sshKey = builderKey;
          protocol = "ssh-ng";
          system = pkgs.stdenv.hostPlatform.system;
          maxJobs = desktopMaxJobs;
          supportedFeatures = [
            "nixos-test"
            "benchmark"
            "big-parallel"
            "kvm"
          ];
        }
      ];
      programs.ssh.knownHosts.${desktopHost}.publicKey = desktopHostKey;
      # Away from home, outputs come back through the desktop's slow upload, and Nix
      # sends them uncompressed.
      programs.ssh.extraConfig = ''
        Host ${desktopHost}
          ConnectTimeout ${toString connectTimeoutSeconds}
          Compression yes
      '';
    })
  ]
