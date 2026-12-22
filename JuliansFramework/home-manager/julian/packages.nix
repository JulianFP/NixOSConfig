{ pkgs, ... }:

{
  home.packages = with pkgs; [
    libation
    darktable
    #work
    teams-for-linux
    slack
  ];
}
