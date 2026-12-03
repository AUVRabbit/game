extends Sprite2D

# ===== 像素精灵生成器 =====
# 用代码生成像素纹理
# 每行 pattern 必须等长！推荐 15 字符 × 15 行

const PIXEL_SIZE := 4

func build(pattern: Array, palette: Dictionary):
    if pattern.is_empty():
        return
    var rows: int = pattern.size()
    # 自动找最长行作为 cols
    var cols: int = 0
    for line in pattern:
        if line.length() > cols:
            cols = line.length()
    var img := Image.create(cols, rows, false, Image.FORMAT_RGBA8)
    for y in range(rows):
        var line: String = pattern[y]
        for x in range(cols):
            var color: Color = Color(0, 0, 0, 0)
            if x < line.length():
                var ch: String = line[x]
                if palette.has(ch):
                    color = palette[ch]
            img.set_pixel(x, y, color)
    var tex := ImageTexture.create_from_image(img)
    texture = tex
    centered = true
    scale = Vector2(PIXEL_SIZE, PIXEL_SIZE)


# ===== 预定义像素图案 =====

static func player_pattern() -> Dictionary:
    return {
        "pattern": [
            "   BBBBBBBB    ",
            "  BHWWWWWWHB   ",
            "  HHHHHHHHHH   ",
            "  HFFFFFFFFH   ",
            "  BFWWWWWWFB   ",
            "  FFFFFFFFFF   ",
            " FFFFSSSSFFFF  ",
            " SSSSSSSSSSSSSS",
            " SSSSSKKKKSSSSS",
            " SSSSGGGGSSSSSS",
            " SSSSSSSSSSSSSS",
            "  FFFFFFFFFF   ",
            "  LLLL  LLLL   ",
            "  LLLL  LLLL   ",
            "  MM    MM     ",
            "  MM    MM     ",
        ],
        "palette": {
            "B": Color(0.9, 0.9, 0.95),
            "H": Color(0.55, 0.6, 0.7),
            "W": Color(0.2, 0.25, 0.3),
            "F": Color(0.35, 0.7, 1.0),
            "S": Color(0.25, 0.55, 0.9),
            "K": Color(0.7, 0.45, 0.2),
            "L": Color(0.2, 0.4, 0.7),
            "M": Color(0.15, 0.2, 0.3),
            "G": Color(1.0, 0.9, 0.6),
        }
    }

static func spider_pattern() -> Dictionary:
    return {
        "pattern": [
            "  S  S    S  S ",
            "   S      S   ",
            "  S   RRRR   S ",
            " S   RRRRRR   S",
            "S   RRRRRRRR  S",
            "   RRRRRRRRR   ",
            "   RRYYRRYYR   ",
            "   RRRRRRRRR   ",
            "S   RRRRRRRR  S",
            " S   RRRRRR   S",
            "  S   RRRR   S ",
            "   S      S   ",
            "  S  S    S  S ",
            "              ",
            "              ",
            "              ",
        ],
        "palette": {
            "S": Color(0.3, 0.15, 0.2),
            "R": Color(0.7, 0.2, 0.3),
            "Y": Color(1.0, 0.95, 0.1),
        }
    }

static func turret_pattern() -> Dictionary:
    return {
        "pattern": [
            "              ",
            "              ",
            "   BBBBBBBB   ",
            "   BGGGGGBB   ",
            "   BGGGGGBB   ",
            "   BBBBBBBB   ",
            "   BBBBBBBB   ",
            "   BBBBBBBB   ",
            "  SSSSSSSSSS  ",
            " SSSSSSSSSSSS ",
            " SSSSSSSSSSSS ",
            " SSSSSSSSSSSS ",
            "SBBBBBBBBBBBBS",
            "              ",
            "              ",
            "              ",
        ],
        "palette": {
            "B": Color(0.5, 0.55, 0.6),
            "G": Color(0.2, 0.9, 0.3),
            "S": Color(0.25, 0.28, 0.35),
        }
    }

static func slime_pattern() -> Dictionary:
    return {
        "pattern": [
            "              ",
            "              ",
            "    GGGGGG    ",
            "   GGGGGGGG   ",
            "  GGGGGGGGGG  ",
            " GGGHHGGHHGGG ",
            " GGGHHGGHHGGG ",
            " GGGGGGGGGGGG ",
            " GGGGGGGGGGGG ",
            " GGGGGGGGGGGG ",
            "  GGGGGGGGGG  ",
            "   GGGGGGGG   ",
            "    GGGGGG    ",
            "              ",
            "              ",
            "              ",
        ],
        "palette": {
            "G": Color(0.2, 0.75, 0.35),
            "H": Color(0.7, 1.0, 0.8),
        }
    }

static func raider_pattern() -> Dictionary:
    return {
        "pattern": [
            "   HHHHHHHH   ",
            "  HAAAAAAAAH  ",
            "  AAAAAAAAAA  ",
            "  AFFFFFFFFA  ",
            "  AFWWWWWWFA  ",
            "  AAAAAAAAAA  ",
            " CCCCCCCCCCCC ",
            " CCCBBBBBBCCC ",
            " CCCCCCCCCCCC ",
            " CCCCCCCCCCCC ",
            "  CCCCCCCCCC  ",
            "  CCCCCCCCCC  ",
            "   LLLL LL    ",
            "   LLLL LL    ",
            "   MM   MM    ",
            "   MM   MM    ",
        ],
        "palette": {
            "H": Color(0.45, 0.25, 0.15),
            "A": Color(0.35, 0.2, 0.12),
            "F": Color(0.8, 0.65, 0.5),
            "W": Color(0.1, 0.1, 0.1),
            "C": Color(1.0, 0.55, 0.15),
            "B": Color(0.25, 0.2, 0.15),
            "L": Color(0.4, 0.2, 0.15),
            "M": Color(0.15, 0.1, 0.05),
        }
    }
