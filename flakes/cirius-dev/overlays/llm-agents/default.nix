{ inputs, ... }:
final: prev:
let
  upstream = (inputs.llm-agents.overlays.shared-nixpkgs final prev).llm-agents;
  codex = final.callPackage ./codex.nix { };
  t3code = upstream.t3code.override { inherit codex; };

  # Use OpenAI's current Desktop release until the upstream package catches up.
  desktopVersion = "26.1209.32027";
  desktopBaseUrl = "https://persistent.oaistatic.com/codex-app-prod";
  linuxDeb = architecture: hash: {
    url = "${desktopBaseUrl}/linux/deb/pool/main/c/chatgpt/chatgpt_${desktopVersion}_${architecture}.deb";
    inherit hash;
  };
  desktopSources = {
    x86_64-linux = linuxDeb "amd64" "sha256-g11ucJ+moXHLZvdMSyBMCAUFOdydc5Y/MM2eHLT3U2E=";
    aarch64-linux = linuxDeb "arm64" "sha256-IwLN6BFPzPVkx0gH7i+57fP3I/6VQB8u6KcXjBeYmBs=";
    aarch64-darwin = {
      url = "${desktopBaseUrl}/ChatGPT-darwin-arm64-${desktopVersion}.zip";
      hash = "sha256-iVOyQiVXu5ty2BdLfIR1u7PTYma4i9FCF4ts3+O1wpw=";
    };
  };
  desktopSource = desktopSources.${final.stdenv.hostPlatform.system} or null;
  chatgpt =
    if desktopSource != null && final.lib.versionOlder upstream.chatgpt.version desktopVersion then
      upstream.chatgpt.override {
        chatgpt-unwrapped = upstream.chatgpt.unwrapped.overrideAttrs {
          version = desktopVersion;
          src = final.fetchurl desktopSource;
        };
      }
    else
      upstream.chatgpt;
in
{
  llm-agents = upstream // {
    inherit chatgpt codex t3code;
    # These packages embed Codex or the T3 Code launcher in their wrappers.
    codex-acp = upstream.codex-acp.override { inherit codex; };
    t3code-desktop = upstream.t3code-desktop.override { inherit t3code; };
    kandev = upstream.kandev.override { inherit codex; };
  };
}
