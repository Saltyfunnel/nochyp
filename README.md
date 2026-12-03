# hyprland-noctalia

Minimal Arch -> Hyprland + Noctalia v5 desktop shell.

```
git clone <this repo> && cd hyprland-noctalia
chmod +x install.sh
./install.sh
```

## Layout

- `install.sh`: installs packages, deploys configs, sets up SDDM and services
- `packages/*.txt`: one package per line (`#` for comments)
- `config/`: copied into `~/.config/` (hypr, fish, fastfetch, starship, noctalia template)
- `gpu/*.lua`: GPU environment; the detected one becomes `~/.config/hypr/gpu-env.lua`
- `system/sddm/`: SDDM theme, installed to `/usr/share/sddm/themes/noctalia`

## Options

| Variable | Effect |
| --- | --- |
| `OVERWRITE=0` | keep existing configs (default: back up to `.bak` and overwrite) |
| `REVIEW=1` | let yay prompt instead of `--noconfirm` |
| `GPU=amd\|nvidia\|intel` | override GPU detection |

## After first login

- Noctalia Settings -> Color Scheme -> Templates: toggle on GTK and Qt, and under Advanced enable User templates (SDDM theme)
- Change the wallpaper or scheme once so the SDDM login colours render
- qt6ct: Color Scheme tab -> `noctalia` -> Apply; Icon Theme tab -> Colloid-Dynamic-Dark
- Check window classes with `hyprctl clients` if opacity rules don't apply

## Note

`config/starship.toml` and `config/fastfetch/config.jsonc` use Nerd Font glyphs.
If any glyphs look blank, copy your working files over them.
