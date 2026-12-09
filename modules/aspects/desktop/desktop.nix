{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    let
      # Upstream's extraWrapProgramArgs/runtimeDependencies wrapping is
      # broken on nixos-unstable right now (nixpkgs regression from
      # 3650b5b0e867: wrapProgram args are no longer shell-evaluated, so the
      # generated wrapper embeds a literal, unexpanded "$out" and quote
      # characters around zlib's lib path instead of a real path), so
      # localsend_app fails with "libz.so.1: cannot open shared object
      # file". Fixed upstream in nixpkgs@244096e7 (2026-12-03), but
      # nixos-unstable hasn't picked it up yet. Re-wrap on top with a
      # correct LD_LIBRARY_PATH until the channel catches up.
      localsend = pkgs.symlinkJoin {
        name = "localsend-wrapped-${pkgs.localsend.version}";
        paths = [ pkgs.localsend ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          rm $out/bin/localsend_app
          makeWrapper ${pkgs.localsend}/bin/localsend_app $out/bin/localsend_app \
            --prefix LD_LIBRARY_PATH : ${pkgs.lib.makeLibraryPath [ pkgs.zlib ]}
        '';
        meta = pkgs.localsend.meta // {
          mainProgram = "localsend_app";
        };
      };
    in
    {
      environment.systemPackages =
        with pkgs;
        [
          localsend
          inkscape
          gimp
          pinta
          copyq
          # bitwarden-desktop
          remmina
          samba
          meld
          darktable
          proton-vpn
          dbeaver-bin
          scribus
          cups-bjnp
          cups
          gparted
          vscode-fhs
          kdePackages.kdenlive
        ] ++ [ pkgs.libxcb-cursor pkgs.qt6.qtwayland ];

      services.gvfs.enable = true;
      services.dbus.enable = true;
      services.gnome.gnome-keyring.enable = true;

      services.printing = {
        enable = true;
        drivers = [ pkgs.cups-filters pkgs.cnijfilter2 ];
      };
      services.ipp-usb.enable = true;

      services.avahi = {
        enable = true;
        openFirewall = true;
        nssmdns4 = true;
        settings.publish = {
          "disable-publishing" = false;
          "publish-addresses" = true;
        };
      };

      # LocalSend discovery (UDP multicast) and transfer (HTTP).
      networking.firewall.allowedTCPPorts = [ 53317 ];
      networking.firewall.allowedUDPPorts = [ 53317 ];

      environment.variables = {
        QT_QPA_PLATFORM = "wayland";
        # Force GLib's poll-based (non-threaded) file monitor instead of
        # inotify. Sidesteps a recurring SIGSEGV in dconf clients (emacs,
        # remmina) where dconf's GDBus worker thread races the inotify
        # monitor's dispatch in g_file_monitor_source_dispatch. A prior
        # attempt at this used "polling", which isn't a real GIO module name
        # (only "poll" is) and silently did nothing.
        GIO_USE_FILE_MONITOR = "poll";
      };

      programs.dconf.enable = true;

      # OpenVPN3 needs its D-Bus/polkit services, not just the package.
      programs.openvpn3.enable = true;

      # dconf-service never exits on its own (it holds a permanent
      # GApplication use-count and only reacts to SIGTERM/SIGINT/SIGHUP) — so
      # every "Stopping/Stopped User preferences database" outside of an
      # actual shutdown is us restarting it. nixos-rebuild switch bounces it
      # on every generation because its store path changes, which races
      # against long-lived dconf clients (emacs, remmina) that still hold a
      # GFileMonitor/GDBus connection to the old instance, crashing them in
      # g_file_monitor_source_dispatch. Leave the already-running instance
      # alone across switches instead.
      systemd.user.services.dconf.restartIfChanged = false;

    };
}
