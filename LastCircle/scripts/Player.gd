extends CharacterBody2D

# ===== 玩家 =====
# WASD 移动 + 自动攻击 + Q 切换武器 + E 交互

const SPEED: float = 180.0
const MAX_HP: int = 100

@export var move_speed: float = SPEED
var hp: int = MAX_HP
var player_weapons: Array = []  # [recipe_id, recipe_id]，最多 2 把
var current_weapon_index: int = 0

var shield: Node = null
var is_inside_shield: bool = true
var invulnerable: float = 0.0

@onready var sprite: ColorRect = $Sprite
@onready var auto_attack: Node = $AutoAttack
@onready var weapon_display: Label = $UI/WeaponLabel

func _ready():
    hp = MAX_HP
    player_weapons = []
    current_weapon_index = 0
    update_weapon_display()

func _physics_process(delta):
    # 移动
    var input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
    velocity = input_dir * move_speed
    move_and_slide()
    
    # 无敌时间
    if invulnerable > 0:
        invulnerable -= delta
    
    # 检查是否在安全圈内
    check_shield()
    
    # 安全圈逻辑
    if shield and shield.is_active:
        if not is_inside_shield and shield.is_point_inside(global_position):
            is_inside_shield = true
        elif is_inside_shield and not shield.is_point_inside(global_position):
            # 跨出安全圈！
            is_inside_shield = false
            shield.disappear("player_exit")
            shield = null
    
    # 切武器
    if Input.is_action_just_pressed("switch_weapon") and player_weapons.size() > 1:
        current_weapon_index = (current_weapon_index + 1) % player_weapons.size()
        auto_attack.equip_weapon(get_current_recipe())
        update_weapon_display()
    
    # 交互
    if Input.is_action_just_pressed("interact"):
        var interact_area = get_node_or_null("InteractArea")
        if interact_area:
            for body in interact_area.get_overlapping_bodies():
                if body.has_method("on_interact"):
                    body.on_interact(self)
                    break

func check_shield():
    shield = get_tree().get_first_node_in_group("shield")
    
func equip_weapon(recipe_id: String):
    if recipe_id == "":
        return
    if player_weapons.size() >= 2:
        player_weapons[current_weapon_index] = recipe_id
    else:
        player_weapons.append(recipe_id)
    auto_attack.equip_weapon(get_current_recipe())
    update_weapon_display()

func get_current_recipe() -> Dictionary:
    if player_weapons.is_empty():
        return {}
    return GameManager.recipes_data.get(player_weapons[current_weapon_index], {})

func update_weapon_display():
    if player_weapons.is_empty():
        weapon_display.text = "无武器"
    else:
        weapon_display.text = "当前: " + player_weapons[current_weapon_index]

func take_damage(amount: int):
    if invulnerable > 0:
        return
    if shield and shield.is_active and is_inside_shield:
        return  # 安全圈内无敌
    hp -= amount
    invulnerable = 0.5
    # 闪红
    sprite.modulate = Color.RED
    await get_tree().create_timer(0.1).timeout
    sprite.modulate = Color.WHITE
    
    if hp <= 0:
        die()

func die():
    GameManager.game_over()

func heal(amount: int):
    hp = min(MAX_HP, hp + amount)
