{
  config,
  lib,
  pkgs,
  ...
}:

let
  username = "julian";

  # Change this if your installed UWSM session has a different filename.
  hyprlandSession = "hyprland-uwsm.desktop";

  # Write the desired session before terminating the current one.
  setNextSession = session: ''
    stateDir="''${XDG_STATE_HOME:-''${HOME}/.local/state}/steam-session-switcher"
    mkdir -p "$stateDir"

    tmp="$stateDir/next-session.$$"
    printf '%s\n' '${session}' > "$tmp"
    mv -f "$tmp" "$stateDir/next-session"
  '';

  # Command Steam invokes when selecting "Switch to Desktop".
  steamosSessionSelect = pkgs.writeShellScriptBin "steamos-session-select" ''
    set -eu

    ${setNextSession "hyprland"}

    # Ask the running Steam client to shut down.
    ${lib.getExe config.programs.steam.package} -shutdown || true
  '';

  # Command available in Hyprland to return to Gaming Mode.
  switchToGaming = pkgs.writeShellScriptBin "switch-to-gaming" ''
    set -eu

    ${setNextSession "gamescope"}

    # Stop Hyprland session
    uwsm stop
  '';

  # The session SDDM always logs into.
  sessionDispatcher = pkgs.writeShellScriptBin "steam-session-dispatcher" ''
    set -eu

    stateDir="''${XDG_STATE_HOME:-''${HOME}/.local/state}/steam-session-switcher"
    stateFile="$stateDir/next-session"

    nextSession="gamescope"

    if [ -f "$stateFile" ]; then
      IFS= read -r nextSession < "$stateFile" || true
      rm -f "$stateFile"
    fi

    case "$nextSession" in
      gamescope)
        exec steam-gamescope
        ;;

      hyprland)
        exec uwsm start ${hyprlandSession}
        ;;

      *)
        echo "Unknown session: $nextSession" >&2
        exec steam-gamescope
        ;;
    esac
  '';

  # Register our dispatcher as a Wayland session.
  dispatcherSession =
    (pkgs.writeTextDir "share/wayland-sessions/steam-session-dispatcher.desktop" ''
      [Desktop Entry]
      Name=Steam Session Dispatcher
      Comment=Start Gamescope or Hyprland
      Exec=${sessionDispatcher}/bin/steam-session-dispatcher
      Type=Application
    '').overrideAttrs
      (_: {
        passthru.providedSessions = [ "steam-session-dispatcher" ];
      });

  # Desktop/application-menu entry to return to Gamescope.
  returnToGamingDesktop = pkgs.writeTextDir "share/applications/return-to-gaming.desktop" ''
    [Desktop Entry]
    Name=Return to Gaming Mode
    Comment=Switch to Steam Gaming Mode
    Exec=${switchToGaming}/bin/switch-to-gaming
    Icon=steam
    Terminal=false
    Type=Application
    Categories=Game;
  '';

in
{
  programs = {
    gamescope = {
      enable = true;
      capSysNice = true;
    };
    steam = {
      enable = true;
      gamescopeSession = {
        enable = true;
        args = [
          "-W"
          "1920"
          "-H"
          "1080"
          "-f"
          "-e"
        ];
        steamArgs = [
          "-gamepadui"
          "-pipewire-dmabuf"
          "-steamos3"
        ];
      };
    };
  };

  services.displayManager = {
    sddm = {
      enable = true;
      wayland.enable = true;
    };

    # Always log into our dispatcher.
    defaultSession = "steam-session-dispatcher";

    autoLogin = {
      enable = true;
      user = username;
    };

    sddm.autoLogin.relogin = true;

    sessionPackages = [
      dispatcherSession
    ];
  };

  environment.systemPackages = [
    sessionDispatcher
    steamosSessionSelect
    switchToGaming
    returnToGamingDesktop
  ];
}
