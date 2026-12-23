# Touch ID Bouldering

Climbing wears down your fingertips, and then Touch ID stops recognising them. This Mac menu bar app looks for climbing in your calendar and switches Touch ID off from the end of the session until the end of the next day, so the Mac goes straight to your password. After that, Touch ID comes back on by itself.

It reads your calendar on your Mac, and sends nothing anywhere.

## Install

You need a Mac with Touch ID, macOS 14 or later, and Xcode.

```sh
./install.sh
```

The script builds the app, asks for your Mac password once, switches Touch ID off and on to check that it works, and opens the app. Allow calendar access when macOS asks.

## What counts as climbing

Any event with `climb`, `bould`, `klättr` or `klätter` in its title, its location or the name of its calendar. It only looks at the words, so "Climbing app meeting" counts too. Cancelled events and invitations you declined don't.

For an event whose name doesn't say climbing, put a tag with one of those words in its title or notes, such as `#climbing` or `#klättring`. In the notes, only tags count, so mentioning climbing there does nothing.

The app sees every calendar in the Calendar app, so add a Google or school account there first if your climbing is in it (System Settings → Internet Accounts).

| In your calendar | Password only |
|---|---|
| Climbing, Tuesday 18:00–20:00 | From Tuesday 20:00 through Wednesday |
| Climbing day, all of Tuesday | All of Wednesday |
| Climbing trip, Friday to Sunday | From Saturday through Monday |

To choose the words yourself, for example to add `kilter` and with it the tag `#kilter`, run this and reopen the app:

```sh
defaults write com.maxcolliander.touchid-bouldering keywords -array climb bould klättr klätter kilter
```

The menu says what the app found and when it switches next. **Switch to Password Now** is for a climb that wasn't in the calendar, and lasts through tomorrow. **Switch Back to Touch ID** lasts until your next climb.

## What it changes on your Mac

- It switches Touch ID with Apple's own `bioutil`. That covers the whole Mac: the lock screen, apps and Apple Pay, for every account.
- Switching needs administrator rights, so `install.sh` adds a rule in `/etc/sudoers.d/touchid-bouldering`. It lets your account run two commands without a password: Touch ID off and Touch ID on. Other programs you run can use the rule too, but that's all they can do with it.
- The app is in `/Applications` and opens at login.

## Good to know

- The first unlock after Touch ID comes back may ask for your password once more.
- If the Mac sleeps from before the session until the next morning, it switches while waking up, so the lock screen may still offer Touch ID for a moment.
- If Touch ID ever stays off, this switches it on: `sudo bioutil -w -s -f 1`

## Uninstall

```sh
./uninstall.sh
```

## Development

`swift test` runs the tests. `./build.sh` builds the app into `build/` without installing it.

- `Sources/BoulderingCore`: the rules for what counts and for how long, the Touch ID switch, and the menu's words
- `Sources/TouchIDBouldering`: the menu bar app, reading the calendar, and opening at login
