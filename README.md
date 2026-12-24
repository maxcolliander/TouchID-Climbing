# Touch ID Climbing

A Mac menu bar app that makes your Mac ask for your password instead of Touch ID for a set time after you climb, and then switches back.

It exists because Touch ID often doesn't recognise fingertips worn down by climbing. The app finds your climbing sessions in your calendar. It reads the calendar on your Mac and sends nothing anywhere.

## What it covers

| Where | During the rest |
|---|---|
| Lock screen | Asks for your password |
| The Passwords app and other prompts with Apple's **Use Password…** button | Open on the password field. This needs the Accessibility permission |
| Passkeys, Apple Pay, and filling in saved passwords in Safari | Still ask for your finger first. See [Known limitations](#known-limitations) |

macOS has no setting that switches off Touch ID in apps and keeps your fingerprints. The app presses **Use Password…** for you instead, so it can't skip prompts without that button.

## Known limitations

**Passkeys still ask for Touch ID during a rest.** When you sign in to a website or app with a passkey, macOS shows its own prompt, which has no **Use Password…** button for the app to press. macOS offers your Mac password there only after Touch ID has failed.

To sign in with a passkey during a rest, touch the sensor until macOS offers **Sign in with Password**, then type your Mac password. If the website also accepts a password or another sign-in method, you can choose that instead.

**Safari still asks for Touch ID to fill in a saved password.** That prompt has no **Use Password…** button either. During a rest, you can open the Passwords app with your Mac password and copy the password from there.

## Requirements

- A Mac with an M-series chip and Touch ID, built in or on a Magic Keyboard, with at least one fingerprint added
- macOS 14 or later
- An administrator account
- Apple's command line tools, version 16 or later, or Xcode 16 or later

On a Mac managed by a company or school, its settings may block the change. The installer checks this.

## Install

1. If you don't have the command line tools, install them in Terminal:

   ```sh
   xcode-select --install
   ```

2. Download and install the app:

   ```sh
   git clone https://github.com/maxcolliander/TouchID-Climbing.git
   cd TouchID-Climbing
   ./install.sh
   ```

3. Type your Mac password when the script asks for it.
4. Allow calendar access when macOS asks.
5. To skip Touch ID in apps too, click the app's icon in the menu bar and choose **Skip Touch ID in Apps Too…**. Then turn on Touch ID Climbing in System Settings → Privacy & Security → Accessibility.

The script builds the app on your Mac and switches Touch ID off and on to check that it works. If the check fails, the app isn't installed.

Install it for one account per Mac, because the Touch ID setting is shared by all accounts.

To update, run `git pull` and then `./install.sh` in the same folder. macOS asks for both permissions again.

## What counts as climbing

An event counts if its title, its location or the name of its calendar contains `climb` or `bould`, in upper or lower case. Tags in the event's notes count too, such as `#climbing`. Other text in the notes doesn't count, and neither do cancelled events or invitations you declined.

The Calendar app has no separate field for tags, so you type them as text:

1. Double-click the event.
2. Click **Add Notes, URL, or Attachments**, then the notes field.
3. Type `#climbing`.

You can also put the tag in the event's title.

The app reads every calendar in the Calendar app. To include a Google or work calendar, add the account in System Settings → Internet Accounts.

With the default rest of 1 day:

| In your calendar | Password only |
|---|---|
| Climbing, Tuesday 18:00–20:00 | From Tuesday 20:00 until Wednesday 20:00 |
| Climbing day, all of Tuesday | All of Wednesday |
| Climbing trip, all of Friday to Sunday | From Saturday through Monday |

## Settings

Click the icon in the menu bar. It's a fingerprint while Touch ID is on, and a climber while it's off.

- **Rest after climbing:** how long Touch ID stays off, from 1 hour to 3 days, counted from the end of the session.
- **Look for:** the words that count as climbing. Type a word and press Return to add it, or click × to remove it. A word that starts with `#` only matches tags.
- **Switch to Password Now:** switches Touch ID off for the same length of time, for a session that isn't in your calendar.
- **Switch Back to Touch ID:** switches Touch ID on until your next session ends.
- **Skip Touch ID in Apps Too…:** asks for the Accessibility permission. The button is there until you've allowed it.
- **Open at login:** on by default. The app has to be running to switch Touch ID.

## What it changes on your Mac

- It changes the system setting for unlocking with Touch ID, using Apple's `bioutil` tool. This affects every account on the Mac. Your fingerprints stay saved.
- It adds the file `/etc/sudoers.d/touchid-climbing`, which lets your account run two commands without a password: unlocking with Touch ID off and on. Other programs running in your account can also use those two commands.
- With the Accessibility permission, it presses **Use Password…** in Touch ID prompts during a rest. It doesn't read or type passwords.
- It puts the app in `/Applications` and adds it to your login items.

## Troubleshooting

- **Touch ID stays off:** run `sudo bioutil -w -s -u 1` in Terminal.
- **macOS asks for the password once after Touch ID comes back:** macOS can require this before it accepts a fingerprint again.
- **Touch ID shows briefly after waking:** if a session ended while the Mac was asleep, the app switches Touch ID off when the Mac wakes.

## Uninstall

```sh
./uninstall.sh
```

This removes the app, its settings and the file in `/etc/sudoers.d`, and switches Touch ID on.

## Development

- `swift test` runs the tests. This needs Xcode.
- `./build.sh` builds the app into `build/` without installing it.
- `Sources/ClimbingCore` has the calendar rules, the Touch ID switch and the panel's text.
- `Sources/TouchIDClimbing` has the menu bar app, the calendar access and the login item.

## License

[MIT](LICENSE)
