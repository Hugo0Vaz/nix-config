{
  flake.modules.nixos.nixosServerConfiguration =
    { inputs, pkgs, ... }: {
      imports = [
        inputs.self.modules.nixos.nixosServerHardwareConfiguration
        inputs.self.modules.nixos.nix-settings
        inputs.self.modules.nixos.abnt2
        inputs.self.modules.nixos.cli-base
        inputs.self.modules.nixos.hugo
        inputs.self.modules.nixos.neovim
        inputs.self.modules.nixos.openssh
        inputs.self.modules.nixos.ssh-authorized-keys
        inputs.self.modules.nixos.podman
        inputs.self.modules.nixos.shell
        inputs.self.modules.nixos.sops
        inputs.self.modules.nixos.starship
        inputs.self.modules.nixos.tailscale
        inputs.self.modules.nixos.tmux
        inputs.self.modules.nixos.searx
        inputs.self.modules.nixos.vaultwarden
        inputs.self.modules.nixos.grub
        inputs.self.modules.nixos.linode-networking
        inputs.self.modules.nixos.privatebin
        inputs.self.modules.nixos.mariadb
        inputs.self.modules.nixos.firefly-iii
        inputs.self.modules.nixos.blog
        inputs.self.modules.nixos.glance
        inputs.self.modules.nixos.jellyfinPublicProxy
        inputs.self.modules.nixos.gnupg
      ];

      nix.settings = {
        max-jobs = 1;
        cores = 1;
        stalled-download-timeout = 600;
        download-attempts = 10;
      };

      nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 7d";
      };

      networking.hostName = "nixos-server";
      system.stateVersion = "25.11";
    };
}
