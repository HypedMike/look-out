# Look Out

A tiny macOS menu bar app that reminds you to look out of the window every 20 minutes, to give your eyes a break from the screen.

Click a reminder and a small window counts down 20 seconds while you look at something far away, then closes by itself.

## Features

- Lives in the menu bar (👁) with no Dock icon
- Sends a notification every 20 minutes, with a sound and a varied message
- Clicking the notification opens a 20-second countdown window (you can skip it)
- Menu with the time until the next reminder, **Remind Me Now**, **Reset Timer**, **Pause/Resume** and **Launch at Login**
- Starts a fresh 20 minutes when your Mac wakes from sleep
- Native Swift and AppKit, with no dependencies

Requires macOS 13 or later on an Apple silicon Mac.

## Install

### Download

1. Get `LookOut.zip` from the latest release on the Releases page, or from a recent Build run on the Actions page.
2. Unzip it and move `LookOut.app` to your Applications folder.
3. The app isn't signed with an Apple Developer ID, so macOS blocks it the first time. Right-click the app and choose **Open**, or run:

   ```sh
   xattr -dr com.apple.quarantine /Applications/LookOut.app
   ```

### Build from source

You need the Xcode Command Line Tools (`xcode-select --install`).

```sh
./build.sh           # builds build/LookOut.app
./build.sh install   # also copies it to ~/Applications and launches it
```

## First run

- **Allow notifications** when macOS asks. If you missed the prompt, turn them on in System Settings → Notifications → Look Out.
- If you want reminders to stay on screen until you dismiss them, set the notification style to **Alerts** instead of **Banners**.
- To start the app automatically, choose **Launch at Login** from the menu.

To test it without waiting 20 minutes, choose **Remind Me Now** from the menu and click the notification.

## Troubleshooting

**The notification icon is blank or white.** macOS has kept the old icon. Run `killall NotificationCenter`, or log out and back in.

**No notifications appear.** Check that notifications are on for Look Out in System Settings, and that Focus / Do Not Disturb isn't active.

## Customizing

- **Reminder interval:** change `interval` in [Sources/main.swift](Sources/main.swift).
- **Countdown length:** change `CountdownWindow(seconds: 20)` in [Sources/main.swift](Sources/main.swift).
- **Reminder messages:** edit the `messages` list in [Sources/main.swift](Sources/main.swift).

Run `./build.sh install` again after making changes.

## Project layout

| Path | What it is |
| --- | --- |
| [Sources/main.swift](Sources/main.swift) | The app: menu bar item, timer and notifications |
| [Sources/CountdownWindow.swift](Sources/CountdownWindow.swift) | The 20-second countdown window |
| [Tools/make-icon.swift](Tools/make-icon.swift) | Draws the app icon in code at build time |
| [build.sh](build.sh) | Compiles, bundles and signs `LookOut.app` |
| [.github/workflows/build.yml](.github/workflows/build.yml) | GitHub Actions: builds on every push and publishes releases for `v*` tags |

## Releasing

Push a tag that starts with `v`:

```sh
git tag v1.0
git push --tags
```

The workflow builds the app and attaches `LookOut.zip` to a new GitHub Release.
