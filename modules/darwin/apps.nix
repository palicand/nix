{
  config,
  lib,
  pkgs,
  ...
}:
{
  nix-homebrew.extraEnv = {
    # nix-homebrew's launcher omits this variable required by Homebrew's startup.
    HOMEBREW_ORIGINAL_BREW_FILE = "${config.homebrew.prefix}/bin/brew";
    HOMEBREW_NO_UPGRADE_AUTO_UPDATES_CASKS = "1";
    # update-report rejects nix-homebrew's fake "nix" revisions; equal SHAs mean "brew itself not updated".
    HOMEBREW_UPDATE_BEFORE = lib.strings.replicate 40 "0";
    HOMEBREW_UPDATE_AFTER = lib.strings.replicate 40 "0";
  };

  # The 1Password app only integrates with /usr/local/bin/op; any other op earlier on PATH shadows it.
  programs._1password.enable = true;

  homebrew = {

    enable = true;
    greedyCasks = false;
    onActivation = {
      autoUpdate = true;
      upgrade = false;
      # Homebrew 6.0 dropped `brew bundle --force-cleanup`, which nix-darwin still emits for "zap"/"uninstall" (aborting activation). Keep "none" until nix-darwin supports the 6.0 bundle CLI; prune manually with `brew bundle cleanup --file=<Brewfile>`.
      cleanup = "none";
    };
    global = {
      brewfile = true;
    };
    brews = [
      "gnupg"
      "pinentry-mac"
      "cloud-sql-proxy"
    ];

    # Taps are now managed by nix-homebrew in flake.nix
    casks = [
      # Development tools
      "gitkraken"
      "jetbrains-toolbox"
      "lens"
      "postman"
      "gcloud-cli"
      "visualvm"
      "wireshark-app"
      "zed"

      # System utilities
      "orbstack"
      "utm"
      "crystalfetch"
      "stats"
      "alfred"
      "cmux"
      "ghostty"
      "crossover"

      # Security & Privacy
      "mullvad-vpn"
      "nordlayer"
      "keepassxc"
      "1password"

      # Communication
      "signal"
      "slack"
      "microsoft-teams"
      "telegram"
      "whatsapp"
      "notion"

      # Knowledge management
      "obsidian"

      # Productivity (includes OneDrive)
      "microsoft-office"

      # Design & CAD
      "autodesk-fusion"

      # Media
      "spotify"
      "qbittorrent"
      "radarr"
      "sonarr"
      "prowlarr"
      "vlc"
      "netnewswire"

      # Gaming
      "steam"

      # AI
      "claude"
      "chatgpt"

      # Browsers & Desktop apps
      "google-chrome"
      "firefox"
      "tor-browser"
      "github"

      # Fonts
      "font-iosevka-nerd-font"
    ];
    masApps = { };
  };
}
