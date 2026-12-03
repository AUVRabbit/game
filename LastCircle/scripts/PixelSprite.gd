extends Sprite2D

# ===== 手工立绘风格像素精灵生成器 =====
# 特点：黑描边 + 颜色扰动 + 高光 + 阴影 + 轮廓噪点
# 用代码生成，但视觉上像手绘立绘

const PIXEL_SIZE := 5
const EDGE_COLOR := Color(0.05, 0.05, 0.08)
const HIGHLIGHT_BIAS := Color(0.15, 0.12, 0.08)
const SHADOW_BIAS := Color(-0.2, -0.22, -0.25)

func build(pattern: Array, palette: Dictionary):
    if pattern.is_empty():
        return
    var rows: int = pattern.size()
    var cols: int = 0
    for line in pattern:
        if line.length() > cols:
            cols = line.length()

    # 第一步：原始颜色图
    var base_img := Image.create(cols, rows, false, Image.FORMAT_RGBA8)
    var has_color := Image.create(cols, rows, false, Image.FORMAT_RGBA8)
    for y in range(rows):
        var line: String = pattern[y]
        for x in range(cols):
            var color: Color = Color(0, 0, 0, 0)
            if x < line.length():
                var ch: String = line[x]
                if palette.has(ch):
                    color = palette[ch]
                    has_color.set_pixel(x, y, Color(1,1,1,1))
            base_img.set_pixel(x, y, color)

    # 第二步：添加描边
    var outlined_img := Image.create(cols, rows, false, Image.FORMAT_RGBA8)
    for y in range(rows):
        for x in range(cols):
            var is_edge: bool = false
            var cur_alpha: float = has_color.get_pixel(x, y).a
            if cur_alpha > 0.5:
                for dx in [-1, 0, 1]:
                    for dy in [-1, 0, 1]:
                        if dx == 0 and dy == 0:
                            continue
                        var nx: int = x + dx
                        var ny: int = y + dy
                        if nx < 0 or nx >= cols or ny < 0 or ny >= rows:
                            is_edge = true
                            continue
                        if has_color.get_pixel(nx, ny).a < 0.5:
                            is_edge = true
            if is_edge and cur_alpha > 0.5:
                outlined_img.set_pixel(x, y, EDGE_COLOR)
            else:
                outlined_img.set_pixel(x, y, base_img.get_pixel(x, y))

    # 第三步：添加高光（右上方向偏亮）和阴影（左下偏暗）
    var final_img := Image.create(cols, rows, false, Image.FORMAT_RGBA8)
    for y in range(rows):
        for x in range(cols):
            var col := outlined_img.get_pixel(x, y)
            if col.a < 0.5:
                final_img.set_pixel(x, y, col)
                continue
            # 找到原始底色做明暗
            var orig_col := base_img.get_pixel(x, y)
            if orig_col.a < 0.5:
                final_img.set_pixel(x, y, col)
                continue
            # 右上邻居是否为空 → 高光
            var has_top_right := false
            if x > 0 and y > 0:
                has_top_right = has_color.get_pixel(x-1, y-1).a > 0.5
            if not has_top_right:
                # 顶部或左边缘 → 高光
                orig_col = orig_col + HIGHLIGHT_BIAS
                orig_col.a = col.a
            # 左下邻居是否为空 → 阴影
            var has_bot_left := false
            if x < cols-1 and y < rows-1:
                has_bot_left = has_color.get_pixel(x+1, y+1).a > 0.5
            if not has_bot_left:
                orig_col = orig_col + SHADOW_BIAS
                orig_col.a = col.a
            # 合并描边
            if col.a > 0.5 and randi() % 10 < 2 and not has_top_right and not has_bot_left:
                # 偶尔添加手绘噪点
                final_img.set_pixel(x, y, EDGE_COLOR.lerp(orig_col, 0.7))
            else:
                final_img.set_pixel(x, y, orig_col)

    var tex := ImageTexture.create_from_image(final_img)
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

# 变异版本：颜色偏深 + 扭曲
static func mutate_color(base_palette: Dictionary, seed: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed
    var result: Dictionary = {}
    for key in base_palette.keys():
        var c: Color = base_palette[key]
        if c.a > 0.01:
            var drift := rng.randf_range(-0.15, 0.15)
            c = Color(
                clampf(c.r + drift, 0, 1),
                clampf(c.g + drift + rng.randf_range(-0.05, 0.05), 0, 1),
                clampf(c.b + drift + rng.randf_range(-0.1, 0.1), 0, 1),
                c.a
            )
        result[key] = c
    return result
