let
  inherit (import ./secrets/host-keys.nix)
    tower
    leod
    aaron
    pi
    daddy
    peira
    ;
  ageKeys = import ./secrets/age-keys.nix;

  allLinux = [
    tower
    leod
    pi
    peira
  ];
  allLinuxWorkstations = [
    tower
    leod
  ];
  allWorkstations = [
    tower
    leod
    aaron
  ];
  allMachines = allLinux ++ [ aaron ];
in
{
  "secrets/openai-api-key.age".publicKeys = allWorkstations;
  "secrets/gemini-api-key.age".publicKeys = allWorkstations;
  "secrets/wifi.age".publicKeys = [
    ageKeys.leod
    ageKeys.tower
  ];
  "secrets/tailscale-authkey.age".publicKeys = allMachines;
  "secrets/apple-pimsync-password.age".publicKeys = allLinuxWorkstations;
  "secrets/soft-password.age".publicKeys = allLinux;
  "secrets/ddclient-password-etiennerobert-com.age".publicKeys = [ tower ];
  "secrets/umami-app-secret.age".publicKeys = [ daddy ];
  "secrets/nix-access-tokens.age".publicKeys = allWorkstations;
  "secrets/github-runner-token.age".publicKeys = allWorkstations;
  "secrets/hass-token.age".publicKeys = allWorkstations;
  "secrets/immich-api-key.age".publicKeys = allWorkstations;
  "secrets/gmail-app-password.age".publicKeys = allLinuxWorkstations;
  "secrets/c411-api-key.age".publicKeys = [
    tower
    peira
  ];
  "secrets/jellyfin-api-key.age".publicKeys = [
    tower
    peira
  ];
  "secrets/a1-access-code.age".publicKeys = [ tower ];
  "secrets/atuin-key.age".publicKeys = allMachines;
  "secrets/atuin-password.age".publicKeys = allMachines;
  "secrets/riot-api-key.age".publicKeys = [ daddy ];
  "secrets/harmonia-signing-key.age".publicKeys = [ tower ];
  "secrets/dispatch-claude-token.age".publicKeys = [ tower ];
  "secrets/dispatch-github-token.age".publicKeys = [ tower ];
  "secrets/syncthing-leod-cert.age".publicKeys = [ leod ];
  "secrets/syncthing-leod-key.age".publicKeys = [ leod ];
  "secrets/syncthing-tower-cert.age".publicKeys = [ tower ];
  "secrets/syncthing-tower-key.age".publicKeys = [ tower ];
  "secrets/syncthing-pi-cert.age".publicKeys = [ pi ];
  "secrets/syncthing-pi-key.age".publicKeys = [ pi ];
  "secrets/ssh-soft-leod.age".publicKeys = [ leod ];
  "secrets/ssh-soft-tower.age".publicKeys = [ tower ];
  "secrets/leod-disk-passphrase.age".publicKeys = [ leod ];
  "secrets/leod-tpm-pin.age".publicKeys = [ leod ];
  "secrets/radicale-users.age".publicKeys = allLinuxWorkstations ++ [ peira ];
  "secrets/diablerie-smtp.age".publicKeys = allLinuxWorkstations ++ [ peira ];
  "secrets/ntfy-password.age".publicKeys = allMachines;
  "secrets/smb-credentials.age".publicKeys = [
    tower
    leod
  ];
}
