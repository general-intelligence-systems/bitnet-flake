{
  description = "Run Microsoft BitNet 1-bit LLM inference via bitnet.cpp";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      supportedSystems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" "x86_64-darwin" ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;
      pkgsFor = system: import nixpkgs { inherit system; };

      models = builtins.fromJSON (builtins.readFile ./models.json);

      mkBitnetRunner = pkgs: name: model:
        pkgs.writeShellApplication {
          name = "bitnet-${name}";
          runtimeInputs = with pkgs; [
            python311
            cmake
            ninja
            llvmPackages_18.clang
            llvmPackages_18.openmp
            git
          ];
          text = ''
            CACHE_DIR="''${HOME}/.cache/bitnet"
            REPO_DIR="''${CACHE_DIR}/BitNet"
            VENV_DIR="''${CACHE_DIR}/venv"
            HF_REPO="${model.hf_repo}"
            MODEL_NAME="${model.model_name}"

            # Allow -march=native so AVX2 intrinsics are enabled
            unset NIX_ENFORCE_NO_NATIVE

            mkdir -p "''${CACHE_DIR}"

            # Clone once
            if [ ! -d "''${REPO_DIR}/.git" ]; then
              echo "Cloning BitNet repository..."
              git clone --recursive https://github.com/microsoft/BitNet.git "''${REPO_DIR}"
            fi

            cd "''${REPO_DIR}"

            # Patch const-correctness bug in upstream (clang is stricter than gcc)
            if grep -q 'int8_t \* y_col = y' src/ggml-bitnet-mad.cpp 2>/dev/null; then
              sed -i 's/int8_t \* y_col = y + col \* by;/const int8_t * y_col = y + col * by;/g' src/ggml-bitnet-mad.cpp
            fi

            # Create venv + install Python deps once
            if [ ! -d "''${VENV_DIR}" ]; then
              echo "Creating Python virtual environment..."
              python3 -m venv "''${VENV_DIR}"
              "''${VENV_DIR}/bin/pip" install -r requirements.txt
            fi

            # Add venv to PATH so huggingface-cli and other tools are found
            export PATH="''${VENV_DIR}/bin:''${PATH}"

            # Only run the expensive setup (cmake + model download) when needed
            GGUF="models/''${MODEL_NAME}/ggml-model-i2_s.gguf"
            if [ -x "build/bin/llama-cli" ] && [ -f "''${GGUF}" ]; then
              echo "Binary and model already present, skipping setup."
            else
              echo "Running setup_env.py for ''${HF_REPO}..."
              "''${VENV_DIR}/bin/python" setup_env.py --hf-repo "''${HF_REPO}" -q i2_s
            fi
            if [ $# -gt 0 ]; then
              "''${VENV_DIR}/bin/python" run_inference.py -m "''${GGUF}" "$@"
            else
              "''${VENV_DIR}/bin/python" run_inference.py -m "''${GGUF}" -p "You are a helpful assistant" -cnv
            fi
          '';
        };
    in
    {
      packages = forAllSystems (system:
        let
          pkgs = pkgsFor system;
          runners = builtins.mapAttrs (name: model: mkBitnetRunner pkgs name model) models;
        in
        runners // { default = runners.bitnet-2B-4T; }
      );

      devShells = forAllSystems (system:
        let
          pkgs = pkgsFor system;
        in
        {
          default = pkgs.mkShell {
            buildInputs = with pkgs; [
              cmake
              ninja
              llvmPackages_18.clang
              llvmPackages_18.openmp
              (python3.withPackages (ps: with ps; [
                numpy
                sentencepiece
                tqdm
                requests
                huggingface-hub
              ]))
            ];

            shellHook = ''
              echo "bitnet.cpp dev environment loaded"
              echo "Compiler: $(clang --version | head -n 1)"
            '';
          };
        });
    };
}
