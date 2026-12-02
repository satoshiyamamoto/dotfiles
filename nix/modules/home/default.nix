# The home-manager core every host shares, macOS or Linux: packages and dotfile
# links. Only home-manager options belong under this directory -- the account
# (home.username / home.homeDirectory) is supplied by whoever imports it.
{
  imports = [
    ./files.nix
    ./packages
    ./rex.nix
  ];

  home.stateVersion = "26.05";
}
