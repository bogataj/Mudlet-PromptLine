"""Original PromptLine terminal glyph. Regenerate with Pillow 11.3.0."""
from pathlib import Path
from PIL import Image, ImageDraw

im = Image.new("RGBA", (2048, 2048))
d = ImageDraw.Draw(im)
d.rounded_rectangle((64,64,1984,1984), radius=456, fill="#10243c")
d.rounded_rectangle((192,288,1856,1712), radius=216, outline="#345370", width=36)
d.line((232,608,1816,608),fill="#345370",width=36)
for x,colour in zip((384,552,720),("#ffb76a","#91dedd","#6a91c6")):
    d.ellipse((x-46,402,x+46,494),fill=colour)
d.line(((464,852),(784,1132),(464,1412)),fill="#88f0d7",width=148,joint="curve")
d.rounded_rectangle((924,1344,1392,1472),radius=55, fill="#f3f6ff")
d.rounded_rectangle((1504,796,1596,1472),radius=44,fill="#ffb76a")
im.resize((512,512), Image.Resampling.LANCZOS).save(Path(__file__).with_name("PromptLine.png"))
