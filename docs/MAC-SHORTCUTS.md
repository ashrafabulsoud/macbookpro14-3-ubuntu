# Mac keyboard shortcuts

Optional. Makes Cmd work as on a Mac in every app, and in terminals.

```bash
sudo ./install.sh mac-keys         # then restart
sudo ./install.sh undo mac-keys    # back to the settings you had before
sudo ./install.sh mac-keys-test    # checks every rule on a fake keyboard; do not type during it
```

## Shortcuts

| Shortcut | In apps | In terminals |
|---|---|---|
| Cmd+C, Cmd+V | Copy, paste | Copy, paste |
| Cmd+X, Z, Shift+Z, S | Cut, undo, redo, save | Nothing |
| Cmd+A, Cmd+F | Select all, find | Select all, find |
| Cmd+T, W, N | New tab, close tab, new window | The same |
| Cmd+Q | Close the window | Close the window |
| Cmd+K | What the app does with Ctrl+K | Clear the screen and history |
| Cmd+1 to 9 | Go to that tab, in browsers | Go to that tab |
| Cmd+Shift+[ or ] | Previous or next tab | The same |
| Cmd+[ or ] | Back, forward | Nothing |
| Cmd+Left, Right | Start or end of the line | The same |
| Cmd+Up, Down | Top or bottom of the document | Top or bottom of the output |
| Cmd+O, P, R, L, G, B, I, U | Open, print, reload, address bar, find next, bold, italic, underline, where the app uses the same Ctrl shortcut | Nothing |
| Cmd+, | Settings, where the app supports it | Settings |
| Cmd+plus, minus, 0 | Zoom in, out, reset | The same |
| Cmd+Shift+T | Reopen the closed tab, in browsers | Reopen the closed tab |
| Cmd+Option+Left, Right | Previous or next tab | The same |
| Cmd+Option+I, J, U | Developer tools, console, page source, in browsers | Nothing |
| Ctrl+A, E | Start or end of the line | The same, by the shell |
| Ctrl+K, D | Delete to the end of the line, delete forward | The same, by the shell |
| Cmd+Backspace | Delete the whole line | The same |
| Option+Left, Right | Move by word | The same |
| Option+Backspace | Delete a word | The same |
| Other Ctrl keys, such as Ctrl+C | As on Linux | Stop the program, end input and so on |

In Files, as in Finder:

| Shortcut | Action |
|---|---|
| Cmd+Backspace | Move to the trash |
| Cmd+Up | Parent folder |
| Cmd+Down, Cmd+O | Open |
| Cmd+I | Properties |
| Cmd+Shift+N | New folder |

Everywhere:

| Shortcut | Action |
|---|---|
| Cmd+Space | Search and overview |
| **Tap Fn**, or Ctrl+Space | **Switch the keyboard language** |
| Hold Fn | F1 to F12 on the Touch Bar |
| Cmd+Tab, Cmd+` | Next app, next window of the same app |
| Cmd+H, Cmd+M | Minimise |
| Cmd+Shift+3 | Screenshot of the whole screen |
| Cmd+Shift+4 or 5 | Screenshot tool |
| Cmd+Ctrl+F | Full screen |
| Cmd+Ctrl+Q | Lock the screen |
| Cmd+Shift+Q | Log out (asks first) |
| Cmd+Ctrl+Space | Emoji, in GNOME apps |
| Ctrl+Left, Right | Previous or next desktop |
| Ctrl+Up | Overview |

A tap on Fn means letting go within 0.3 seconds without pressing another key.

Different from a Mac:

- Cmd+Backspace deletes the whole line, not only the part before the cursor.
- Cmd+Q closes the window in front, not every window of the app.
- In Files, Cmd+Backspace also applies while you rename a file: there it deletes one character forward.
- Cmd+Option+Esc (force quit), Quick Look, Mission Control's other keys and shortcuts that exist only in Mac apps have no equivalent here.
- Option does not type special characters such as ©.
- Any Cmd key not listed acts as Ctrl in apps and does nothing in terminals.
- Other keyboards you connect get the same shortcuts. Their Windows key is Cmd.

## How it works

- **[keyd](https://github.com/rvaiya/keyd)**, from Ubuntu's packages, changes the keys before any app sees them. The rules are in `files/mac-keys/mac-keys.conf`.
- **A GNOME extension** notices whether a terminal, Files or another app is in front. It has to: Cmd+C is Ctrl+C in apps, but in a terminal Ctrl+C stops the running program.
- **`mac-keys-focus`**, a small service, passes that on to keyd. It accepts three messages: "terminal", "Files" and "app". The extension does not get direct access to keyd, because that would allow running commands as root.
- **Terminal rules are the default**, at login and whenever the extension is not running.
- **The Touch Bar service is patched.** keyd takes the keyboard for itself, so the original service would no longer see Fn and could not show F1 to F12. The patched one asks the kernel whether Fn is held.
- **A libinput setting** marks keyd's keyboard as built in, so the touchpad still ignores your palms while you type.

## What was tested

- Every rule, on a fake keyboard, with `sudo ./install.sh mac-keys-test`: 221 checks over apps, terminals and Files.
- After a restart of a MacBookPro14,3 with Ubuntu 26.04 and GNOME 50, keyd, the service, the extension and the Touch Bar all start by themselves.
- Not every shortcut was tried in every app. An app that uses other Ctrl shortcuts than usual will differ.

## Change the rules

Edit `/etc/keyd/mac-keys.conf`, then run `sudo systemctl restart keyd`. `man keyd.rvaiya` explains the format.

To treat another app as a terminal, add part of its window class to `TERMINALS` in `~/.local/share/gnome-shell/extensions/mac-keys@macbookpro14-3-ubuntu/extension.js`, then log out and in.

## If the keyboard misbehaves

`sudo systemctl stop keyd` turns the rules off until the next restart. If you cannot type, connect from another computer, or hold Esc during start, choose recovery mode, and run `systemctl disable keyd` in the root shell.
