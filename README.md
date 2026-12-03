# 🏠 Harry's Dotfiles

Home Manager-based dotfiles for my Arch / CachyOS desktop.

This repo uses **Nix mainly as a dotfile manager**. It does not try to fully own the whole system. A lot of the desktop stack is expected to come from your distro packages, while Home Manager links the config files and installs a smaller set of CLI tools.

## Who this is for

This setup fits best if you want:

- a **Hyprland** desktop on Arch / CachyOS
- **Home Manager standalone** for dotfiles
- modular config files you can edit independently
- my Pi terminal agent setup, themes, prompts, and extensions

If you are on a very different distro or desktop environment, use this as a base, not as a drop-in exact clone.

## What this repo manages

### Shell and terminal
- Zsh
- Starship
- Zoxide, FZF, LSD, Bat, Ripgrep, FD, Tree
- Fastfetch
- Kitty and Ghostty config

### Development
- Git config and aliases
- Neovim config
- Node.js, CMake, GNU Make, pkg-config
- Clangd config
- small competitive-programming helpers

### Desktop / Hyprland
- modular Hyprland config in `config/hypr/`
- Waybar
- Rofi
- Dunst
- Wlogout
- Hypridle / Hyprlock / Hyprpaper config
- helper scripts for screenshots, volume, brightness, wallpaper, and eyecare

### Pi terminal agent
- models, settings, keybindings
- extensions, prompts, skills, themes, agents
- activation-time auth generation from local env vars in `~/.secrets`

## Repository layout

```text
~/dotfiles/
├── flake.nix
├── home.nix
├── README.md
├── cheatSheet.md
├── utils/
└── config/
    ├── clangd/
    ├── dunst/
    ├── fastfetch/
    ├── ghostty/
    ├── hypr/
    │   ├── hyprland.conf
    │   ├── monitors.conf
    │   ├── programs.conf
    │   ├── input.conf
    │   ├── gestures.conf
    │   ├── cursor.conf
    │   ├── environment.conf
    │   ├── theme.conf
    │   ├── windowrules.conf
    │   ├── keybindings.conf
    │   ├── autostart.conf
    │   ├── debug.conf
    │   ├── hypridle.conf
    │   ├── hyprlock.conf
    │   ├── hyprpaper.conf
    │   ├── scripts/
    │   └── shaders/
    ├── kitty/
    ├── nvim/
    ├── pi/
    ├── rofi/
    ├── waybar/
    └── wlogout/
```

## Source of truth

- `home.nix` is the main Home Manager config
- `flake.nix` only exposes the Home Manager entrypoint
- files under `config/` are linked into place by Home Manager
- `config/pi/settings.json` is intentionally linked out-of-store so edits made from Pi persist back into this repo

## Prerequisites

## 1. Install Nix

Single-user / daemon install:

```bash
sh <(curl -L https://nixos.org/nix/install) --daemon
```

WSL / no-daemon variant:

```bash
sh <(curl -L https://nixos.org/nix/install) --no-daemon
```

## 2. Enable flakes

```bash
mkdir -p ~/.config/nix
echo "experimental-features = nix-command flakes" >> ~/.config/nix/nix.conf
```

Restart your shell after this.

## 3. Install Home Manager

This repo is meant to be applied with **Home Manager standalone**.
Install Home Manager for your machine first, then use `home-manager switch --flake ...` from this repo.

```bash
nix run home-manager/master -- switch --flake .#harry
```

## 4. Install required system packages

These are intentionally **not** managed by Nix here and should come from your distro.
For Arch / CachyOS, install at least:

```bash
sudo pacman -S \
  hyprland hyprlock hypridle hyprpaper xdg-desktop-portal xdg-desktop-portal-hyprland \
  waybar rofi-wayland dunst wlogout \
  ghostty firefox \
  grim slurp wl-clipboard cliphist \
  brightnessctl playerctl network-manager-applet \
  papirus-icon-theme
```

Useful extras:

```bash
yay -S bibata-cursor-theme
```

Optional extras referenced in comments or optional bindings:

```bash
sudo pacman -S blueman udiskie
# optional AUR / repo depending on your system
# hyprpicker
# swayosd
```

If you do not install some of these, parts of the config will still work, but launcher, notifications, lock screen, screenshots, media keys, or tray items may be missing.

## Install and personalize

### 1. Clone the repo

```bash
git clone https://github.com/YOUR_USERNAME/dotfiles ~/dotfiles
cd ~/dotfiles
```

### 2. Update the personal values

Before applying, edit these values to match your machine:

#### In `home.nix`
- `home.username`
- `home.homeDirectory`
- Git identity under `programs.git.settings`

#### In `flake.nix`
- `homeConfigurations."harry"` if you want the flake output name to match your user

You can either:
- rename the flake entry to your own username, or
- keep it as-is and apply with `home-manager switch --flake ~/dotfiles#harry`

