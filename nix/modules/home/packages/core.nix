# Shell, editor, git and the everyday CLI tools -- what every host needs.
{
  available,
  lib,
  pkgs,
  ...
}:
{
  home.packages =
    available (
      with pkgs;
      [
        asciinema
        bash
        bat
        bat-extras.batdiff
        bat-extras.batgrep
        bat-extras.batman
        bat-extras.batpipe
        bat-extras.batwatch
        bat-extras.prettybat
        bitwarden-cli
        btop
        chafa
        colordiff
        coreutils
        delta
        direnv
        exiftool
        eza
        fastfetch
        fd
        ffmpeg
        fzf
        gawk
        gh
        ghq
        glow
        gnumake
        gnupg
        gping
        htop
        imagemagick
        jq
        # shortcut: nixpkgs lags upstream (0.68.0); drop when nixpkgs reaches 0.69.0.
        (lazygit.overrideAttrs (old: rec {
          version = "0.69.0";
          src = old.src.override {
            tag = "v${version}";
            hash = "sha256-/Q3rI0vrPCjG4s8tEGkwrOjGQ/816LqpPdVGRKhTEV8=";
          };
        }))
        mise
        mosh
        neovim
        nkf
        nmap
        pandoc
        poppler-utils
        pwgen
        ripgrep
        socat
        source-highlight
        starship
        stow
        tldr
        tmux
        translate-shell
        tree
        tree-sitter
        unbound
        # shortcut: nixpkgs viddy omits SQLite dependencies; remove when fixed upstream.
        (viddy.overrideAttrs (old: {
          nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkg-config ];
          buildInputs = (old.buildInputs or [ ]) ++ [ sqlite ];
        }))
        watch
        wget
        worktrunk
        yazi
        yq-go
        zoxide
        zsh-autosuggestions
        zsh-powerlevel10k
        zsh-syntax-highlighting
        zsh-you-should-use
      ]
    )
    # macOS ships BSD ifconfig/ping/hostname etc.; inetutils' GNU versions would
    # shadow them on PATH with incompatible flags (e.g. `ping -t`).
    ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.inetutils ]
    # macOS dropped telnet (whois/traceroute/sftp it still ships), so link just
    # that one out of inetutils.
    ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
      (pkgs.runCommand "inetutils-telnet" { } ''
        mkdir -p $out/bin
        ln -s ${pkgs.inetutils}/bin/telnet $out/bin/
      '')
    ];
}
