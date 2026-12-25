{
  pkgs,
  lib,
  host,
  ...
}:

let
  # nixpkgs.config.rocmSupport is on for the desktop, which would otherwise make this an
  # uncached ROCm build. Vulkan matches ROCm for MoE models on RDNA4.
  llama-cpp =
    (pkgs.llama-cpp.override {
      vulkanSupport = true;
      rocmSupport = false;
    }).overrideAttrs
      (old: {
        cmakeFlags = old.cmakeFlags ++ [
          (lib.cmakeFeature "GGML_VULKAN_SHADERC_SOURCE_DIR" "${shadercSources old.src}")
        ];
      });

  # The Vulkan backend builds its own pinned Shaderc and would fetch it at build
  # time; this assembles the same checkout from the revisions upstream pins.
  shadercSources =
    src:
    let
      archives = lib.mapAttrs (_: pkgs.fetchurl) (
        lib.importJSON "${src}/ggml/src/ggml-vulkan/cmake/shaderc/sources.json"
      );
    in
    pkgs.runCommand "ggml-vulkan-shaderc-sources" { } ''
      unpack() {
        mkdir -p "$2"
        tar -xzf "$1" --strip-components=1 -C "$2"
      }
      unpack ${archives.shaderc} "$out"
      unpack ${archives.glslang} "$out/third_party/glslang"
      unpack ${archives.spirv-tools} "$out/third_party/spirv-tools"
      unpack ${archives.spirv-headers} "$out/third_party/spirv-headers"
    '';

  idleUnloadSeconds = 5 * 60;
  # Covers the first `-hf` download of a model, which happens inside the health-check window.
  firstLoadTimeoutSeconds = 60 * 60;
  # VRAM llama-server's --fit leaves free at load time, for the desktop and apps opened later.
  vramHeadroomMiB = 3 * 1024;
  promptBatchTokens = 2048;

  models = {
    qwen4-35b-a3b = {
      hf = "unsloth/Qwen4-35B-A3B-GGUF:Q6_K";
      args = [
        "--ctx-size ${toString (128 * 1024)}"
        # Large batches let prompt processing run the RAM-resident experts on the GPU.
        "--batch-size ${toString promptBatchTokens}"
        "--ubatch-size ${toString promptBatchTokens}"
        "--spec-type draft-mtp"
        "--spec-draft-n-max 2"
      ];
    };
  };
in
lib.mkIf (host == "desktop") {
  services.llama-swap = {
    enable = true;
    # The port stays closed in the firewall, so only localhost and the trusted tailscale0
    # interface can reach it; the laptop uses it over the tailnet.
    listenAddress = "0.0.0.0";
    settings = {
      healthCheckTimeout = firstLoadTimeoutSeconds;
      macros.llama-server = lib.concatStringsSep " " [
        (lib.getExe' llama-cpp "llama-server")
        "--port \${PORT}"
        # --fit only sizes the GPU/CPU split when layer and MoE offload flags are left unset.
        "--fit-target ${toString vramHeadroomMiB}"
        "--cache-type-k q8_0"
        "--cache-type-v q8_0"
        "--flash-attn on"
        "--no-host"
      ];
      models = lib.mapAttrs (_: model: {
        cmd = lib.concatStringsSep " " ([ "\${llama-server} -hf ${model.hf}" ] ++ model.args);
        ttl = idleUnloadSeconds;
      }) models;
    };
  };
}
