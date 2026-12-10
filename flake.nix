{
  description = "devShell for simulation and verification of IP blocks";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
  };

  outputs = { nixpkgs, nixpkgs-unstable, ... }:
  let
    pkgs = nixpkgs.legacyPackages.x86_64-linux;

    pythonEnv = pkgs.python312.withPackages (ps: with ps; [
      cocotb
      numpy
      pytest
      coverage
    ]);

    
    pkgs-unstable = nixpkgs-unstable.legacyPackages.x86_64-linux;

    pythonEnvUnstable = pkgs-unstable.python312.withPackages (ps: with ps; [
      cocotb
      numpy
      pytest
      coverage
    ]);
  in {
    devShells.x86_64-linux.default = pkgs.mkShell {
      packages = with pkgs; [
        verilator
        yosys
        sby
        bitwuzla
        btor2tools
        yices
        z3
        boolector
        surfer
        pythonEnv
      ];

      #workaround to allow pyrefly in vscodium to see the interpreter
      
      shellHook = ''
        ln -sfn ${pythonEnv} .nix-python 
      '';
    };

    devShells.x86_64-linux.unstable = pkgs.mkShell {
      packages = with pkgs-unstable; [
        verilator
        yosys
        sby
        bitwuzla
        yices
        z3
        boolector
        surfer
        pythonEnvUnstable
      ];

      shellHook = ''
        ln -sfn ${pythonEnvUnstable} .nix-python
      '';
    };
  };
}