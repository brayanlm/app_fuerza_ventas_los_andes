import math, os
from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024
OUT_DIR = r"D:\DAM\app_banco_los_andes\app_fuerza_ventas_los_andes"

def gradient_img(w, h, c1, c2, horiz=True):
    img = Image.new("RGBA", (w, h))
    for y in range(h):
        for x in range(w):
            r = x / w if horiz else y / h
            img.putpixel((x, y), (
                int(c1[0]*(1-r)+c2[0]*r),
                int(c1[1]*(1-r)+c2[1]*r),
                int(c1[2]*(1-r)+c2[2]*r), 255))
    return img

def make_gradient_circle(diameter, c1, c2):
    """Create a circular gradient (radial) image."""
    img = Image.new("RGBA", (diameter, diameter), (0,0,0,0))
    cx = cy = diameter // 2
    r = diameter // 2
    for y in range(diameter):
        for x in range(diameter):
            dx, dy = x - cx, y - cy
            dist = math.hypot(dx, dy)
            if dist > r:
                continue
            ratio = dist / r
            pix = (
                int(c1[0]*(1-ratio)+c2[0]*ratio),
                int(c1[1]*(1-ratio)+c2[1]*ratio),
                int(c1[2]*(1-ratio)+c2[2]*ratio), 255)
            img.putpixel((x, y), pix)
    return img

def rotated_ellipse_solid(cx, cy, rx, ry, angle_deg, color):
    """Create a rotated ellipse with solid fill."""
    diag = int(math.hypot(rx*2, ry*2) * 1.3)
    if diag < 4: diag = 4
    half = diag // 2
    petal = Image.new("RGBA", (diag, diag), (0,0,0,0))
    pd = ImageDraw.Draw(petal)
    pd.ellipse([half-rx, half-ry, half+rx, half+ry], fill=color)
    rotated = petal.rotate(angle_deg, center=(half, half), expand=True)
    px = int(cx - rotated.width/2)
    py = int(cy - rotated.height/2)
    return rotated, (px, py)

