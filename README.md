<div align="center">

<a href="https://awalhossainofficial.github.io/tazkira/"><img src="docs/assets/hero-poster.jpg" alt="The Tazkira Pill hangs from the notch of a MacBook and shows Subhan Allahi wa bihamdihi" width="100%"></a>

<sub>▶ <a href="https://awalhossainofficial.github.io/tazkira/">Watch it open on a MacBook, and try it in your browser</a></sub>

# tazkira

**A quiet reminder to remember Allah, right at the top of your Mac.**

macOS 14+ · Free and open source · No tracking

</div>

<br>

Every few minutes a small black Pill grows from the top of your screen and shows one short zikr, dua or durood: the Arabic, the same words in English letters, and a short meaning (or both in Bangla, if you pick it in Settings). It stays for 8 seconds and waits while your mouse is over it. Tap it once you've said it, and it counts towards today before closing.

**Tazkira** lives in your menu bar, under a small moon.

## What it does

- **Reminders on your schedule.** Every 5, 10, 15 or 30 minutes, or any number of minutes from 1 to 180.
- **Only while you're at the Mac.** The countdown stops while the Mac sleeps or the screen is locked, so you never come back to a pile of missed reminders.
- **Fifteen authentic Remembrances.** Nine zikr, five duas and one durood, each with its hadith or Quran reference. They come in a shuffled round, so none repeats until you've seen them all.
- **Grows out of the notch.** On a MacBook with a notch, the Pill grows from it like part of the screen. On other Macs it grows down from the top edge.
- **Said today.** Tap the Pill when you've said the words, and it shows how many you've said today. There is no streak to lose.
- **Choose what you see.** Switch any Remembrance on or off in Settings.
- **English or Bangla.** Pick in Settings which language shows how the Arabic sounds and what it means.
- **Pause when you need quiet.** Pause for an hour or until 6 am tomorrow, or show one now from the menu.
- **Opens at login** and remembers your settings.

No accounts, no network access. Everything stays on your Mac.

## Three sizes

Pick one in Settings.

- **Quiet:** a small moon on one side of the notch, and the kind (zikr, dua or durood) on the other.
- **One line:** the Arabic and, when there's room, the English letters on one line.
- **Full:** the Arabic, the English letters, the meaning and the reference.

Quiet and One line open into the full Remembrance when you point at them.

## Install

Needs **macOS 14 (Sonoma) or later**. Works on Apple-chip and Intel Macs.

Open **Terminal** and paste this line. It downloads Tazkira into your Applications folder and opens it:

```bash
curl -fsSL https://github.com/awalhossainofficial/tazkira/releases/latest/download/Tazkira.zip -o /tmp/Tazkira.zip && ditto -x -k /tmp/Tazkira.zip /Applications && open /Applications/Tazkira.app
```

A small moon appears in the menu bar. To update later, quit Tazkira from its menu and run the same line again.

#### Downloaded it from the browser instead?

Tazkira isn't signed with a paid Apple developer account, so macOS says it "can't be opened" or "can't check it for malware". Move `Tazkira.app` into Applications, then run this once in Terminal:

```bash
xattr -dr com.apple.quarantine /Applications/Tazkira.app
```

Now it opens normally. You can also click **Open Anyway** in **System Settings → Privacy & Security** after the first warning.

### Build it yourself

If you'd rather build from the code, it takes about a minute.

1. Install Apple's Command Line Tools if you haven't already. You don't need the full Xcode.

   ```bash
   xcode-select --install
   ```

2. Clone the repository and build the app.

   ```bash
   git clone https://github.com/awalhossainofficial/tazkira.git
   cd tazkira
   ./scripts/build-app.sh
   ```

3. Move `build/Tazkira.app` into your Applications folder and open it.

## The Remembrances

Every Remembrance and its source lives in [`Sources/TazkiraCore/BuiltInList.swift`](Sources/TazkiraCore/BuiltInList.swift). The references point to Sahih al-Bukhari, Sahih Muslim, Sunan Abi Dawud, Jami at-Tirmidhi and the Quran.

If you spot a mistake in the Arabic, the English or Bangla letters, the meaning or a reference, please [open an issue](https://github.com/awalhossainofficial/tazkira/issues). Getting these right matters more than anything else in the app.

## Working on it

```bash
./scripts/test.sh        # run the tests
./scripts/build-app.sh   # build build/Tazkira.app
./scripts/package-release.sh   # build build/Tazkira.zip and its release notes
```

[`docs/working-on-tazkira.md`](docs/working-on-tazkira.md) explains how the code is organised, and [`GLOSSARY.md`](GLOSSARY.md) defines the words used across it, such as Remembrance, Pill and Round.

Issues and pull requests are welcome. For anything bigger than a small fix, please open an issue first so we can talk it through.

## License

Copyright (C) 2026 Awal Hossain. The code is under the [GNU General Public License v3](LICENSE). Versions up to 1.1 were released under the MIT License. The Arabic is set in [Amiri](https://github.com/aliftype/amiri), bundled under the SIL Open Font License ([`Resources/Fonts/Amiri-OFL.txt`](Resources/Fonts/Amiri-OFL.txt)).
