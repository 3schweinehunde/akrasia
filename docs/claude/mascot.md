# Mascot

The "Schweinehund" (#110), from the German "innerer Schweinehund", the inner
weaker self, which is what akrasia means. The original is
`assets/mascot/schweinehund.png`: 1024×1024, RGB, white background. It is not
served; the files below are made from it with ImageMagick 6 (`convert`) and
checked in.

## Transparent mascot

`priv/static/images/mascot.webp`, 405×480, about 25 KB. Used on the home page
(`page_html/home.html.heex`) and in the empty states of `/weighings` and
`/diagram` (#113). The white background is flood-filled from the four corners,
so white inside the figure stays; then trimmed and scaled.

```bash
convert assets/mascot/schweinehund.png -alpha set -fuzz 8% -fill none \
  -draw "color 0,0 floodfill" -draw "color 1023,0 floodfill" \
  -draw "color 0,1023 floodfill" -draw "color 1023,1023 floodfill" \
  -trim +repage -resize 480x480 /tmp/mascot.png
convert /tmp/mascot.png -quality 85 -define webp:alpha-quality=100 \
  priv/static/images/mascot.webp
```

The `<img>` tags give `width="405" height="480"`, so change them when the size
changes.

## Favicon

`priv/static/favicon.ico` (#114): the head, from the transparent full-size
image (the first command without `-trim` and `-resize`, written to
`/tmp/full.png`), at 16, 32, 48 and 64 px.

```bash
convert /tmp/full.png -crop 430x330+295+95 +repage -background none \
  -gravity center -extent 430x430 /tmp/head.png
for n in 16 32 48 64; do convert /tmp/head.png -resize ${n}x${n} /tmp/h$n.png; done
convert /tmp/h16.png /tmp/h32.png /tmp/h48.png /tmp/h64.png priv/static/favicon.ico
```
