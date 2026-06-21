# Amber Phosphor 🟠

Turn a plain Linux terminal into a warm **amber-phosphor CRT** — the glow of an old
mainframe console, on a modern machine. One script sets up retro fonts, a themed
GNOME Terminal profile, an optional true CRT emulator, and a tasteful amber bash prompt.

```
┌─[ WORKSTATION · 22:14:07 ]─[ alice ]─[ ~/projects ] <git:main*>
└─$
```

*(All in glowing amber on near-black, with a blinking block cursor.)*

---

## What it does

| # | Component | Details |
|---|-----------|---------|
| 1 | **Retro fonts** | Installs VT323, Glass TTY VT220, and Terminus so the terminal looks the part |
| 2 | **cool-retro-term** *(optional)* | A real CRT emulator — phosphor glow, scanlines, screen curvature, flicker |
| 3 | **GNOME Terminal profile** | "Amber Phosphor" — amber `#FFB000` on black, 25% transparency, blinking block cursor, monochrome amber palette. Set as the default profile |
| 4 | **Amber bash prompt** | Two-line prompt with auto-uppercased hostname, a console clock, git branch + dirty flag, and an orange-red `$` when the last command failed |

The prompt uses the machine's **own hostname** automatically, so it reads correctly on
every device — nothing is hard-coded.

---

## Quick start

```bash
git clone https://github.com/Chimera20/amber-phosphor.git
cd amber-phosphor
bash amber-phosphor.sh
```

Then **open a new terminal window** (or run `source ~/.bashrc`) to see the prompt, and
pick the GNOME Terminal "Amber Phosphor" profile if it isn't already the default.

> The script asks for `sudo` only to install packages (`cool-retro-term`, Terminus).
> Everything else is written into your user config.

---

## Font selection

On an interactive run you get a menu:

```
▸ Choose a terminal font:
  1) Terminus 15         — crisp Linux-console bitmap (default)
  2) VT323 18            — VT100 era, thin & tall
  3) Glass TTY VT220 14  — classic amber DEC terminal
  Choose 1-3 [1]:
```

Prefer to script it? Set `TERM_FONT` and skip the menu:

```bash
TERM_FONT="Glass TTY VT220 16" bash amber-phosphor.sh
```

Swap fonts later without re-running the whole script (then open a new window):

```bash
P=$(dconf read /org/gnome/terminal/legacy/profiles:/default | tr -d "'")
dconf write /org/gnome/terminal/legacy/profiles:/:$P/font "'Terminus (TTF) 15'"
```

---

## Options & environment variables

| Variable | Effect |
|----------|--------|
| `TERM_FONT="<family> <size>"` | Use a specific font, skipping the menu |
| `SKIP_CRT=1` | Don't install `cool-retro-term` (just fonts + profile + prompt) |

Example — fonts and prompt only, no CRT emulator, no menu:

```bash
SKIP_CRT=1 TERM_FONT="VT323 18" bash amber-phosphor.sh
```

---

## Compatibility

- **Distros:** auto-detects `apt`, `dnf`, `pacman`, `zypper` for package installs.
- **Terminal profile:** requires GNOME Terminal + `dconf`. On other terminals the script
  skips that step gracefully; the fonts, prompt, and `cool-retro-term` still work.
- **Shell:** the prompt targets **bash**. (Zsh/Fish users can adapt the prompt block.)

Built and tested on Ubuntu 24.04 (GNOME/Wayland).

---

## Idempotent & safe

- Re-running is safe: it **reuses** the existing profile and **replaces** the prompt block
  (delimited by `# >>> amber-phosphor prompt >>>` markers) rather than stacking duplicates.
- Before changing anything it backs up:
  - `~/.bashrc` → `~/.bashrc.bak-<timestamp>`
  - the GNOME Terminal dconf tree → `~/gnome-terminal-dconf.bak-<timestamp>`

---

## Uninstall / revert

**Prompt** — delete the block between these markers in `~/.bashrc`:

```
# >>> amber-phosphor prompt >>>
...
# <<< amber-phosphor prompt <<<
```

**Terminal colours** — restore from the backup:

```bash
dconf reset -f /org/gnome/terminal/
dconf load /org/gnome/terminal/ < ~/gnome-terminal-dconf.bak-<timestamp>
```

**Fonts** — remove the files from `~/.local/share/fonts/` and run `fc-cache -f`.

---

## Customising

A few knobs in the script worth knowing:

- **Amber tone** — change `#FFB000` (foreground) anywhere it appears. For a *green*
  phosphor look, swap the ambers for greens (e.g. `#33FF33`) in both the dconf palette
  and the prompt's `__ap_*` colour codes.
- **Transparency** — `background-transparency-percent` (0–100).
- **Prompt layout** — edit the `PS1=` line in the prompt block.

---

## Credits

- [VT323](https://fonts.google.com/specimen/VT323) — SIL Open Font License
- [Glass TTY VT220](https://github.com/svofski/glasstty) by Viacheslav Slavinsky
- [Terminus](https://terminus-font.sourceforge.net/) — SIL Open Font License
- [cool-retro-term](https://github.com/Swordfish90/cool-retro-term) by Filippo Scognamiglio

## License

MIT — see [LICENSE](LICENSE). Use it, fork it, tweak it. 🟠