#### Optional personal touches to change
- `config/hypr/programs.conf` — terminal, browser, file manager, launcher
- `config/hypr/monitors.conf` — monitor layout / scale / refresh
- `config/hypr/hyprpaper.conf` — wallpaper path
- `config/hypr/hyprlock.conf` — greeting text
- `README.md` title if you fork it publicly

### 3. Set up secrets for Pi

If you want the Pi terminal agent config to work, create `~/.secrets`:

```bash
cat > ~/.secrets <<'EOF'
# API Keys / endpoints — DO NOT COMMIT
export AZURE_OPENAI_API_KEY="your-azure-api-key"
export AZURE_FOUNDRY_BASE_URL="https://your-resource.services.ai.azure.com/api/projects/your-project/openai/v1"
# optional
# export NVIDIA_NIM_API_KEY="your-nvidia-api-key"
EOF
chmod 600 ~/.secrets
```

What these do:
- `AZURE_OPENAI_API_KEY` — API key for the Azure Foundry provider
- `AZURE_FOUNDRY_BASE_URL` — your Azure Foundry OpenAI-compatible base URL
- `NVIDIA_NIM_API_KEY` — optional extra provider auth

During activation, Home Manager generates `~/.pi/agent/auth.json` from these local env vars.

If you do **not** want Pi right now, you can still use the rest of the dotfiles. Just expect the Pi config to be present but not authenticated until you add those vars.

### 4. Apply the config

If you renamed the flake output to your own username:

```bash
home-manager switch --flake ~/dotfiles
```

If you kept the output name as `harry`:

```bash
home-manager switch --flake ~/dotfiles#harry
```

On systems where `/etc/nixos/configuration.nix` exists, the `update` alias in `home.nix` will choose between `home-manager switch` and `nixos-rebuild switch` automatically.

### 5. Log out and back in

For the full desktop experience, log out and log back in to your Hyprland session after the first apply.

## Daily use

### Useful shell aliases

Defined in `home.nix`:

- `update` — apply dotfiles on Home Manager
- `update-home` — apply only Home Manager
- `update-system` — run `nixos-rebuild switch --flake ~/dotfiles`
- `ez` — open `home.nix`
- `hy` — jump to `config/hypr/`
- `lg` — open Lazygit
- `gs` / `gp` / `gl` — Git shortcuts

### Hyprland structure

`config/hypr/hyprland.lua` is the top-level dispatcher. It loads modules under `config/hypr/lua/`:

- `monitors.lua` — monitor layout
- `programs.lua` — terminal, browser, launcher, file manager
- `input.lua` — keyboard / mouse / touchpad
- `gestures.lua` — touchpad gestures
- `cursor.lua` — cursor settings
- `theme.lua` — gaps, borders, rounding, blur; loads generated palette colours
- `environment.lua` — environment variables
- `windowrules.lua` — per-app rules
- `keybindings.lua` — most shortcuts
- `autostart.lua` — bars, notifications, tray, clipboard, wallpaper
- `debug.lua` — performance / debug tweaks
- `session.lua` — machine-local preferences

Other important Hypr files:
- `hypridle.conf` — idle behavior
- `hyprlock.conf.in` — shared lock-screen template for all themes
- `hyprpaper.conf` — wallpaper manager
- `scripts/` — helper scripts used by binds and autostart
- `shaders/` — eyecare color filters

For keybinds, see `cheatSheet.md`.

### Shared desktop themes

`config/themes/coffee.json` is the source of truth for Coffee's dark/light colours,
16 ANSI colours, external theme names, and small per-app contrast/appearance overrides.
`themes.nix` generates native configs for Hyprland, Waybar, Rofi, Dunst, Wlogout,
Hyprlock, Ghostty and Pi. Neovim reads the generated palette directly; layouts and
highlight mappings remain in the app configs, separate from the palette.

The selected `theme_family` and light/dark `theme` live in
`~/.config/hyprland-session.json`, not in the repo. Older state files default to
Coffee. `~/.config/desktop-themes/<family>/<mode>/` is Home Manager-owned;
`~/.config/desktop-theme` is a runtime symlink to the selected variant. Never edit
generated files or replace their Nix-store targets.

```bash
~/.config/hypr/scripts/theme.sh list
~/.config/hypr/scripts/theme.sh select coffee light
~/.config/hypr/scripts/theme.sh toggle          # or Super + Shift + T
~/.config/hypr/scripts/theme.sh family
~/.config/hypr/scripts/theme.sh get             # current light/dark mode
```

To add a family, copy `config/themes/coffee.json` to a lowercase name such as
`config/themes/nord.json`. Change both palettes, ANSI colours and installed
GTK/VS Code/icon theme names. Remove `integrations.pi` from both variants to get
automatically named `desktop-nord-dark` / `desktop-nord-light` Pi themes, or supply
unique custom names. Overrides are optional but preserve Coffee's current contrast
choices; review them when changing a palette. Colour values must be `#rrggbb`.