def generate_full():
    img = Image.new("RGBA", (SIZE, SIZE), (0,0,0,0))

    # Mask rounded square
    mask = Image.new("L", (SIZE, SIZE), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle([80,80,SIZE-80,SIZE-80], radius=180, fill=255)

    # Light brand gradient background (#4FC3F7 -> #B3E5FC)
    bg = gradient_img(SIZE, SIZE, (79,195,247), (179,229,252), False)
    bg.putalpha(mask)

    # Inner glow
    g = Image.new("RGBA", (SIZE, SIZE), (0,0,0,0))
    gd = ImageDraw.Draw(g)
    gd.rounded_rectangle([80,80,SIZE-80,SIZE-80], radius=180, fill=(255,255,255,25))
    bg = Image.alpha_composite(bg, g)
    img.paste(bg, (0,0), bg)

    cx, cy = SIZE//2, SIZE//2

    # ---- White shield/badge behind the flower ----
    # Hexagon badge with semi-transparent white
    def draw_hexagon(d, cx, cy, r, color):
        pts = [(cx+r*math.cos(math.pi/6+i*math.pi/3),
                cy+r*math.sin(math.pi/6+i*math.pi/3)) for i in range(6)]
        d.polygon(pts, fill=color)

    # Shadow for hexagon
    hex_shadow = Image.new("RGBA", (SIZE, SIZE), (0,0,0,0))
    hsd = ImageDraw.Draw(hex_shadow)
    draw_hexagon(hsd, cx+6, cy+6, 330, (0,0,0,25))
    hex_shadow = hex_shadow.filter(ImageFilter.GaussianBlur(radius=12))
    img.paste(hex_shadow, (0,0), hex_shadow)

    # Main hexagon
    draw_hexagon(md := ImageDraw.Draw(img), cx, cy, 330, (255,255,255,35))
    # Inner hexagon (slightly darker)
    draw_hexagon(md, cx, cy, 305, (255,255,255,18))
    # Hexagon border
    border_pts = [(cx+330*math.cos(math.pi/6+i*math.pi/3),
                   cy+330*math.sin(math.pi/6+i*math.pi/3)) for i in range(6)]
    for i in range(6):
        x1, y1 = border_pts[i]
        x2, y2 = border_pts[(i+1)%6]
        md.line([(x1,y1),(x2,y2)], fill=(255,255,255,60), width=4)

    # ---- 6-petal flower with dimensional rendering ----
    R = 280
    petalW = int(R * 0.6)
    petalH = int(R * 1.0)
    petalDist = int(R * 0.42)

    # Petal colors (brand blues) - for the gradient
    petal_pairs = [
        ((41,161,242),(79,195,247)),   # blue1 -> blue2
        ((79,195,247),(41,182,246)),   # blue2 -> blue3
        ((41,182,246),(0,188,212)),    # blue3 -> cyan
        ((0,188,212),(26,198,218)),    # cyan -> teal
        ((26,198,218),(129,212,250)),  # teal -> light blue
        ((129,212,250),(41,161,242)),  # light blue -> blue1
    ]

    for i in range(6):
        angle = 90 + i * 60
        rad = math.radians(angle)
        px = cx + petalDist * math.cos(rad)
        py = cy + petalDist * math.sin(rad)

        # Drop shadow for each petal
        shadow_el, (sx, sy) = rotated_ellipse_solid(px+6, py+6, petalW-10, petalH-10, angle, (0,0,0,35))
        shadow_el = shadow_el.filter(ImageFilter.GaussianBlur(radius=6))
        img.paste(shadow_el, (sx, sy), shadow_el)

        # Petal with gradient (colored glow underneath)
        glow_el, (gx, gy) = rotated_ellipse_solid(px, py, petalW, petalH, angle, (*petal_pairs[i][0], 40))
        img.paste(glow_el, (gx, gy), glow_el)

        # White petal with slight gradient (white -> very light blue)
        white_el, (wx, wy) = rotated_ellipse_solid(px, py, petalW-18, petalH-18, angle, (255,255,255,240))
        # Add a subtle highlight on one side
        highlight, (hx, hy) = rotated_ellipse_solid(
            px-4, py-6, int(petalW*0.5), int(petalH*0.4), angle, (255,255,255,60))
        highlight = highlight.filter(ImageFilter.GaussianBlur(radius=8))
        img.paste(white_el, (wx, wy), white_el)
        img.paste(highlight, (hx, hy), highlight)

    # ---- Center of flower ----
    # Shadow
    center_shadow = Image.new("RGBA", (SIZE, SIZE), (0,0,0,0))
    csd = ImageDraw.Draw(center_shadow)
    csd.ellipse([cx-78, cy-78, cx+78, cy+78], fill=(0,0,0,40))
    center_shadow = center_shadow.filter(ImageFilter.GaussianBlur(radius=8))
    img.paste(center_shadow, (0,0), center_shadow)

    # White center circle
    cr = 70
    # Gradient white center
    center_grad = make_gradient_circle(int(cr*2), (255,255,255), (230,240,255))
    img.paste(center_grad, (cx-cr, cy-cr), center_grad)

    # Inner brand circle (#29B6F6 - lighter blue)
    ir = 42
    inner = Image.new("RGBA", (SIZE, SIZE), (0,0,0,0))
    idd = ImageDraw.Draw(inner)
    idd.ellipse([cx-ir, cy-ir, cx+ir, cy+ir], fill=(41,182,246,230))
    # Inner gradient
    inner_grad = make_gradient_circle(int(ir*2), (41,182,246), (79,195,247))
    img.paste(inner_grad, (cx-ir, cy-ir), inner_grad)

    # Small white dot in center
    idd.ellipse([cx-10, cy-10, cx+10, cy+10], fill=(255,255,255,200))

    # ---- Subtle decorative ring around the badge ----
    draw = ImageDraw.Draw(img)
    draw.ellipse([cx-360, cy-360, cx+360, cy+360], outline=(255,255,255,12), width=2)

    # ---- Small accent dots at ring intersections ----
    for i in range(12):
        a = math.radians(i*30)
        px = cx + 360 * math.cos(a)
        py = cy + 360 * math.sin(a)
        draw.ellipse([px-3, py-3, px+3, py+3], fill=(255,255,255,25))

    return img

def generate_fg():
    img = Image.new("RGBA", (SIZE, SIZE), (0,0,0,0))
    cx, cy = SIZE//2, SIZE//2

    # Hexagon
    def draw_hexagon(d, cx, cy, r, color):
        pts = [(cx+r*math.cos(math.pi/6+i*math.pi/3),
                cy+r*math.sin(math.pi/6+i*math.pi/3)) for i in range(6)]
        d.polygon(pts, fill=color)

    draw_hexagon(md := ImageDraw.Draw(img), cx, cy, 300, (255,255,255,30))
    draw_hexagon(md, cx, cy, 280, (255,255,255,15))

    R = 255
    petalW = int(R * 0.6)
    petalH = int(R * 1.0)
    petalDist = int(R * 0.42)

    for i in range(6):
        angle = 90 + i * 60
        rad = math.radians(angle)
        px = cx + petalDist * math.cos(rad)
        py = cy + petalDist * math.sin(rad)
        el, (ex, ey) = rotated_ellipse_solid(px, py, petalW-16, petalH-16, angle, (255,255,255,240))
        img.paste(el, (ex, ey), el)

    cr = 65
    center_grad = make_gradient_circle(int(cr*2), (255,255,255), (230,240,255))
    img.paste(center_grad, (cx-cr, cy-cr), center_grad)

    ir = 38
    inner_grad = make_gradient_circle(int(ir*2), (41,182,246), (79,195,247))
    img.paste(inner_grad, (cx-ir, cy-ir), inner_grad)

    idd = ImageDraw.Draw(img)
    idd.ellipse([cx-8, cy-8, cx+8, cy+8], fill=(255,255,255,200))

    return img

def save_all():
    full = generate_full()
    fg = generate_fg()
    full.save(os.path.join(OUT_DIR, "assets", "icon_launcher.png"))
    print("Source guardado")

    # Android mipmap
    base = os.path.join(OUT_DIR, "android", "app", "src", "main", "res")
    for fld, sz in {"mipmap-mdpi":48,"mipmap-hdpi":72,"mipmap-xhdpi":96,
                    "mipmap-xxhdpi":144,"mipmap-xxxhdpi":192}.items():
        r = full.resize((sz,sz), Image.LANCZOS)
        r.save(os.path.join(base, fld, "ic_launcher.png"))
        r.save(os.path.join(base, fld, "ic_launcher_round.png"))

    # iOS
    ios_base = os.path.join(OUT_DIR,"ios","Runner","Assets.xcassets","AppIcon.appiconset")
    ios_list = [
        (20,"Icon-App-20x20@1x.png"),(40,"Icon-App-20x20@2x.png"),
        (60,"Icon-App-20x20@3x.png"),(29,"Icon-App-29x29@1x.png"),
        (58,"Icon-App-29x29@2x.png"),(87,"Icon-App-29x29@3x.png"),
        (40,"Icon-App-40x40@1x.png"),(80,"Icon-App-40x40@2x.png"),
        (120,"Icon-App-40x40@3x.png"),(120,"Icon-App-60x60@2x.png"),
        (180,"Icon-App-60x60@3x.png"),(76,"Icon-App-76x76@1x.png"),
        (152,"Icon-App-76x76@2x.png"),(167,"Icon-App-83.5x83.5@2x.png"),
        (1024,"Icon-App-1024x1024@1x.png"),
    ]
    for sz, nm in ios_list:
        full.resize((sz,sz), Image.LANCZOS).save(os.path.join(ios_base, nm))

    # Web
    web_base = os.path.join(OUT_DIR,"web","icons")
    for sz in [192,512]:
        r = full.resize((sz,sz), Image.LANCZOS)
        r.save(os.path.join(web_base,f"Icon-{sz}.png"))
        r.save(os.path.join(web_base,f"Icon-maskable-{sz}.png"))
    full.resize((32,32), Image.LANCZOS).save(os.path.join(OUT_DIR,"web","favicon.png"))

    # macOS
    mac_base = os.path.join(OUT_DIR,"macos","Runner","Assets.xcassets","AppIcon.appiconset")
    for sz, nm in zip([16,32,64,128,256,512,1024],
                      ["app_icon_16.png","app_icon_32.png","app_icon_64.png",
                       "app_icon_128.png","app_icon_256.png","app_icon_512.png",
                       "app_icon_1024.png"]):
        full.resize((sz,sz), Image.LANCZOS).save(os.path.join(mac_base, nm))

    # Windows
    szs = [16,32,48,64,96,128,256]
    imgs = [full.resize((s,s), Image.LANCZOS) for s in szs]
    imgs[0].save(os.path.join(OUT_DIR,"windows","runner","resources","app_icon.ico"),
                 format="ICO", sizes=[(s,s) for s in szs], append_images=imgs[1:])

    # Android adaptive foreground
    fg.resize((432,432), Image.LANCZOS).save(
        os.path.join(base,"drawable","ic_launcher_foreground.png"))

    # PlayStore (at project root, NOT in res/)
    full.resize((1024,1024), Image.LANCZOS).save(
        os.path.join(OUT_DIR, "playstore_icon.png"))

    print("Todos los iconos generados exitosamente!")

if __name__ == "__main__":
    save_all()
