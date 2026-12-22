{ ... }:

# storage saving options for storage constrained hosts (activated via the storageOptimised option in flake.nix)
{
  hardware.enableRedistributableFirmware = false;
  documentation.enable = false;
  services.journald.settings.Journal.SystemMaxUse = "200M";
}