Apply once with `home-manager switch --flake path:$HOME/dotfiles` (the `path:` form
includes new, untracked palette/template files), then run `theme.sh select nord`.
Switching between prepared families or modes needs no rebuild. Colour edits need
another Home Manager apply. Ghostty uses its native light/dark selection and Linux
SIGUSR2 config reload (requires Ghostty 1.2+); Neovim reloads through SIGUSR1.
GTK/VS Code select installed themes rather than generating full toolkit themes;
Qt remains under qt6ct. Kitty, Doom, tmux and the standalone Pi neon theme are unchanged.

Run `python3 tests/hypr-session.py` to check generation, a second family, selection,
Neovim sync and existing session behaviour without changing the live desktop.

#### Optional Hyprlock fingerprint unlock

All generated lock screen themes enable password authentication and Hyprlock's native fingerprint support **in parallel**: either method can unlock, without requiring the other. The same configs work on computers without a fingerprint reader or `fprintd`; the unavailable fingerprint backend leaves password unlock available.

Fingerprint hardware and enrollment are optional. On Arch / CachyOS with a supported reader:

```bash
sudo pacman -S fprintd
fprintd-enroll
fprintd-verify
```

Hyprlock talks to `fprintd` directly. Do **not** add `pam_fprintd.so` to `/etc/pam.d/hyprlock` for this feature: it makes the password authentication path attempt fingerprint authentication too. Keep the distribution's password PAM configuration. If you previously added a fingerprint line, back up the file and remove only that line with `sudoedit /etc/pam.d/hyprlock`.

Apply config changes with `home-manager switch --flake ~/dotfiles`, then test password and fingerprint unlock separately. To turn off fingerprint attempts entirely, set `enabled = false` inside the `auth { fingerprint { ... } }` block in `config/hypr/hyprlock.conf.in`; leave `pam.enabled = true`. Messages and `retry_delay` (milliseconds) can be adjusted in the fingerprint blocks.

#### Boot login versus lock screen

The display manager uses its own PAM service, separate from Hyprlock. On this machine it is Plasma Login Manager (`/etc/pam.d/plasmalogin`). A service-specific `auth sufficient pam_fprintd.so` before the password stack allows fingerprint **or** password, but does not make them run in parallel. With this setup, select your user and submit an empty password to start fingerprint login; password fallback follows failed or timed-out fingerprint verification. Do not make fingerprint `required` if either method should suffice, or modify shared `system-auth` just for the greeter.

A password prompt for KWallet or GNOME Keyring after fingerprint login is separate: a fingerprint cannot decrypt a password-protected wallet. Avoid removing wallet encryption just to suppress that prompt.

### Neovim

Neovim starts from `config/nvim/init.lua` and loads modules from `config/nvim/lua/`.

High-level pieces:
- `options.lua` — editor options
- `keymaps.lua` — keymaps
- `plugins.lua` — plugin list and setup
- `lsp.lua` — LSP config
- `completion.lua` — autocomplete
- `cp.lua` — competitive-programming helpers

### Emacs

Install emacs 

sudo pacman -S emacs

Install Doom emacs

git clone --depth 1 https://github.com/doomemacs/doomemacs ~/.config/emacs

~/.config/emacs/bin/doom install


### Pi terminal agent

Pi files live under `config/pi/` and are linked into `~/.pi/agent/`.

Important pieces:
- `models.json` — provider/model definitions
- `settings.json` — active UI + model settings
- `keybindings.json` — Pi keybindings
- `extensions/` — local Pi extensions
- `themes/` — custom themes
- `prompts/`, `skills/`, `agents/` — custom Pi resources

## Updating the repo safely

When you add or move files under `config/`, also update the matching `xdg.configFile` or `home.file` entry in `home.nix`.

After changes:

```bash
home-manager switch --flake ~/dotfiles#harry
```

Use your own flake name if you renamed it.

## Troubleshooting

### `home-manager switch` works but desktop pieces are missing
Usually that means a required system package is not installed. Check the package list above first.

### Hyprland reload warning during activation
If Home Manager says `HYPRLAND_INSTANCE_SIGNATURE not set`, that usually just means the activation ran outside a live Hyprland session. It is harmless.

### Pi has no auth
Make sure:
- `~/.secrets` exists
- the env vars are exported exactly
- you ran `home-manager switch` again after creating the file

### Rofi / Waybar / Dunst / screenshots do nothing
Install the matching system packages from the prerequisites section and verify the binaries exist in `PATH`.

## Notes

- Secrets stay local in `~/.secrets` and should never be committed
- Preserve executable bits for `config/hypr/scripts/*.sh`
- Keep `README.md` in sync with `home.nix` when the repo structure changes
- This repo is optimized for my own setup first; fork and trim aggressively if you only want parts of it
