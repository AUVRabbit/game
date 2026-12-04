extends Node

# ===== 全局游戏管理器 =====

signal state_changed(new_state)
signal inventory_changed()

# 状态常量
const MENU := 0
const PLAYING := 1
const GAMEOVER := 2
const VICTORY := 3
# 枚举类（给代码引用 State.PLAYING 用）
class State:
    const MENU := 0
    const PLAYING := 1
    const GAMEOVER := 2
    const VICTORY := 3

var current_state: int = MENU
var materials_data: Dictionary = {}
var recipes_data: Dictionary = {}

# 永久解锁
var unlocked_recipes: Array = []
var unlocked_materials: Array = []

# 本局数据
var inventory: Dictionary = {}  # {material_id: count}
var crafted_weapons: Array = []  # 本局炼过的武器 recipe ids
var survived_time: float = 0.0
var kill_count: int = 0
var kill_records: Dictionary = {}  # {enemy_type: kill_count} 本局击杀资料

const SAVE_PATH = "user://meta_progress.json"
const SHIELD_DURATION: float = 180.0  # 3 分钟

func _ready():
    load_data()
    load_save()
    # 直接进入游戏（没有主菜单）
    start_game()

func load_data():
    # 加载材料数据
    var mat_file = FileAccess.open("res://data/materials.json", FileAccess.READ)
    if mat_file:
        var mat_json = JSON.new()
        if mat_json.parse(mat_file.get_as_text()) == OK:
            materials_data = mat_json.data.get("materials", {})
    
    # 加载配方数据
    var rec_file = FileAccess.open("res://data/recipes.json", FileAccess.READ)
    if rec_file:
        var rec_json = JSON.new()
        if rec_json.parse(rec_file.get_as_text()) == OK:
            recipes_data = rec_json.data.get("recipes", {})

func load_save():
    var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file:
        var json = JSON.new()
        if json.parse(file.get_as_text()) == OK:
            unlocked_recipes = json.data.get("unlocked_recipes", [])
            unlocked_materials = json.data.get("unlocked_materials", [])
    
    # 确保基础材料默认解锁
    for mat_id in ["wood_stick", "steel_pipe", "spring", "copper_wire"]:
        if mat_id not in unlocked_materials:
            unlocked_materials.append(mat_id)

func save_progress():
    var data = {
        "unlocked_recipes": unlocked_recipes,
        "unlocked_materials": unlocked_materials
    }
    var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify(data))

func start_game():
    current_state = PLAYING
    inventory.clear()
    crafted_weapons.clear()
    survived_time = 0.0
    kill_count = 0
    # 开局送 1 个基础材料
    inventory["wood_stick"] = 1
    inventory["copper_wire"] = 1
    state_changed.emit(current_state)

func go_to_menu():
    current_state = MENU
    state_changed.emit(current_state)

func game_over():
    current_state = GAMEOVER
    save_progress()
    state_changed.emit(current_state)

func victory():
    current_state = VICTORY
    save_progress()
    state_changed.emit(current_state)

func add_material(mat_id: String, count: int = 1):
    if mat_id not in unlocked_materials:
        unlocked_materials.append(mat_id)
    inventory[mat_id] = inventory.get(mat_id, 0) + count
    inventory_changed.emit()

func remove_material(mat_id: String, count: int = 1) -> bool:
    if inventory.get(mat_id, 0) < count:
        return false
    inventory[mat_id] -= count
    if inventory[mat_id] <= 0:
        inventory.erase(mat_id)
    inventory_changed.emit()
    return true

func has_materials(inputs: Array) -> bool:
    var temp: Dictionary = {}
    for mat in inputs:
        temp[mat] = temp.get(mat, 0) + 1
    for mat_id in temp:
        if inventory.get(mat_id, 0) < temp[mat_id]:
            return false
    return true

func instance() -> Node:
    return get_node("/root/GameManager")

func record_kill(enemy_type: String, mutate_level: int = 0):
    kill_records[enemy_type] = kill_records.get(enemy_type, 0) + 1

func craft_recipe(recipe_id: String) -> bool:
    if not recipes_data.has(recipe_id):
        return false
    
    var recipe = recipes_data[recipe_id]
    if not has_materials(recipe.inputs):
        return false
    
    # 消耗材料
    var temp: Dictionary = {}
    for mat in recipe.inputs:
        temp[mat] = temp.get(mat, 0) + 1
    for mat_id in temp:
        remove_material(mat_id, temp[mat_id])
    
    # 记录
    if recipe_id not in crafted_weapons:
        crafted_weapons.append(recipe_id)
    
    # 解锁
    if recipe_id not in unlocked_recipes:
        unlocked_recipes.append(recipe_id)
    for mat_id in recipe.inputs:
        if mat_id not in unlocked_materials:
            unlocked_materials.append(mat_id)
    
    save_progress()
    return true

func try_craft_unknown(inputs: Array) -> String:
    """尝试炼未知配方，返回 recipe_id 或空字符串"""
    # 先排序保证匹配
    var sorted_inputs = inputs.duplicate()
    sorted_inputs.sort()
    
    for recipe_id in recipes_data:
        var recipe_inputs = recipes_data[recipe_id].inputs.duplicate()
        recipe_inputs.sort()
        if recipe_inputs == sorted_inputs:
            return recipe_id
    return ""
