{ lib, pkgs, modulesPath, ... }:

{
  imports = [
    (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix")
  ];

  system.nixos.variant_id = "installer";

  networking.hostName = "nixos-installer";
  networking.wireless.enable = lib.mkForce false;

  boot.loader.timeout = lib.mkForce 5;

  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = lib.mkForce "prohibit-password";
      PasswordAuthentication = lib.mkForce false;
      KbdInteractiveAuthentication = lib.mkForce false;
      PubkeyAuthentication = true;
    };
  };

  users.users.root.openssh.authorizedKeys.keyFiles = [
    ./authorized_keys
  ];

  networking.firewall = {
    enable = true;
    allowedTCPPorts = [ 22 ];
  };

  zramSwap = {
    enable = true;
    memoryPercent = 300;
    algorithm = "lz4";
  };

  environment.systemPackages = with pkgs; [
    parted gptfdisk dosfstools e2fsprogs util-linux
  ];

  isoImage.squashfsCompression = "zstd -Xcompression-level 3";

  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    max-jobs = 1;
    cores = 1;
  };
}
