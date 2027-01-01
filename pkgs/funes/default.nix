{
  lib,
  stdenvNoCC,
  fetchurl,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "funes";
  version = "1.16.0";

  src = fetchurl {
    url = "https://github.com/huggingface/funes/releases/download/v${finalAttrs.version}/funes-arm64-apple-darwin";
    sha256 = "f0ec32ca43a5f8a10bc4c4ef4db44b88766becb3a79c8a575a713b7b1ff6392b";
  };

  dontUnpack = true;
  dontBuild = true;
  # Preserve the exact bytes of Hugging Face's release binary.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 "$src" "$out/bin/funes"
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    test "$(HOME="$TMPDIR" "$out/bin/funes" --version)" = "funes $version"
    runHook postInstallCheck
  '';

  meta = {
    description = "Searchable memory of past AI agent sessions";
    homepage = "https://github.com/huggingface/funes";
    license = lib.licenses.asl20;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "aarch64-darwin" ];
    mainProgram = "funes";
  };
})
