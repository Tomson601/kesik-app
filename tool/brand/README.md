# Brand assets

`make_logo.py` writes the logo SVG variants (+ HTML wrappers) to a folder:

```bash
python tool/brand/make_logo.py <out_dir>
```

PNGs in `assets/brand/` were rendered from those HTML files with headless
Chrome (1024×1024, transparent background):

```bash
chrome --headless=new --hide-scrollbars --default-background-color=00000000 \
  --window-size=1024,1024 --screenshot=icon.png file:///<out_dir>/icon.html
```

Then regenerate launcher icons and the splash screen:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```
