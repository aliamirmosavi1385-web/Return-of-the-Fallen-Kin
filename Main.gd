extends Node3D

# =================================
# RETURN OF THE FALLEN KING
# Godot 4 - Game Prototype
# =================================

var coins = 500
var castle_level = 1
var building_mode = false
var selected_building = "Farm"

var player: CharacterBody3D
var camera: Camera3D
var camera_pivot: Node3D
var buildings_root: Node3D

var speed = 6.0
var mouse_sensitivity = 0.003

var building_data = {
    "Farm": {"cost": 100, "income": 10},
    "Barracks": {"cost": 200, "income": 0},
    "Blacksmith": {"cost": 300, "income": 0},
    "ArcherTower": {"cost": 250, "income": 0},
    "Market": {"cost": 400, "income": 25}
}

var ui_label: Label
var build_menu: VBoxContainer

# =================================
# START GAME
# =================================

func _ready():
    create_world()
    create_player()
    create_ui()
    create_inputs()
    update_ui()

# =================================
# INPUTS
# =================================

func create_inputs():

    var keys = {
        "move_forward": KEY_W,
        "move_back": KEY_S,
        "move_left": KEY_A,
        "move_right": KEY_D,
        "jump": KEY_SPACE,
        "build_mode": KEY_B
    }

    for action in keys:
        if not InputMap.has_action(action):
            InputMap.add_action(action)

        var event = InputEventKey.new()
        event.physical_keycode = keys[action]
        InputMap.action_add_event(action, event)

# =================================
# WORLD
# =================================

func create_world():

    var ground = MeshInstance3D.new()
    var mesh = BoxMesh.new()

    mesh.size = Vector3(100, 1, 100)
    ground.mesh = mesh
    ground.position.y = -0.5
    add_child(ground)

    var material = StandardMaterial3D.new()
    material.albedo_color = Color(0.25, 0.45, 0.2)
    ground.material_override = material

    var light = DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-50, 30, 0)
    add_child(light)

    buildings_root = Node3D.new()
    buildings_root.name = "Buildings"
    add_child(buildings_root)

# =================================
# PLAYER
# =================================

func create_player():

    player = CharacterBody3D.new()
    player.name = "Knight"
    add_child(player)

    var body = MeshInstance3D.new()
    var capsule = CapsuleMesh.new()

    capsule.height = 2
    capsule.radius = 0.4

    body.mesh = capsule
    body.position.y = 1

    player.add_child(body)

    var shape = CollisionShape3D.new()
    var collision = CapsuleShape3D.new()

    collision.height = 2
    collision.radius = 0.4

    shape.shape = collision
    shape.position.y = 1

    player.add_child(shape)

    camera_pivot = Node3D.new()
    camera_pivot.position.y = 1.5
    player.add_child(camera_pivot)

    camera = Camera3D.new()
    camera.position = Vector3(0, 2, 5)
    camera_pivot.add_child(camera)
    camera.current = true

# =================================
# PLAYER MOVEMENT
# =================================

func _physics_process(delta):

    if building_mode:
        return

    var input_dir = Input.get_vector(
        "move_left",
        "move_right",
        "move_forward",
        "move_back"
    )

    var direction = (
        player.transform.basis *
        Vector3(input_dir.x, 0, input_dir.y)
    ).normalized()

    if direction:
        player.velocity.x = direction.x * speed
        player.velocity.z = direction.z * speed
    else:
        player.velocity.x = move_toward(
            player.velocity.x, 0, speed
        )
        player.velocity.z = move_toward(
            player.velocity.z, 0, speed
        )

    if not player.is_on_floor():
        player.velocity.y -= 9.8 * delta

    if Input.is_action_just_pressed("jump") and player.is_on_floor():
        player.velocity.y = 4.5

    player.move_and_slide()

# =================================
# MOUSE AND CAMERA
# =================================

func _unhandled_input(event):

    if event is InputEventMouseMotion and not building_mode:

        player.rotate_y(
            -event.relative.x * mouse_sensitivity
        )

        camera_pivot.rotate_x(
            -event.relative.y * mouse_sensitivity
        )

        camera_pivot.rotation.x = clamp(
            camera_pivot.rotation.x, -1.2, 0.8
        )

    if event.is_action_pressed("build_mode"):
        toggle_build_mode()

    if building_mode and event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
            place_building()

# =================================
# BUILD MODE
# =================================

