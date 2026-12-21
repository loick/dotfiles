# Installation

Clone this repository, and run the install script.

```sh
git clone https://github.com/loick/dotfiles.git
cd dotfiles
./install.sh
```

## Android

The installer sets up Android Studio, the Android CLI and the SDK for a physical
device. Review the [Android SDK terms](https://developer.android.com/studio/terms)
before running it. Open a new terminal to use Android Studio's JDK unless you
already set `JAVA_HOME`.

Enable USB debugging on the phone, connect it via USB and run `adb devices`.
Authorize the Mac on the phone, then run `adb devices` again to check for `device`.

## T3 Code

The installer sets up a Git clean filter for the linked T3 JSON files. Git
sorts object keys and normalizes whitespace with jq without rewriting the
working files. Preference changes, including device IDs, still appear in diffs.

For an existing clone, run this once per clone with jq installed.

```sh
sh t3/setup-filter.sh
```
