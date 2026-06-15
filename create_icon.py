try:
    from PIL import Image, ImageDraw, ImageFont
    import os

    # Create icon - 1024x1024
    size = 1024
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    # Draw rounded rectangle background
    margin = 50
    draw.rounded_rectangle(
        [margin, margin, size-margin, size-margin],
        radius=200,
        fill=(108, 99, 255, 255)
    )

    # Draw S letter
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 600)
    except:
        font = ImageFont.load_default()

    text = "S"
    bbox = draw.textbbox((0, 0), text, font=font)
    text_width = bbox[2] - bbox[0]
    text_height = bbox[3] - bbox[1]
    x = (size - text_width) // 2
    y = (size - text_height) // 2 - 30
    draw.text((x, y), text, fill=(255, 255, 255, 255), font=font)

    # Save icon
    img.save('assets/images/icon.png')
    img.save('assets/images/icon_foreground.png')

    # Create splash - simpler version
    splash = Image.new('RGBA', (512, 512), (0, 0, 0, 0))
    draw2 = ImageDraw.Draw(splash)

    # Draw S
    try:
        font2 = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 300)
    except:
        font2 = ImageFont.load_default()

    bbox2 = draw2.textbbox((0, 0), "S", font=font2)
    tw = bbox2[2] - bbox2[0]
    th = bbox2[3] - bbox2[1]
    draw2.text(((512-tw)//2, (512-th)//2 - 20), "S",
               fill=(255, 255, 255, 255), font=font2)

    splash.save('assets/images/splash.png')
    print("✅ Icons created successfully!")

except ImportError:
    print("Installing Pillow...")
    os.system("pip install Pillow --break-system-packages")
    print("Run the script again!")
