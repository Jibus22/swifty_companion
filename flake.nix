{
  description = "swifty_companion: Flutter + Android toolchain";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      # Google ships no aarch64-linux SDK binaries, so no ARM Linux
      forAllSystems = nixpkgs.lib.genAttrs [
        "aarch64-darwin"
        "x86_64-linux"
      ];
    in
    {
      devShells = forAllSystems (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            config = {
              allowUnfree = true;
              android_sdk.accept_license = true;
            };
          };
          # The SDK lives in the read-only store, so Gradle can't download what's missing:
          # keep these in sync with Flutter's FlutterExtension.kt (compileSdk, ndkVersion) and AGP's build-tools.
          buildTools = "36.0.0";
          android = pkgs.androidenv.composeAndroidPackages {
            platformVersions = [ "36" ];
            buildToolsVersions = [ buildTools ];
            includeNDK = true;
            ndkVersions = [ "28.2.13676358" ];
            includeEmulator = false;
            includeSystemImages = false;
          };
          sdk = "${android.androidsdk}/libexec/android-sdk";
        in
        {
          default = pkgs.mkShell (
            {
              packages = [
                pkgs.flutter
                pkgs.jdk17
              ];
              # Flutter reads adb from $ANDROID_HOME/platform-tools; the `adb` you type is the global android-tools one.
              ANDROID_HOME = sdk;
              ANDROID_SDK_ROOT = sdk;
              JAVA_HOME = pkgs.jdk17.home;
            }
            // pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
              # Gradle's own aapt2 (from Maven) is a generic Linux binary that can't run on NixOS: use the SDK's.
              GRADLE_OPTS = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${sdk}/build-tools/${buildTools}/aapt2";
            }
          );
        }
      );
    };
}
