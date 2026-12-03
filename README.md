# hyprland-noctalia

Minimal Arch -> Hyprland + Noctalia v5 desktop shell, with the Noctalia greeter (greetd + cage).

```
git clone <this repo> && cd hyprland-noctalia
chmod +x install.sh
./install.sh
```

## Layout

- `install.sh`: installs packages, deploys configs, sets up the greeter and services
- `packages/*.txt`: one package per line (`#` for comments)
- `config/`: copied into `~/.config/` (hypr, kitty, fish, fastfetch, starship)
- `gpu/*.lua`: GPU environment; the detected one becomes `~/.config/hypr/gpu-env.lua`
- `system/greetd/config.toml`: copied to `/etc/greetd/`

## Options

| Variable | Effect |
| --- | --- |
| `OVERWRITE=0` | keep existing configs (default: back up to `.bak` and overwrite) |
| `REVIEW=1` | let yay prompt instead of `--noconfirm` |
| `GPU=amd\|nvidia\|intel` | override GPU detection |

## Font

Hack Nerd Font (`ttf-hack-nerd`). Kitty is set in `config/kitty/kitty.conf`.

## Greeter troubleshooting

If the greeter shows only GPU errors and no prompt (Ctrl+Alt+F2 for a TTY):

- NVIDIA: add `nvidia_drm.modeset=1 nvidia_drm.fbdev=1` to the kernel command line
- VM: use the `WLR_RENDERER=pixman` command in `system/greetd/config.toml`
- Logs: `journalctl -b -u greetd --no-pager`
- Fallback to SDDM (already installed): `sudo systemctl disable greetd && sudo systemctl enable sddm`

## After first login

- Noctalia Settings -> Color Scheme -> Templates: toggle on GTK and Qt
- qt6ct: Color Scheme tab -> `noctalia` -> Apply; Icon Theme tab -> Colloid-Dynamic-Dark
- Check window classes with `hyprctl clients` if opacity rules don't apply

## Note

`config/starship.toml` and `config/fastfetch/config.jsonc` use Nerd Font glyphs.
If any glyphs look blank, copy your working files over them.