func toggle_build_mode():

    building_mode = !building_mode

    if building_mode:
        camera.position = Vector3(0, 25, 0)
        camera.rotation_degrees = Vector3(-90, 0, 0)
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        build_menu.visible = true

    else:
        camera.position = Vector3(0, 2, 5)
        camera.rotation_degrees = Vector3.ZERO
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
        build_menu.visible = false

# =================================
# BUILDINGS
# =================================

func place_building():

    var building = create_building(selected_building)

    if building == null:
        return

    var ray_origin = camera.project_ray_origin(
        get_viewport().get_mouse_position()
    )

    var ray_direction = camera.project_ray_normal(
        get_viewport().get_mouse_position()
    )

    var plane = Plane(Vector3.UP, 0)
    var hit = plane.intersects_ray(
        ray_origin,
        ray_direction
    )

    if hit == null:
        building.queue_free()
        return

    if abs(hit.x) > 48 or abs(hit.z) > 48:
        building.queue_free()
        return

    if not buy_building(selected_building):
        building.queue_free()
        return

    buildings_root.add_child(building)
    building.global_position = hit
    update_ui()

func create_building(type: String):

    if not building_data.has(type):
        return null

    var building = StaticBody3D.new()

    var mesh_instance = MeshInstance3D.new()
    var mesh = BoxMesh.new()

    mesh.size = Vector3(4, 3, 4)
    mesh_instance.mesh = mesh

    var material = StandardMaterial3D.new()

    match type:
        "Farm":
            material.albedo_color = Color(0.8, 0.65, 0.2)
        "Barracks":
            material.albedo_color = Color(0.5, 0.3, 0.2)
        "Blacksmith":
            material.albedo_color = Color(0.3, 0.3, 0.35)
        "ArcherTower":
            material.albedo_color = Color(0.4, 0.4, 0.3)
        "Market":
            material.albedo_color = Color(0.7, 0.4, 0.2)

    mesh_instance.material_override = material
    mesh_instance.position.y = 1.5

    building.add_child(mesh_instance)

    return building

# =================================
# ECONOMY
# =================================

func buy_building(type: String) -> bool:

    var cost = building_data[type]["cost"]

    if coins < cost:
        print("Not enough coins!")
        return false

    coins -= cost

    if type == "Farm":
        start_farm_income()

    if type == "Market":
        start_market_income()

    return true

func start_farm_income():

    var timer = Timer.new()
    timer.wait_time = 10
    add_child(timer)

    timer.timeout.connect(func():
        coins += 10
        update_ui()
    )

    timer.start()

func start_market_income():

    var timer = Timer.new()
    timer.wait_time = 15
    add_child(timer)

    timer.timeout.connect(func():
        coins += 25
        update_ui()
    )

    timer.start()

# =================================
# CASTLE UPGRADE
# =================================

func upgrade_castle():

    var cost = castle_level * 500

    if coins >= cost:
        coins -= cost
        castle_level += 1
        update_ui()
        print("Castle Level: ", castle_level)
    else:
        print("Not enough coins!")

# =================================
# USER INTERFACE
# =================================

func create_ui():

    var canvas = CanvasLayer.new()
    add_child(canvas)

    ui_label = Label.new()
    ui_label.position = Vector2(20, 20)
    ui_label.add_theme_font_size_override("font_size", 22)
    canvas.add_child(ui_label)

    build_menu = VBoxContainer.new()
    build_menu.position = Vector2(20, 100)
    canvas.add_child(build_menu)

    var title = Label.new()
    title.text = "KINGDOM BUILDINGS"
    build_menu.add_child(title)

    var types = [
        "Farm",
        "Barracks",
        "Blacksmith",
        "ArcherTower",
        "Market"
    ]

    for type in types:

        var button = Button.new()
        button.text = type + " - " + str(building_data[type]["cost"])

        button.pressed.connect(func():
            selected_building = type
            print("Selected: ", type)
        )

        build_menu.add_child(button)

    var upgrade_button = Button.new()
    upgrade_button.text = "Upgrade Castle"

    upgrade_button.pressed.connect(upgrade_castle)
    build_menu.add_child(upgrade_button)

    build_menu.visible = false

func update_ui():

    ui_label.text = (
        "KINGDOM: THE FALLEN KING\n" +
        "Coins: " + str(coins) + "\n" +
        "Castle Level: " + str(castle_level) + "\n" +
        "Press B to Build"
    )
