# Insonnia

![Insonnia panel](docs/preview.png)

A small macOS menu bar app that keeps your Mac awake **even with the lid closed and on battery**, so long-running jobs (builds, agents, monitors) keep going.

Click the cup in the menu bar to open the panel:

- **Toggle**: stay awake until you turn it off.
- **15 min · 30 min · 1 h · 2 h · 4 h**: stay awake for that long, then go back to normal sleep, with a countdown. The timer still fires if the app is quit.
- **Battery guard**: on battery, it switches itself off at 10%.

A full cup means awake; an empty cup means normal sleep. The interface is in Italian.

## Requirements

- macOS 13 or later (Apple Silicon or Intel)
- Xcode Command Line Tools (`xcode-select --install`)

## Install

With Homebrew:

```sh
brew tap nunziogianfelice/tap
brew trust nunziogianfelice/tap
brew install --cask insonnia
```

Or download `Insonnia-<version>.pkg` from [Releases](https://github.com/nunziogianfelice/insonnia/releases). The package is not signed with an Apple Developer ID, so macOS may ask you to confirm before opening it.

From source:

```sh
git clone https://github.com/nunziogianfelice/insonnia.git
cd insonnia
./build.sh                      # builds ~/Applications/Insonnia.app and starts it at login
sudo sh install-permesso.sh     # one time: lets your user run only `pmset -a disablesleep 0|1` without a password
```

The permission file is `/etc/sudoers.d/insonnia`. It allows exactly two commands and nothing else, and `visudo` validates it before it is installed.

## Uninstall

```sh
launchctl bootout gui/$(id -u)/it.nunziogianfelice.insonnia
rm -rf ~/Applications/Insonnia.app ~/Library/LaunchAgents/it.nunziogianfelice.insonnia.plist "$HOME/Library/Application Support/Insonnia"
sudo rm /etc/sudoers.d/insonnia
sudo pmset -a disablesleep 0
```

## Caveats

- A closed Mac that stays awake in a bag gets warm. Use the timer for travel.
- `disablesleep` is a system-wide setting: if you uninstall while it is on, run `sudo pmset -a disablesleep 0`.

## Preview image

`docs/preview.png` is rendered from the real panel:

```sh
xcrun swiftc -D RENDER -parse-as-library Insonnia.swift tools/render.swift -o /tmp/render && /tmp/render
```

## License

MIT
