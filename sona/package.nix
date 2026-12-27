# Training For Writers for Sona and other Linux systems, packaged with Nix.
# Uses the ready-built Linux version (TrainingForWritersWithSona-Linux.tar.gz, made with
# "nvgt -c -plinux training_for_writers_with_sona.nvgt"), and gives it the libraries it needs.
# Charlotte and James talk with Piper, natural voices that run on this computer
# (tools/voice_helper.py, from rhasspy/piper-voices). Charlotte: the Kristin voice
# (LibriVox recordings, public domain). James: the Joe voice (CC0). If Piper
# cannot start, eSpeak NG talks instead.
{ lib, stdenv, fetchurl, makeWrapper, bundle ? null
, dbus, libarchive, libx11, libxext, libxcursor, libxi, libxrandr, libxfixes
, libxscrnsaver, libxrender, libxinerama, libxkbcommon, wayland, libGL
, libpulseaudio, alsa-lib, pipewire, speechd-minimal, udev, libdecor, espeak-ng
, piper-tts }:

let
  version = "1.9.2";
  voices = "https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US";
  cristyModel = fetchurl { url = "${voices}/kristin/medium/en_US-kristin-medium.onnx"; hash = "sha256-WEmVf5Kcv3IMJY+EWGktYQP/8vDj07GcgllHS7BqGNQ="; };
  cristyConfig = fetchurl { url = "${voices}/kristin/medium/en_US-kristin-medium.onnx.json"; hash = "sha256-VoFCbUrq0iGV3nBTHu7t20ZJPPr/xXZLLqPbc0KLZRw="; };
  marshallModel = fetchurl { url = "${voices}/joe/medium/en_US-joe-medium.onnx"; hash = "sha256-q/S5mONARcvQDq8FDeLeYg+B3tbri4WiSwIqHCs/CNI="; };
  marshallConfig = fetchurl { url = "${voices}/joe/medium/en_US-joe-medium.onnx.json"; hash = "sha256-m5GmUgkP+opJ42Vpr6msyOrSs6IqlQ6ObKEZFPPoXVY="; };
  libs = [ dbus.lib libarchive.lib libx11 libxext libxcursor libxi libxrandr
    libxfixes libxscrnsaver libxrender libxinerama libxkbcommon wayland libGL
    libpulseaudio alsa-lib pipewire speechd-minimal udev.out libdecor ];
in stdenv.mkDerivation {
  pname = "training-for-writers-with-sona";
  inherit version;
  src = if bundle != null then bundle else fetchurl {
    url = "https://github.com/sona-groop/training-for-writers-with-sona/releases/download/v${version}/TrainingForWritersWithSona-Linux.tar.gz";
    hash = "sha256-vxPahoz5BW+e/pyfTSjBl9uIFzyWGKceJ6cRstJyygs=";
  };
  sourceRoot = ".";
  nativeBuildInputs = [ makeWrapper ];
  # The program keeps its script at the end of the program file: leave it whole.
  dontStrip = true;
  dontPatchELF = true;
  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/training-for-writers-with-sona $out/bin $out/share/applications
    cp -r TrainingForWritersWithSona sounds fonts README.txt LICENSE $out/share/training-for-writers-with-sona/
    chmod +x $out/share/training-for-writers-with-sona/TrainingForWritersWithSona
    makeWrapper $out/share/training-for-writers-with-sona/TrainingForWritersWithSona $out/bin/training-for-writers-with-sona \
      --chdir $out/share/training-for-writers-with-sona \
      --set-default PULSE_LATENCY_MSEC 80 \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath libs} \
      --suffix PATH : ${lib.makeBinPath [ espeak-ng ]}
    install -m644 ${./training-for-writers-with-sona.desktop} $out/share/applications/training-for-writers-with-sona.desktop
    # Natural voices: the helper runs with Piper's own Python and libraries
    # (the first three lines of Piper's program set them up).
    v=$out/share/training-for-writers-with-sona/voices
    mkdir -p $out/libexec $v
    head -n 3 ${piper-tts}/bin/.piper-wrapped > $out/libexec/training-for-writers-with-sona-voices
    grep -q site.addsitedir $out/libexec/training-for-writers-with-sona-voices || { echo "Piper's program changed: update sona/package.nix"; exit 1; }
    cat ${../tools/voice_helper.py} >> $out/libexec/training-for-writers-with-sona-voices
    chmod +x $out/libexec/training-for-writers-with-sona-voices
    ln -s ${cristyModel} $v/cristy.onnx; ln -s ${cristyConfig} $v/cristy.onnx.json
    ln -s ${marshallModel} $v/marshall.onnx; ln -s ${marshallConfig} $v/marshall.onnx.json
    printf 'helper=%s\ncristy=%s\nmarshall=%s\n' $out/libexec/training-for-writers-with-sona-voices $v/cristy.onnx $v/marshall.onnx > $out/share/training-for-writers-with-sona/natural_voices.cfg
    runHook postInstall
  '';
  # Both voices really speak.
  doInstallCheck = true;
  installCheckPhase = ''
    $out/libexec/training-for-writers-with-sona-voices --check $out/share/training-for-writers-with-sona/voices/cristy.onnx $out/share/training-for-writers-with-sona/voices/marshall.onnx
  '';
  meta = {
    description = "1100 talking lessons in typing, spelling and writing sentences, read by Charlotte and James";
    homepage = "https://github.com/carol-weeks/training-for-writers-with-sona";
    license = lib.licenses.agpl3Plus;
    platforms = [ "x86_64-linux" ];
    mainProgram = "training-for-writers-with-sona";
  };
}
