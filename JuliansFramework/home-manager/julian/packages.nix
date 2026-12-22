{ pkgs, ... }:

{
  home.packages = with pkgs; [
    darktable
    #work
    teams-for-linux
    slack
  ];
}
