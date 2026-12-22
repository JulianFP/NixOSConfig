{ pkgs, ... }:

let
  python-packages =
    ps: with ps; [
      dbus-python # e.g. eduroam-cat relies on that
    ];
in
{

  #Activates ability to install fonts through home-manager
  fonts.fontconfig.enable = true;

  home.packages = with pkgs; [
    # Hyprland additions, desktop stuff
    wl-clipboard
    cliphist
    playerctl
    brightnessctl
    pulseaudio
    pavucontrol
    #networkmanagerapplet
    qt5.qtwayland
    qt6.qtwayland
    kdePackages.qtsvg # qt6 needs this to load icons
    ripgrep-all
    fortune # for hyprlock
    adwaita-icon-theme

    # CLI Applications
    file # needed for open command of lf
    tree
    unzip

    # Applications
    mullvad-vpn
    libreoffice-qt
    pdfarranger
    hunspell
    hunspellDicts.en_US
    hunspellDicts.de_DE
    xournalpp
    logseq
    keepassxc
    nextcloud-client
    signal-desktop
    iamb
    discord
    pcmanfm-qt
    kdePackages.ark
    kdePackages.filelight
    kdePackages.okular
    kdePackages.kcalc
    yubioath-flutter
    zotero
    spotify

    # Multimedia
    kdePackages.gwenview
    kdePackages.kimageformats
    kdePackages.qtimageformats
    vlc
    freetube
    spotdl
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    gst_all_1.gst-plugins-bad
    qpwgraph

    # Development
    #note: texlive (latex) is also installed in neovim config
    texliveFull
    typst
    lyx
    gcc
    cmake
    gnumake
    valgrind
    rustup
    arduino-ide
    (python3.withPackages python-packages)
    intellij-idea

    # Gaming
    wineWow64Packages.stagingFull
    winetricks
    gamescope
    lutris
    heroic
    protonup-qt
    supertuxkart
    prismlauncher

    # Fonts
    roboto
    roboto-mono
    font-awesome
    nerd-fonts.symbols-only # for waybar
    corefonts
    vista-fonts
  ];
}
