{
  # Remote access to the niri session over VNC (wayvnc), reachable only
  # through the tailnet. Client: Remmina (already shipped by `desktop`).
  #
  # No VNC authentication: tailscale0 is a trusted firewall interface (see the
  # `tailscale` aspect) and WireGuard already encrypts/authenticates peers, so
  # the port is deliberately NOT opened in networking.firewall — it is closed
  # on every other interface.
  flake.modules.nixos.remote-desktop =
    { inputs, config, lib, ... }:
    let
      cfg = config.my.remoteDesktop;
    in
    {
      options.my.remoteDesktop = {
        port = lib.mkOption {
          type = lib.types.port;
          default = 5900;
          description = "TCP port wayvnc listens on (reachable via tailscale0 only).";
        };

        keyboard = {
          layout = lib.mkOption {
            type = lib.types.str;
            default = config.services.xserver.xkb.layout;
            defaultText = lib.literalExpression "config.services.xserver.xkb.layout";
            description = "XKB layout for wayvnc's virtual keyboard (otherwise it defaults to us).";
          };

          variant = lib.mkOption {
            type = lib.types.str;
            default = config.services.xserver.xkb.variant;
            defaultText = lib.literalExpression "config.services.xserver.xkb.variant";
            description = "XKB variant for wayvnc's virtual keyboard.";
          };
        };
      };

      config = {
        home-manager.sharedModules = [
          inputs.self.modules.homeManager.remote-desktop
          {
            my.remoteDesktop = {
              inherit (cfg) port;
              keyboard = { inherit (cfg.keyboard) layout variant; };
            };
          }
        ];

        assertions = [
          {
            assertion = config.services.tailscale.enable;
            message = "remote-desktop: wayvnc runs without authentication and relies on the tailnet; import the `tailscale` aspect.";
          }
          {
            assertion = config.programs.niri.enable;
            message = "remote-desktop: wayvnc is bound to niri.service; import the `niri` aspect.";
          }
        ];
      };
    };

  flake.modules.homeManager.remote-desktop =
    { lib, config, ... }:
    let
      cfg = config.my.remoteDesktop;
    in
    {
      options.my.remoteDesktop = {
        port = lib.mkOption {
          type = lib.types.port;
          default = 5900;
          description = "TCP port wayvnc listens on.";
        };

        keyboard = {
          layout = lib.mkOption {
            type = lib.types.str;
            default = "us";
            description = "XKB layout for wayvnc's virtual keyboard.";
          };

          variant = lib.mkOption {
            type = lib.types.str;
            default = "";
            description = "XKB variant for wayvnc's virtual keyboard.";
          };
        };
      };

      config = {
        services.wayvnc = {
          enable = true;
          autoStart = true;
          # Same pattern as dms.service: only run inside niri. KDE/GNOME also
          # reach graphical-session.target but lack the wlr screencopy /
          # virtual-input protocols wayvnc needs.
          systemdTarget = "niri.service";
          settings = {
            address = "0.0.0.0";
            inherit (cfg) port;
          };
        };

        systemd.user.services.wayvnc = {
          Unit.BindsTo = [ "niri.service" ];
          Service = {
            # libxkbcommon falls back to these when wayvnc gets no -k flag;
            # without them remote keystrokes are mapped through a us keymap
            # and accents/ç come out wrong on ABNT2.
            Environment = [
              "XKB_DEFAULT_LAYOUT=${cfg.keyboard.layout}"
            ] ++ lib.optional (cfg.keyboard.variant != "") "XKB_DEFAULT_VARIANT=${cfg.keyboard.variant}";
            Restart = "on-failure";
            RestartSec = 2;
          };
        };
      };
    };
}
