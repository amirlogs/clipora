{
  description = "Modern, keyboard-driven Wayland clipboard manager for Linux";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in {
        packages.default = pkgs.stdenv.mkDerivation rec {
          pname = "clipora";
          version = "1.0.0";
          src = ./.;

          nativeBuildInputs = [ pkgs.nodejs ];
          buildInputs = [
            pkgs.quickshell
            pkgs.wl-clipboard
            pkgs.wtype
            pkgs.jq
            pkgs.perl
            pkgs.tesseract
            pkgs.grim
            pkgs.slurp
          ];

          doCheck = true;
          checkPhase = ''
            node --test tests/*.test.js
          '';

          installPhase = ''
            make install DESTDIR=$out PREFIX=""
            install -Dm644 LICENSE $out/share/licenses/${pname}/LICENSE
          '';

          meta = with pkgs.lib; {
            description = "Modern, keyboard-driven Wayland clipboard manager for Linux";
            homepage = "https://github.com/amirlogs/clipora";
            license = licenses.mit;
            platforms = platforms.linux;
            mainProgram = "clipora";
          };
        };

        apps.default = flake-utils.lib.mkApp {
          drv = self.packages.${system}.default;
        };
      }
    );
}
