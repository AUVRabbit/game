extends Node2D

# ===== 炼金炉 UI 面板 =====
# 点选材料 → 炼制 → 出武器

var selected_materials: Array = []  # 当前选中要投入的材料
var max_materials: int = 3

var panel: PanelContainer
var mat_container: VBoxContainer
var slot_container: HBoxContainer
var craft_button: Button
var result_label: Label
var close_button: Button
var recipe_list: VBoxContainer

var player: Node = null

func _ready():
    panel = $Panel
    mat_container = $Panel/VBoxContainer/Scroll/MaterialContainer
    slot_container = $Panel/VBoxContainer/Slots
    craft_button = $Panel/VBoxContainer/ButtonBar/CraftBtn
    result_label = $Panel/VBoxContainer/ResultLabel
    close_button = $Panel/VBoxContainer/ButtonBar/CloseBtn
    recipe_list = $Panel/VBoxContainer/RecipeScroll/RecipeList
    
    visible = false
    selected_materials.clear()
    craft_button.pressed.connect(on_craft)
    close_button.pressed.connect(close_ui)

func open_for(p: Node):
    player = p
    selected_materials.clear()
    visible = true
    result_label.text = ""
    refresh()

func close_ui():
    visible = false

func refresh():
    if not is_inside_tree():
        return
    refresh_inventory()
    refresh_slots()
    refresh_recipes()

func refresh_inventory():
    for child in mat_container.get_children():
        child.queue_free()
    
    var sorted = GameManager.inventory.keys()
    sorted.sort()
    
    for mat_id in sorted:
        var count = GameManager.inventory[mat_id]
        var mat_name = GameManager.materials_data[mat_id].name
        
        var btn = Button.new()
        btn.text = "%s  x%d" % [mat_name, count]
        btn.pressed.connect(func(): add_material(mat_id))
        mat_container.add_child(btn)

func refresh_slots():
    for child in slot_container.get_children():
        child.queue_free()
    
    for i in range(max_materials):
        var btn = Button.new()
        if i < selected_materials.size():
            btn.text = GameManager.materials_data[selected_materials[i]].name
            btn.pressed.connect(func(): remove_material(i))
        else:
            btn.text = "[空]"
            btn.disabled = true
        slot_container.add_child(btn)

func refresh_recipes():
    for child in recipe_list.get_children():
        child.queue_free()
    
    for recipe_id in GameManager.unlocked_recipes:
        var recipe = GameManager.recipes_data[recipe_id]
        var btn = Button.new()
        btn.text = "%s - %s" % [recipe.name, recipe.description]
        btn.pressed.connect(func(): show_recipe_info(recipe_id))
        recipe_list.add_child(btn)

func add_material(mat_id: String):
    if selected_materials.size() >= max_materials:
        return
    if GameManager.has_materials([mat_id]):
        selected_materials.append(mat_id)
        refresh_slots()

func remove_material(index: int):
    if index >= selected_materials.size():
        return
    selected_materials.remove_at(index)
    refresh_slots()

func on_craft():
    if selected_materials.is_empty():
        result_label.text = "请投入材料！"
        return
    
    var recipe_id = GameManager.try_craft_unknown(selected_materials)
    
    if recipe_id != "":
        if GameManager.craft_recipe(recipe_id):
            var recipe = GameManager.recipes_data[recipe_id]
            result_label.text = "✨ 炼制成功：" + recipe.name + " ✨"
            player.equip_weapon(recipe_id)
        else:
            result_label.text = "材料不足"
    else:
        var roll = randf()
        if roll < 0.05:
            result_label.text = "✨ 意外发现！但暂未解锁..."
        else:
            result_label.text = "💨 炼制失败...材料浪费"
            for mat in selected_materials:
                GameManager.remove_material(mat, 1)
    
    selected_materials.clear()
    refresh()

func show_recipe_info(recipe_id: String):
    var recipe = GameManager.recipes_data[recipe_id]
    result_label.text = "%s: %s" % [recipe.name, recipe.description]
