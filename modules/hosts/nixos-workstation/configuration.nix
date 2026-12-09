{
  flake.modules.nixos.nixosWorkstationConfiguration =
    { inputs, ... }: {
      imports = [
        inputs.self.modules.nixos.nixosWorkstationHardwareConfiguration
        inputs.self.modules.nixos.nix-settings
        inputs.self.modules.nixos.abnt2
        inputs.self.modules.nixos.audio
        inputs.self.modules.nixos.browsers
        inputs.self.modules.nixos.cli-tools
        inputs.self.modules.nixos.coding-agents
        inputs.self.modules.nixos.dark-theme
        inputs.self.modules.nixos.desktop
        inputs.self.modules.nixos.docgen
        inputs.self.modules.nixos.emacs
        inputs.self.modules.nixos.hugo
        inputs.self.modules.nixos.gnome
        inputs.self.modules.nixos.kde
        inputs.self.modules.nixos.local-time
        inputs.self.modules.nixos.niri
        inputs.self.modules.nixos.nvidia
        inputs.self.modules.nixos.neovim
        inputs.self.modules.nixos.office
        inputs.self.modules.nixos.openssh
        inputs.self.modules.nixos.pcloud
        inputs.self.modules.nixos.remote-desktop
        inputs.self.modules.nixos.ssh-authorized-keys
        inputs.self.modules.nixos.nixarr
        inputs.self.modules.nixos.downloaders
        inputs.self.modules.nixos.podman
        inputs.self.modules.nixos.shell
        inputs.self.modules.nixos.sops
        inputs.self.modules.nixos.starship
        inputs.self.modules.nixos.systemd-boot
        inputs.self.modules.nixos.tailscale
        inputs.self.modules.nixos.winboat
        inputs.self.modules.nixos.terminals
        inputs.self.modules.nixos.tmux
        inputs.self.modules.nixos.nix-config-sync-check
        inputs.self.modules.nixos.gnupg

      ];

      # Desktop environment: GNOME (KDE Plasma kept available but disabled).
      my.gnome.enable = true;
      my.kde.enable = false;

      my.nixConfigSyncCheck.repoPath = "/home/hugomvs/Projetos/nix-config";
      my.nixConfigSyncCheck.withNotifications = true;
      my.nixConfigSyncCheck.notificationInterval = 1800;
      my.nixConfigSyncCheck.withTray = true;

      services.piAgent.piDotfileRoot = "/home/hugomvs/Projetos/nix-config/modules/dotfiles/pi/";

      services.nixarr = {
        enable = true;
        vpn.enable = true;
        sabnzbd.enable = true;
        flaresolverr.enable = true;
      };

      services.downloaders = {
        enable = true;
        vpn.enable = true;
      };

      networking.hostName = "nixos-workstation";
      networking.networkmanager.enable = true;
      system.stateVersion = "25.11";
    };
}
