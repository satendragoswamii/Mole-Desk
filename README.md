<img src="Icon.png" width="104" alt="Mole Desk">

# Mole Desk

An independent SwiftUI dashboard for [Mole](https://github.com/tw93/Mole) on macOS. View disk usage, preview maintenance, copy reports and search recent cleanup sessions. Interactive commands open in Terminal. Live maintenance may delete files or change settings.

## Build locally

Use a Mac with Swift and the Command Line Tools installed. Mole must be available at `/opt/homebrew/bin/mo`. Tested with Mole 1.41.0 on Apple silicon.

Run these commands from the repository directory. The build creates or updates the locally signed app in the parent directory.

```sh
bash build.sh
open "../Mole Desk.app"
```

The build generates all icon sizes directly from Swift. No cleanup runs automatically.
