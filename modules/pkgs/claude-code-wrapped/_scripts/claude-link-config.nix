{
  coreutils,
  findutils,
  writeShellApplication,
}:
writeShellApplication {
  name = "claude-link-config";
  runtimeInputs = [
    coreutils
    findutils
  ];
  inheritPath = false;
  text = builtins.readFile ./claude-link-config.sh;
}
