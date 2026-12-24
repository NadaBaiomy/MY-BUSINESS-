extends Node2D

# MY BUSINESS - playable offline prototype
const SAVE_PATH := "user://my_business_save.json"
const TILE_W := 96.0
const TILE_H := 48.0

var player_pos := Vector2(0, 0)
var move_dir := Vector2.ZERO
var coins := 5000
var stock := {"Water": 10, "Juice": 8, "Chips": 8, "Milk": 5}
var prices := {"Water": 8, "Juice": 15, "Chips": 12, "Milk": 22, "Coffee": 30, "Sandwich": 45, "Cake": 38, "Shirt": 130, "Shoes": 190, "Phone": 1250, "Headphones": 230}
var costs := {"Water": 5, "Juice": 10, "Chips": 8, "Milk": 15, "Coffee": 18, "Sandwich": 25, "Cake": 20, "Shirt": 80, "Shoes": 120, "Phone": 900, "Headphones": 150}
var sales_total := 0
var language := "en"
var status_text := "Welcome! Visit the grocery store."
var staff_count := 0
var customers_served := 0
var payroll_expense := 0
var supplier_spend := 0
var cost_of_goods_sold := 0
var invoice_history: Array = []
var invoice_sequence := 1
var active_branch := "Grocery"
var unlocked_branches: Array = ["Grocery"]
var branch_revenue := {"Grocery": 0, "Cafe": 0, "Restaurant": 0, "Clothing": 0, "Electronics": 0}
var customer_satisfaction := 50
var branch_stock := {}
var branch_staff := {"Grocery": 0, "Cafe": 0, "Restaurant": 0, "Clothing": 0, "Electronics": 0}
var branch_cogs := {"Grocery": 0, "Cafe": 0, "Restaurant": 0, "Clothing": 0, "Electronics": 0}
var branch_payroll := {"Grocery": 0, "Cafe": 0, "Restaurant": 0, "Clothing": 0, "Electronics": 0}
var competitor_prices := {}
var competitor_businesses: Array = []
var market_demand := {}
var market_timer := 0.0
var market_day := 1
var customer_order: Dictionary = {}
var order_time_left := 0.0
var order_display_timer := 0.0
var mission_day := 1
var mission_type := "sales"
var mission_progress := 0
var mission_completed := false
var player_xp := 0
var player_level := 1
var fulfilled_orders := 0
var achievement_flags: Dictionary = {}
var business_panel: PanelContainer
var ui_layer: CanvasLayer
var hud_label: Label
var status_label: Label
var shop_panel: PanelContainer
var product_box: VBoxContainer

func _ready() -> void:
    _load_game()
    _initialize_branch_stocks()
    _initialize_market()
    _initialize_competitors()
    _refresh_daily_missions()
    _build_ui()
    queue_redraw()

func _process(delta: float) -> void:
    if not customer_order.is_empty():
        order_time_left -= delta
        order_display_timer += delta
        if order_display_timer >= 1.0:
            order_display_timer = 0.0
            _refresh_order_panel()
        if order_time_left <= 0.0:
            customer_order.clear()
            order_time_left = 0.0
            customer_satisfaction = maxi(0, customer_satisfaction - 5)
            status_text = _tr("انتهت مهلة الطلب وخسرت رضا العميل.", "Customer order expired; satisfaction decreased.")
            _refresh_order_panel()
            _refresh_branch_panel()
            _refresh_ui()
            _save_game()
    market_timer += delta
    if market_timer >= 60.0:
        market_timer = 0.0
        _advance_market_day()
    var keyboard := Vector2(
        Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left"),
        Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
    )
    var direction := move_dir + keyboard
    if direction.length() > 1.0:
        direction = direction.normalized()
    player_pos += direction * 180.0 * delta
    player_pos.x = clamp(player_pos.x, -430.0, 430.0)
    player_pos.y = clamp(player_pos.y, -180.0, 180.0)
    queue_redraw()

func _world_to_screen(p: Vector2) -> Vector2:
    return Vector2((p.x - p.y) * 0.72, (p.x + p.y) * 0.36)

func _draw() -> void:
    for x in range(-7, 8):
        for y in range(-5, 6):
            var p := _world_to_screen(Vector2(x * 64, y * 64))
            var color := Color("#82bd72") if (x + y) % 2 == 0 else Color("#8ac779")
            _draw_diamond(p, TILE_W, TILE_H, color)
    for i in range(-5, 6):
        var p := _world_to_screen(Vector2(i * 64, 0))
        _draw_diamond(p, TILE_W, TILE_H, Color("#b9b3a5"))
    for p in [Vector2(-350,-120), Vector2(-300,130), Vector2(330,-130), Vector2(360,100), Vector2(-80,180)]:
        _draw_tree(_world_to_screen(p))
    _draw_building(_world_to_screen(Vector2(170, -80)), Color("#f2a65a"), "GROCERY")
    _draw_building(_world_to_screen(Vector2(-190, 80)), Color("#78a9d8"), "HOME")
    var pp := _world_to_screen(player_pos)
    var shadow := PackedVector2Array()
    for i in range(16):
        var a := TAU * float(i) / 16.0
        shadow.append(pp + Vector2(cos(a) * 13.0, 15.0 + sin(a) * 6.0))
    draw_colored_polygon(shadow, Color(0,0,0,0.2))
    draw_circle(pp + Vector2(0,-8), 13, Color("#f2c6a0"))
    draw_colored_polygon(PackedVector2Array([pp+Vector2(-12,5),pp+Vector2(12,5),pp+Vector2(10,27),pp+Vector2(-10,27)]), Color("#4e75c9"))
    draw_circle(pp + Vector2(-4,-10), 2, Color("#333333"))
    draw_circle(pp + Vector2(4,-10), 2, Color("#333333"))
    if player_pos.distance_to(Vector2(170,-80)) < 110:
        draw_string(ThemeDB.fallback_font, pp + Vector2(-80,-38), _tr("اضغط متجر", "TAP SHOP"), HORIZONTAL_ALIGNMENT_CENTER, 160, 18, Color.WHITE)

func _draw_diamond(center: Vector2, w: float, h: float, color: Color) -> void:
    draw_colored_polygon(PackedVector2Array([
        center + Vector2(0,-h/2), center + Vector2(w/2,0),
        center + Vector2(0,h/2), center + Vector2(-w/2,0)
    ]), color)
    draw_polyline(PackedVector2Array([
        center + Vector2(0,-h/2), center + Vector2(w/2,0),
        center + Vector2(0,h/2), center + Vector2(-w/2,0),
        center + Vector2(0,-h/2)
    ]), Color(0,0,0,0.08), 1.0)

func _draw_tree(p: Vector2) -> void:
    draw_rect(Rect2(p + Vector2(-5,0), Vector2(10,24)), Color("#815334"))
    draw_circle(p + Vector2(0,-12), 22, Color("#327d4b"))
    draw_circle(p + Vector2(-12,-6), 14, Color("#45975a"))
    draw_circle(p + Vector2(12,-7), 14, Color("#55a965"))

func _draw_building(p: Vector2, wall: Color, sign: String) -> void:
    var top := PackedVector2Array([p+Vector2(0,-65),p+Vector2(70,-32),p+Vector2(0,2),p+Vector2(-70,-32)])
    draw_colored_polygon(top, wall.lightened(0.2))
    draw_colored_polygon(PackedVector2Array([p+Vector2(-70,-32),p+Vector2(0,2),p+Vector2(0,68),p+Vector2(-70,32)]), wall.darkened(0.12))
    draw_colored_polygon(PackedVector2Array([p+Vector2(0,2),p+Vector2(70,-32),p+Vector2(70,32),p+Vector2(0,68)]), wall.darkened(0.25))
    draw_rect(Rect2(p+Vector2(-23,5), Vector2(24,42)), Color("#5a4438"))
    draw_rect(Rect2(p+Vector2(18,10), Vector2(28,22)), Color("#a8e0e8"))
    draw_string(ThemeDB.fallback_font, p+Vector2(-48,-40), sign, HORIZONTAL_ALIGNMENT_CENTER, 96, 13, Color("#263238"))

func _build_ui() -> void:
    ui_layer = CanvasLayer.new()
    add_child(ui_layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui_layer.add_child(root)
    var top := PanelContainer.new()
    top.position = Vector2(12, 10)
    top.custom_minimum_size = Vector2(340, 74)
    root.add_child(top)
    var top_row := HBoxContainer.new()
    top.add_child(top_row)
    hud_label = Label.new()
    hud_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    hud_label.add_theme_font_size_override("font_size", 18)
    top_row.add_child(hud_label)
    var lang_btn := Button.new()
    lang_btn.text = "عربي / EN"
    lang_btn.pressed.connect(_toggle_language)
    top_row.add_child(lang_btn)
    status_label = Label.new()
    status_label.position = Vector2(12, 92)
    status_label.add_theme_color_override("font_color", Color.WHITE)
    status_label.add_theme_font_size_override("font_size", 17)
    root.add_child(status_label)
    var shop_btn := Button.new()
    shop_btn.text = _tr("افتح البقالة", "Open Grocery")
    shop_btn.position = Vector2(12, 135)
    shop_btn.custom_minimum_size = Vector2(180, 48)
    shop_btn.pressed.connect(_open_shop)
    root.add_child(shop_btn)
    var save_btn := Button.new()
    save_btn.text = _tr("حفظ", "Save")
    save_btn.position = Vector2(202, 135)
    save_btn.custom_minimum_size = Vector2(100, 48)
    save_btn.pressed.connect(_save_game)
    root.add_child(save_btn)
    var office_btn := Button.new()
    office_btn.text = _tr("إدارة النشاط", "Business Office")
    office_btn.position = Vector2(312, 135)
    office_btn.custom_minimum_size = Vector2(170, 48)
    office_btn.pressed.connect(_open_business_office)
    root.add_child(office_btn)
    _build_business_office(root)
    _build_finance_panel(root)
    _build_branch_panel(root)
    _build_market_panel(root)
    _build_order_panel(root)
    var missions_btn := Button.new()
    missions_btn.text = _tr("المهام والإنجازات", "Missions & Achievements")
    missions_btn.position = Vector2(312, 190)
    missions_btn.custom_minimum_size = Vector2(170, 44)
    missions_btn.pressed.connect(_open_missions_panel)
    root.add_child(missions_btn)
    _build_missions_panel(root)
    _make_controls(root)
    shop_panel = PanelContainer.new()
    shop_panel.position = Vector2(500, 85)
    shop_panel.custom_minimum_size = Vector2(430, 430)
    shop_panel.visible = false
    root.add_child(shop_panel)
    var shop_v := VBoxContainer.new()
    shop_panel.add_child(shop_v)
    var title := Label.new()
    title.name = "ShopTitle"
    title.text = _tr("البقالة - شراء وبيع", "Grocery - Buy & Sell")
    title.add_theme_font_size_override("font_size", 22)
    shop_v.add_child(title)
    product_box = VBoxContainer.new()
    shop_v.add_child(product_box)
    var close_btn := Button.new()
    close_btn.text = _tr("إغلاق", "Close")
    close_btn.pressed.connect(func(): shop_panel.visible = false)
    shop_v.add_child(close_btn)
    _refresh_ui()

func _make_controls(root: Control) -> void:
    var pad := GridContainer.new()
    pad.columns = 3
    pad.position = Vector2(12, 430)
    pad.add_theme_constant_override("h_separation", 4)
    pad.add_theme_constant_override("v_separation", 4)
    root.add_child(pad)
    var mapping := [
        ["", Vector2.ZERO], ["↑", Vector2.UP], ["", Vector2.ZERO],
        ["←", Vector2.LEFT], ["↓", Vector2.DOWN], ["→", Vector2.RIGHT]
    ]
    for item in mapping:
        var b := Button.new()
        b.text = item[0]
        b.custom_minimum_size = Vector2(58, 48)
        if item[0] == "":
            b.disabled = true
        else:
            var d: Vector2 = item[1]
            b.button_down.connect(func(): move_dir += d)
            b.button_up.connect(func(): move_dir -= d)
        pad.add_child(b)

func _open_shop() -> void:
    shop_panel.visible = true
    var title := shop_panel.find_child("ShopTitle", true, false) as Label
    if title:
        title.text = _tr("إدارة الفرع: ", "Branch: ") + active_branch
    _refresh_products()

func _refresh_products() -> void:
    for child in product_box.get_children():
        child.queue_free()
    for key in stock.keys():
        var row := HBoxContainer.new()
        product_box.add_child(row)
        var label := Label.new()
        label.text = "%s | %s: %d | %s: %d" % [_product_name(key), _tr("المخزون","Stock"), stock[key], _tr("سعر البيع","Sell"), _market_sale_price(key)]
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(label)
        var buy := Button.new()
        buy.text = _tr("شراء","Buy")
        buy.pressed.connect(func(): _buy_product(key))
        row.add_child(buy)
        var sell := Button.new()
        sell.text = _tr("بيع","Sell")
        sell.pressed.connect(func(): _sell_product(key))
        row.add_child(sell)

func _buy_product(key: String) -> void:
    var amount := 5
    var total: int = costs[key] * amount
    if coins < total:
        status_text = _tr("رصيدك لا يكفي للشراء.", "Not enough money.")
    else:
        coins -= total
        stock[key] += amount
        supplier_spend += total
        _record_invoice("PURCHASE", key, amount, costs[key], total)
        status_text = _tr("اشتريت 5 وحدات من ", "Bought 5 units of ") + _product_name(key)
    branch_stock[active_branch] = stock.duplicate(true)
    _refresh_ui()
    _refresh_products()
    _refresh_finance_report()
    _save_game()

func _sell_product(key: String) -> void:
    if stock[key] <= 0:
        status_text = _tr("المنتج غير متوفر في المخزون.", "Out of stock.")
    else:
        stock[key] -= 1
        var sale_price := _market_sale_price(key)
        coins += sale_price
        sales_total += sale_price
        cost_of_goods_sold += costs[key]
        branch_cogs[active_branch] = int(branch_cogs.get(active_branch, 0)) + int(costs[key])
        customers_served += 1
        branch_revenue[active_branch] = int(branch_revenue.get(active_branch, 0)) + sale_price
        _apply_competition_effect(key)
        _record_mission_sale(sale_price)
        _record_invoice("SALE", key, 1, sale_price, sale_price)
        status_text = _tr("تم بيع وحدة من ", "Sold one ") + _product_name(key)
    branch_stock[active_branch] = stock.duplicate(true)
    _refresh_ui()
    _refresh_products()
    _refresh_finance_report()
    _refresh_branch_panel()
    _refresh_market_panel()
    _save_game()

func _refresh_ui() -> void:
    if hud_label:
        hud_label.text = "%s: %d     %s: %d" % [_tr("الرصيد","Cash"), coins, _tr("المبيعات","Sales"), sales_total]
    if status_label:
        status_label.text = _tr("الحالة: ", "Status: ") + status_text

func _toggle_language() -> void:
    language = "ar" if language == "en" else "en"
    for child in ui_layer.get_children():
        child.queue_free()
    _build_ui()

func _tr(ar: String, en: String) -> String:
    return ar if language == "ar" else en

func _product_name(key: String) -> String:
    var names := {
        "Water": _tr("مياه","Water"),
        "Juice": _tr("عصير","Juice"),
        "Chips": _tr("شيبسي","Chips"),
        "Milk": _tr("لبن","Milk"),
        "Coffee": _tr("قهوة","Coffee"),
        "Sandwich": _tr("ساندوتش","Sandwich"),
        "Cake": _tr("كيك","Cake"),
        "Shirt": _tr("قميص","Shirt"),
        "Shoes": _tr("حذاء","Shoes"),
        "Phone": _tr("هاتف","Phone"),
        "Headphones": _tr("سماعة","Headphones")
    }
    return names[key]

func _save_game() -> void:
    var data := {"coins": coins, "stock": stock, "sales_total": sales_total, "player_x": player_pos.x, "player_y": player_pos.y, "language": language, "staff_count": staff_count, "customers_served": customers_served, "payroll_expense": payroll_expense, "supplier_spend": supplier_spend, "cost_of_goods_sold": cost_of_goods_sold, "invoice_history": invoice_history, "invoice_sequence": invoice_sequence, "active_branch": active_branch, "unlocked_branches": unlocked_branches, "branch_revenue": branch_revenue, "customer_satisfaction": customer_satisfaction, "branch_stock": branch_stock, "branch_staff": branch_staff, "branch_cogs": branch_cogs, "branch_payroll": branch_payroll, "competitor_prices": competitor_prices, "competitor_businesses": competitor_businesses, "market_demand": market_demand, "market_day": market_day, "customer_order": customer_order, "order_time_left": order_time_left, "mission_day": mission_day, "mission_type": mission_type, "mission_progress": mission_progress, "mission_completed": mission_completed, "player_xp": player_xp, "player_level": player_level, "fulfilled_orders": fulfilled_orders, "achievement_flags": achievement_flags}
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify(data))
        status_text = _tr("تم حفظ تقدمك.", "Progress saved.")
        _refresh_ui()

func _load_game() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if not file:
        return
    var parsed = JSON.parse_string(file.get_as_text())
    if typeof(parsed) == TYPE_DICTIONARY:
        coins = int(parsed.get("coins", coins))
        stock = parsed.get("stock", stock)
        sales_total = int(parsed.get("sales_total", 0))
        player_pos = Vector2(float(parsed.get("player_x", 0)), float(parsed.get("player_y", 0)))
        language = str(parsed.get("language", "en"))
        staff_count = int(parsed.get("staff_count", 0))
        customers_served = int(parsed.get("customers_served", 0))
        payroll_expense = int(parsed.get("payroll_expense", 0))
        supplier_spend = int(parsed.get("supplier_spend", 0))
        cost_of_goods_sold = int(parsed.get("cost_of_goods_sold", 0))
        invoice_history = parsed.get("invoice_history", [])
        invoice_sequence = int(parsed.get("invoice_sequence", 1))
        active_branch = str(parsed.get("active_branch", "Grocery"))
        unlocked_branches = parsed.get("unlocked_branches", ["Grocery"])
        branch_revenue = parsed.get("branch_revenue", branch_revenue)
        customer_satisfaction = int(parsed.get("customer_satisfaction", 50))
        branch_stock = parsed.get("branch_stock", {})
        branch_staff = parsed.get("branch_staff", branch_staff)
        branch_cogs = parsed.get("branch_cogs", branch_cogs)
        branch_payroll = parsed.get("branch_payroll", branch_payroll)
        competitor_prices = parsed.get("competitor_prices", {})
        competitor_businesses = parsed.get("competitor_businesses", [])
        market_demand = parsed.get("market_demand", {})
        market_day = int(parsed.get("market_day", 1))
        customer_order = parsed.get("customer_order", {})
        order_time_left = float(parsed.get("order_time_left", 0.0))
        mission_day = int(parsed.get("mission_day", market_day))
        mission_type = str(parsed.get("mission_type", "sales"))
        mission_progress = int(parsed.get("mission_progress", 0))
        mission_completed = bool(parsed.get("mission_completed", false))
        player_xp = int(parsed.get("player_xp", 0))
        player_level = int(parsed.get("player_level", 1))
        fulfilled_orders = int(parsed.get("fulfilled_orders", 0))
        achievement_flags = parsed.get("achievement_flags", {})


func _build_business_office(root: Control) -> void:
    business_panel = PanelContainer.new()
    business_panel.position = Vector2(500, 85)
    business_panel.custom_minimum_size = Vector2(430, 430)
    business_panel.visible = false
    root.add_child(business_panel)
    var box := VBoxContainer.new()
    business_panel.add_child(box)
    var heading := Label.new()
    heading.text = _tr("مكتب إدارة النشاط التجاري", "Business Management Office")
    heading.add_theme_font_size_override("font_size", 22)
    box.add_child(heading)
    var help := Label.new()
    help.text = _tr("من هنا تدير الموردين والعملاء والموظفين.", "Manage suppliers, customers and employees here.")
    box.add_child(help)
    var supplier_btn := Button.new()
    supplier_btn.text = _tr("طلب بضاعة من المورد (+10 من كل منتج)", "Order stock (+10 of each product)")
    supplier_btn.pressed.connect(_place_supplier_order)
    box.add_child(supplier_btn)
    var customer_btn := Button.new()
    customer_btn.text = _tr("استقبال عميل وبيع منتج", "Serve one customer")
    customer_btn.pressed.connect(_serve_customer)
    box.add_child(customer_btn)
    var hire_btn := Button.new()
    hire_btn.text = _tr("تعيين موظف (500)", "Hire employee (500)")
    hire_btn.pressed.connect(_hire_employee)
    box.add_child(hire_btn)
    var payroll_btn := Button.new()
    payroll_btn.text = _tr("صرف رواتب الموظفين (200 لكل موظف)", "Pay salaries (200 each)")
    payroll_btn.pressed.connect(_payroll)
    box.add_child(payroll_btn)
    var report := Label.new()
    report.name = "OfficeReport"
    report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(report)
    var close := Button.new()
    close.text = _tr("إغلاق", "Close")
    close.pressed.connect(func(): business_panel.visible = false)
    box.add_child(close)
    _refresh_office_report()

func _open_business_office() -> void:
    business_panel.visible = true
    _refresh_office_report()

func _refresh_office_report() -> void:
    if not is_instance_valid(business_panel):
        return
    var report := business_panel.find_child("OfficeReport", true, false) as Label
    if report:
        report.text = _tr(
            "موظفو الفرع الحالي: %d | إجمالي الموظفين: %d\nالعملاء المخدومون: %d\nإجمالي الرواتب: %d\nمشتريات الموردين: %d",
            "Active branch employees: %d | Total employees: %d\nCustomers served: %d\nPayroll paid: %d\nSupplier purchases: %d"
        ) % [int(branch_staff.get(active_branch, 0)), staff_count, customers_served, payroll_expense, supplier_spend]

func _place_supplier_order() -> void:
    var total := 0
    for key in stock.keys():
        total += int(costs[key]) * 10
    if coins < total:
        status_text = _tr("الرصيد لا يكفي لطلب المورد.", "Not enough cash for this supplier order.")
    else:
        coins -= total
        supplier_spend += total
        for key in stock.keys():
            stock[key] += 10
            _record_invoice("PURCHASE", key, 10, costs[key], int(costs[key]) * 10)
        status_text = _tr("تم استلام طلب المورد وإضافة 10 وحدات من كل منتج.", "Supplier order received: 10 units added per product.")
    branch_stock[active_branch] = stock.duplicate(true)
    _refresh_ui()
    _refresh_products()
    _refresh_office_report()
    _refresh_finance_report()
    _save_game()

func _serve_customer() -> void:
    var available: Array = []
    for key in stock.keys():
        if int(stock[key]) > 0:
            available.append(key)
    if available.is_empty():
        status_text = _tr("لا يوجد مخزون متاح لخدمة العميل.", "No stock available to serve this customer.")
    else:
        var key: String = available[0]
        var sale_price := _market_sale_price(key)
        stock[key] -= 1
        coins += sale_price
        sales_total += sale_price
        cost_of_goods_sold += int(costs[key])
        branch_cogs[active_branch] = int(branch_cogs.get(active_branch, 0)) + int(costs[key])
        customers_served += 1
        branch_revenue[active_branch] = int(branch_revenue.get(active_branch, 0)) + sale_price
        _apply_competition_effect(key)
        _record_mission_sale(sale_price)
        _record_invoice("SALE", key, 1, sale_price, sale_price)
        status_text = _tr("تمت خدمة عميل وبيع ", "Customer served; sold ") + _product_name(key)
    branch_stock[active_branch] = stock.duplicate(true)
    _refresh_ui()
    _refresh_products()
    _refresh_office_report()
    _refresh_finance_report()
    _refresh_branch_panel()
    _refresh_market_panel()
    _save_game()

func _hire_employee() -> void:
    if coins < 500:
        status_text = _tr("الرصيد لا يكفي لتعيين موظف.", "Not enough cash to hire an employee.")
    else:
        coins -= 500
        staff_count += 1
        branch_staff[active_branch] = int(branch_staff.get(active_branch, 0)) + 1
        status_text = _tr("تم تعيين موظف جديد.", "A new employee was hired.")
    _refresh_ui()
    _refresh_office_report()
    _refresh_branch_panel()
    _save_game()

func _payroll() -> void:
    var active_staff := int(branch_staff.get(active_branch, 0))
    var total := active_staff * 200
    if active_staff == 0:
        status_text = _tr("لا يوجد موظفون لصرف رواتبهم.", "There are no employees to pay.")
    elif coins < total:
        status_text = _tr("الرصيد لا يكفي لصرف الرواتب.", "Not enough cash to pay salaries.")
    else:
        coins -= total
        payroll_expense += total
        branch_payroll[active_branch] = int(branch_payroll.get(active_branch, 0)) + total
        status_text = _tr("تم صرف رواتب الموظفين.", "Employee salaries paid.")
    _refresh_ui()
    _refresh_office_report()
    _refresh_finance_report()
    _save_game()


func _build_finance_panel(root: Control) -> void:
    var finance_btn := Button.new()
    finance_btn.text = _tr("الفواتير والتقارير", "Invoices & Reports")
    finance_btn.position = Vector2(12, 195)
    finance_btn.custom_minimum_size = Vector2(210, 44)
    finance_btn.pressed.connect(_open_finance_panel)
    root.add_child(finance_btn)
    var panel := PanelContainer.new()
    panel.name = "FinancePanel"
    panel.position = Vector2(500, 85)
    panel.custom_minimum_size = Vector2(430, 430)
    panel.visible = false
    root.add_child(panel)
    var box := VBoxContainer.new()
    panel.add_child(box)
    var title := Label.new()
    title.text = _tr("الفواتير والتقارير المالية", "Invoices & Financial Reports")
    title.add_theme_font_size_override("font_size", 21)
    box.add_child(title)
    var purchase_btn := Button.new()
    purchase_btn.text = _tr("إنشاء فاتورة شراء (+5 من كل منتج)", "Create purchase invoice (+5 each product)")
    purchase_btn.pressed.connect(_create_purchase_invoice)
    box.add_child(purchase_btn)
    var sale_btn := Button.new()
    sale_btn.text = _tr("إنشاء فاتورة بيع (أول منتج متاح)", "Create sales invoice (first available product)")
    sale_btn.pressed.connect(_create_sales_invoice)
    box.add_child(sale_btn)
    var report := Label.new()
    report.name = "FinanceReport"
    report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(report)
    var history := Label.new()
    history.name = "InvoiceHistory"
    history.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(history)
    var close := Button.new()
    close.text = _tr("إغلاق", "Close")
    close.pressed.connect(func(): panel.visible = false)
    box.add_child(close)
    _refresh_finance_report()

func _open_finance_panel() -> void:
    var panel := get_node_or_null("CanvasLayer/Control/FinancePanel")
    if panel:
        panel.visible = true
    _refresh_finance_report()

func _record_invoice(kind: String, product: String, quantity: int, unit_price: int, total: int) -> void:
    var invoice := {
        "number": invoice_sequence,
        "type": kind,
        "product": product,
        "quantity": quantity,
        "unit_price": unit_price,
        "total": total,
        "date": Time.get_datetime_string_from_system()
    }
    invoice_history.append(invoice)
    if invoice_history.size() > 30:
        invoice_history.pop_front()
    invoice_sequence += 1
    _refresh_finance_report()

func _create_purchase_invoice() -> void:
    var total := 0
    for key in stock.keys():
        total += int(costs[key]) * 5
    if coins < total:
        status_text = _tr("الرصيد لا يكفي لإصدار فاتورة الشراء.", "Not enough cash for purchase invoice.")
    else:
        coins -= total
        supplier_spend += total
        for key in stock.keys():
            stock[key] += 5
            _record_invoice("PURCHASE", key, 5, costs[key], int(costs[key]) * 5)
        branch_stock[active_branch] = stock.duplicate(true)
        status_text = _tr("تم إصدار فاتورة شراء وإضافة البضاعة للمخزون.", "Purchase invoice created and stock received.")
    _refresh_ui()
    _refresh_products()
    _refresh_office_report()
    _refresh_finance_report()
    _save_game()

func _create_sales_invoice() -> void:
    var chosen := ""
    for key in stock.keys():
        if int(stock[key]) > 0:
            chosen = key
            break
    if chosen == "":
        status_text = _tr("لا يمكن إصدار فاتورة بيع: المخزون فارغ.", "Cannot create sales invoice: stock is empty.")
    else:
        stock[chosen] -= 1
        var sale_price := _market_sale_price(chosen)
        coins += sale_price
        sales_total += sale_price
        cost_of_goods_sold += int(costs[chosen])
        branch_cogs[active_branch] = int(branch_cogs.get(active_branch, 0)) + int(costs[chosen])
        customers_served += 1
        branch_revenue[active_branch] = int(branch_revenue.get(active_branch, 0)) + sale_price
        _apply_competition_effect(chosen)
        _record_mission_sale(sale_price)
        _record_invoice("SALE", chosen, 1, sale_price, sale_price)
        branch_stock[active_branch] = stock.duplicate(true)
        status_text = _tr("تم إصدار فاتورة بيع للمنتج: ", "Sales invoice created for: ") + _product_name(chosen)
    branch_stock[active_branch] = stock.duplicate(true)
    _refresh_ui()
    _refresh_products()
    _refresh_office_report()
    _refresh_finance_report()
    _save_game()

func _refresh_finance_report() -> void:
    var panel := get_node_or_null("CanvasLayer/Control/FinancePanel")
    if not panel:
        return
    var report := panel.find_child("FinanceReport", true, false) as Label
    var history := panel.find_child("InvoiceHistory", true, false) as Label
    if report:
        var profit := sales_total - cost_of_goods_sold - payroll_expense
        var low_items: Array[String] = []
        for key in stock.keys():
            if int(stock[key]) <= 3:
                low_items.append(_product_name(key))
        var low_text := ", ".join(low_items) if not low_items.is_empty() else _tr("لا يوجد", "None")
        report.text = _tr(
            "الرصيد: %d\nالمبيعات: %d\nمشتريات الموردين: %d\nتكلفة البضاعة المباعة: %d\nالرواتب: %d\nالربح التقديري: %d\nتنبيه مخزون منخفض: %s",
            "Cash: %d\nSales: %d\nSupplier purchases: %d\nCost of goods sold: %d\nPayroll: %d\nEstimated profit: %d\nLow stock alert: %s"
        ) % [coins, sales_total, supplier_spend, cost_of_goods_sold, payroll_expense, profit, low_text]
    if history:
        var lines: Array[String] = []
        for invoice in invoice_history.slice(max(0, invoice_history.size() - 5)):
            var kind := _tr("شراء", "BUY") if invoice.get("type", "") == "PURCHASE" else _tr("بيع", "SELL")
            lines.append("#%d %s | %s x%d | %d" % [invoice.get("number", 0), kind, _product_name(str(invoice.get("product", "Water"))), invoice.get("quantity", 0), invoice.get("total", 0)])
        history.text = _tr("آخر الفواتير:\n", "Recent invoices:\n") + ("\n".join(lines) if not lines.is_empty() else _tr("لا توجد فواتير بعد.", "No invoices yet."))


func _build_branch_panel(root: Control) -> void:
    var branches_btn := Button.new()
    branches_btn.text = _tr("الفروع والتوسع", "Branches & Expansion")
    branches_btn.position = Vector2(240, 195)
    branches_btn.custom_minimum_size = Vector2(210, 44)
    branches_btn.pressed.connect(_open_branch_panel)
    root.add_child(branches_btn)
    var panel := PanelContainer.new()
    panel.name = "BranchPanel"
    panel.position = Vector2(500, 85)
    panel.custom_minimum_size = Vector2(430, 430)
    panel.visible = false
    root.add_child(panel)
    var box := VBoxContainer.new()
    panel.add_child(box)
    var title := Label.new()
    title.text = _tr("إدارة الفروع والتوسع", "Branch Management & Expansion")
    title.add_theme_font_size_override("font_size", 21)
    box.add_child(title)
    var description := Label.new()
    description.text = _tr("افتح فروعًا جديدة لزيادة إمبراطوريتك التجارية.", "Unlock new stores to grow your business empire.")
    description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(description)
    var branch_list := VBoxContainer.new()
    branch_list.name = "BranchList"
    box.add_child(branch_list)
    var satisfaction := Label.new()
    satisfaction.name = "SatisfactionLabel"
    box.add_child(satisfaction)
    var close := Button.new()
    close.text = _tr("إغلاق", "Close")
    close.pressed.connect(func(): panel.visible = false)
    box.add_child(close)
    _refresh_branch_panel()

func _open_branch_panel() -> void:
    var panel := get_node_or_null("CanvasLayer/Control/BranchPanel")
    if panel:
        panel.visible = true
    _refresh_branch_panel()

func _refresh_branch_panel() -> void:
    var panel := get_node_or_null("CanvasLayer/Control/BranchPanel")
    if not panel:
        return
    var list := panel.find_child("BranchList", true, false) as VBoxContainer
    var satisfaction := panel.find_child("SatisfactionLabel", true, false) as Label
    if not list:
        return
    for child in list.get_children():
        child.queue_free()
    var branch_names := {
        "Grocery": _tr("البقالة الرئيسية", "Main Grocery"),
        "Cafe": _tr("كافيه", "Cafe"),
        "Restaurant": _tr("مطعم", "Restaurant"),
        "Clothing": _tr("محل ملابس", "Clothing Store"),
        "Electronics": _tr("محل إلكترونيات", "Electronics Store")
    }
    var branch_costs := {"Cafe": 2500, "Restaurant": 5000, "Clothing": 8000, "Electronics": 12000}
    for branch in ["Grocery", "Cafe", "Restaurant", "Clothing", "Electronics"]:
        var row := HBoxContainer.new()
        list.add_child(row)
        var info := Label.new()
        var is_open: bool = unlocked_branches.has(branch)
        var cost := int(branch_costs.get(branch, 0))
        var branch_profit := int(branch_revenue.get(branch, 0)) - int(branch_cogs.get(branch, 0)) - int(branch_payroll.get(branch, 0))
        info.text = "%s | %s: %d | %s: %d" % [branch_names[branch], _tr("الإيراد","Revenue"), int(branch_revenue.get(branch, 0)), _tr("الربح","Profit"), branch_profit]
        info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(info)
        var action := Button.new()
        if is_open:
            action.text = _tr("مفتوح", "Open") if branch == active_branch else _tr("اختيار", "Select")
            action.disabled = branch == active_branch
            action.pressed.connect(_select_branch.bind(branch))
        else:
            action.text = "%s %d" % [_tr("فتح","Unlock"), cost]
            action.pressed.connect(_unlock_branch.bind(branch, cost))
        row.add_child(action)
    if satisfaction:
        satisfaction.text = _tr("رضا العملاء: %d/100", "Customer satisfaction: %d/100") % customer_satisfaction

func _select_branch(branch: String) -> void:
    if not unlocked_branches.has(branch):
        return
    _switch_branch_inventory(branch)
    active_branch = branch
    _refresh_products()
    _refresh_office_report()
    status_text = _tr("تم اختيار الفرع: ", "Active branch: ") + branch
    _refresh_branch_panel()
    _refresh_ui()
    _save_game()

func _unlock_branch(branch: String, cost: int) -> void:
    if unlocked_branches.has(branch):
        return
    if coins < cost:
        status_text = _tr("الرصيد لا يكفي لفتح هذا الفرع.", "Not enough cash to unlock this branch.")
    else:
        coins -= cost
        unlocked_branches.append(branch)
        _check_achievements()
        branch_stock[branch] = _default_stock_for_branch(branch)
        status_text = _tr("تم افتتاح فرع جديد: ", "New branch opened: ") + branch
    _refresh_branch_panel()
    _refresh_office_report()
    _refresh_ui()
    _save_game()


func _default_stock_for_branch(branch: String) -> Dictionary:
    match branch:
        "Grocery":
            return {"Water": 10, "Juice": 8, "Chips": 8, "Milk": 5}
        "Cafe":
            return {"Coffee": 12, "Cake": 8, "Sandwich": 6}
        "Restaurant":
            return {"Sandwich": 12, "Cake": 8, "Juice": 10}
        "Clothing":
            return {"Shirt": 10, "Shoes": 6}
        "Electronics":
            return {"Phone": 3, "Headphones": 8}
    return {}

func _initialize_branch_stocks() -> void:
    if branch_stock.is_empty():
        branch_stock["Grocery"] = stock.duplicate(true)
    for branch in ["Grocery", "Cafe", "Restaurant", "Clothing", "Electronics"]:
        if not branch_stock.has(branch):
            branch_stock[branch] = _default_stock_for_branch(branch)
    if not branch_stock.has(active_branch):
        active_branch = "Grocery"
    stock = branch_stock[active_branch].duplicate(true)

func _switch_branch_inventory(next_branch: String) -> void:
    branch_stock[active_branch] = stock.duplicate(true)
    if not branch_stock.has(next_branch):
        branch_stock[next_branch] = _default_stock_for_branch(next_branch)
    stock = branch_stock[next_branch].duplicate(true)


func _initialize_market() -> void:
    for key in prices.keys():
        if not competitor_prices.has(key):
            competitor_prices[key] = maxi(1, int(prices[key] * randf_range(0.88, 1.12)))
        if not market_demand.has(key):
            market_demand[key] = randi_range(55, 95)


func _initialize_competitors() -> void:
    if competitor_businesses.is_empty():
        competitor_businesses = [
            {"name_ar": "سوبر ماركت النجم", "name_en": "Star Market", "price_factor": 0.96, "cash": 6500, "sales": 0, "reputation": 55, "daily_sales": 0},
            {"name_ar": "متجر المدينة", "name_en": "City Store", "price_factor": 1.02, "cash": 8200, "sales": 0, "reputation": 62, "daily_sales": 0},
            {"name_ar": "أسواق البركة", "name_en": "Baraka Stores", "price_factor": 1.08, "cash": 5100, "sales": 0, "reputation": 48, "daily_sales": 0}
        ]
    _simulate_competitors(false)

func _simulate_competitors(advance: bool = true) -> void:
    if competitor_businesses.is_empty():
        return
    var price_totals := {}
    for key in prices.keys():
        price_totals[key] = 0
    for i in range(competitor_businesses.size()):
        var rival: Dictionary = competitor_businesses[i].duplicate(true)
        if advance:
            rival["price_factor"] = clampf(float(rival.get("price_factor", 1.0)) + randf_range(-0.025, 0.025), 0.85, 1.15)
            var daily_sales := 0
            var daily_revenue := 0
            for key in prices.keys():
                var demand := int(market_demand.get(key, 70))
                var units := randi_range(0, maxi(1, int(round(float(demand) / 28.0))))
                var rival_price := maxi(1, int(round(float(prices[key]) * float(rival["price_factor"]))))
                daily_sales += units
                daily_revenue += units * rival_price
                price_totals[key] += rival_price
            rival["daily_sales"] = daily_sales
            rival["sales"] = int(rival.get("sales", 0)) + daily_sales
            rival["cash"] = int(rival.get("cash", 0)) + daily_revenue - randi_range(80, 220)
            if daily_sales > 0:
                rival["reputation"] = clampi(int(rival.get("reputation", 50)) + randi_range(-1, 2), 0, 100)
            else:
                rival["reputation"] = maxi(0, int(rival.get("reputation", 50)) - 1)
        else:
            for key in prices.keys():
                var rival_price := maxi(1, int(round(float(prices[key]) * float(rival.get("price_factor", 1.0)))))
                price_totals[key] += rival_price
        competitor_businesses[i] = rival
    for key in prices.keys():
        competitor_prices[key] = maxi(1, int(round(float(price_totals[key]) / competitor_businesses.size())))
    _refresh_market_panel()

func _market_sale_price(key: String) -> int:
    var base_price := int(prices.get(key, 1))
    var competitor := int(competitor_prices.get(key, base_price))
    var demand := int(market_demand.get(key, 70))
    var adjusted := base_price
    if competitor > base_price:
        adjusted = int(round(base_price * 1.05))
    elif competitor < base_price:
        adjusted = int(round(base_price * 0.95))
    if demand >= 85:
        adjusted = int(round(adjusted * 1.05))
    elif demand <= 40:
        adjusted = int(round(adjusted * 0.95))
    return maxi(1, adjusted)

func _apply_competition_effect(key: String) -> void:
    var competitor := int(competitor_prices.get(key, prices.get(key, 1)))
    var our_price := _market_sale_price(key)
    if our_price <= competitor:
        customer_satisfaction = mini(100, customer_satisfaction + 2)
    else:
        customer_satisfaction = maxi(0, customer_satisfaction - 1)

func _advance_market_day() -> void:
    market_day += 1
    _refresh_daily_missions()
    for key in prices.keys():
        market_demand[key] = clampi(int(market_demand.get(key, 70)) + randi_range(-12, 12), 20, 100)
    _simulate_competitors()
    status_text = _tr("تحرك المنافسون وتغيرت حركة السوق - اليوم ", "Competitors made their moves - Market day ") + str(market_day)
    _refresh_market_panel()
    _refresh_products()
    _refresh_ui()
    _save_game()

func _build_market_panel(root: Control) -> void:
    var market_btn := Button.new()
    market_btn.text = _tr("السوق والمنافسون", "Market & Competitors")
    market_btn.position = Vector2(12, 250)
    market_btn.custom_minimum_size = Vector2(210, 44)
    market_btn.pressed.connect(_open_market_panel)
    root.add_child(market_btn)
    var panel := PanelContainer.new()
    panel.name = "MarketPanel"
    panel.position = Vector2(500, 85)
    panel.custom_minimum_size = Vector2(430, 430)
    panel.visible = false
    root.add_child(panel)
    var box := VBoxContainer.new()
    panel.add_child(box)
    var title := Label.new()
    title.text = _tr("حالة السوق والمنافسين", "Market & Competitors")
    title.add_theme_font_size_override("font_size", 21)
    box.add_child(title)
    var day_label := Label.new()
    day_label.name = "MarketDay"
    box.add_child(day_label)
    var list := VBoxContainer.new()
    list.name = "MarketList"
    box.add_child(list)
    var refresh := Button.new()
    refresh.text = _tr("تحديث السوق الآن", "Refresh market now")
    refresh.pressed.connect(_advance_market_day)
    box.add_child(refresh)
    var close := Button.new()
    close.text = _tr("إغلاق", "Close")
    close.pressed.connect(func(): panel.visible = false)
    box.add_child(close)
    _refresh_market_panel()

func _open_market_panel() -> void:
    var panel := get_node_or_null("CanvasLayer/Control/MarketPanel")
    if panel:
        panel.visible = true
    _refresh_market_panel()

func _refresh_market_panel() -> void:
    var panel := get_node_or_null("CanvasLayer/Control/MarketPanel")
    if not panel:
        return
    var list := panel.find_child("MarketList", true, false) as VBoxContainer
    var day_label := panel.find_child("MarketDay", true, false) as Label
    if day_label:
        day_label.text = _tr("اليوم التجاري: ", "Market day: ") + str(market_day)
    if not list:
        return
    for child in list.get_children():
        child.queue_free()
    for rival in competitor_businesses:
        var rival_row := Label.new()
        var rival_name := str(rival.get("name_ar", "")) if language == "ar" else str(rival.get("name_en", ""))
        rival_row.text = "%s | %s: %d | %s: %d | %s: %d" % [rival_name, _tr("الرصيد","Cash"), int(rival.get("cash", 0)), _tr("مبيعات إجمالية","Total sales"), int(rival.get("sales", 0)), _tr("السمعة","Reputation"), int(rival.get("reputation", 0))]
        list.add_child(rival_row)
    var divider_label := Label.new()
    divider_label.text = _tr("أسعار المنتجات في السوق:", "Product market prices:")
    list.add_child(divider_label)
    for key in stock.keys():
        var row := Label.new()
        row.text = "%s | %s: %d | %s: %d | %s: %d%%" % [
            _product_name(key),
            _tr("سعرنا","Our price"), _market_sale_price(key),
            _tr("المنافس","Competitor"), int(competitor_prices.get(key, prices.get(key, 0))),
            _tr("الطلب","Demand"), int(market_demand.get(key, 70))
        ]
        list.add_child(row)


func _build_order_panel(root: Control) -> void:
    var order_btn := Button.new()
    order_btn.text = _tr("طلبات العملاء", "Customer Orders")
    order_btn.position = Vector2(240, 250)
    order_btn.custom_minimum_size = Vector2(210, 44)
    order_btn.pressed.connect(_open_order_panel)
    root.add_child(order_btn)
    var panel := PanelContainer.new()
    panel.name = "OrderPanel"
    panel.position = Vector2(500, 85)
    panel.custom_minimum_size = Vector2(430, 430)
    panel.visible = false
    root.add_child(panel)
    var box := VBoxContainer.new()
    panel.add_child(box)
    var title := Label.new()
    title.text = _tr("طلبات العملاء والعقود", "Customer Orders & Contracts")
    title.add_theme_font_size_override("font_size", 21)
    box.add_child(title)
    var info := Label.new()
    info.name = "OrderInfo"
    info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(info)
    var generate := Button.new()
    generate.text = _tr("استقبال طلب جديد", "Receive a new order")
    generate.pressed.connect(_generate_customer_order)
    box.add_child(generate)
    var fulfill := Button.new()
    fulfill.text = _tr("تجهيز وتسليم الطلب", "Prepare and deliver order")
    fulfill.pressed.connect(_fulfill_customer_order)
    box.add_child(fulfill)
    var close := Button.new()
    close.text = _tr("إغلاق", "Close")
    close.pressed.connect(func(): panel.visible = false)
    box.add_child(close)
    _refresh_order_panel()

func _open_order_panel() -> void:
    var panel := get_node_or_null("CanvasLayer/Control/OrderPanel")
    if panel:
        panel.visible = true
    _refresh_order_panel()

func _generate_customer_order() -> void:
    if not customer_order.is_empty():
        status_text = _tr("لديك طلب قائم بالفعل. سلّمه أولًا.", "You already have an active order. Fulfill it first.")
        _refresh_ui()
        return
    var products: Array = stock.keys()
    if products.is_empty():
        status_text = _tr("لا توجد منتجات في هذا الفرع.", "No products are available in this branch.")
        _refresh_ui()
        return
    var product: String = str(products[randi_range(0, products.size() - 1)])
    var quantity := randi_range(2, 4)
    var reward := int(round(_market_sale_price(product) * quantity * 1.2))
    customer_order = {"product": product, "quantity": quantity, "reward": reward, "branch": active_branch}
    order_time_left = 120.0
    status_text = _tr("استلمت طلب عميل جديد!", "A new customer order has arrived!")
    _refresh_order_panel()
    _refresh_ui()
    _save_game()

func _fulfill_customer_order() -> void:
    if customer_order.is_empty():
        status_text = _tr("لا يوجد طلب نشط لتسليمه.", "There is no active order to deliver.")
    elif str(customer_order.get("branch", "")) != active_branch:
        status_text = _tr("انتقل إلى الفرع الذي استلم الطلب منه.", "Switch to the branch that received this order.")
    else:
        var product := str(customer_order.get("product", ""))
        var quantity := int(customer_order.get("quantity", 0))
        if int(stock.get(product, 0)) < quantity:
            status_text = _tr("المخزون لا يكفي لتنفيذ الطلب.", "Not enough stock to fulfill this order.")
        else:
            stock[product] -= quantity
            var reward := int(customer_order.get("reward", 0))
            coins += reward
            sales_total += reward
            branch_revenue[active_branch] = int(branch_revenue.get(active_branch, 0)) + reward
            cost_of_goods_sold += int(costs.get(product, 0)) * quantity
            branch_cogs[active_branch] = int(branch_cogs.get(active_branch, 0)) + int(costs.get(product, 0)) * quantity
            customers_served += 1
            customer_satisfaction = mini(100, customer_satisfaction + 5)
            fulfilled_orders += 1
            _record_mission_order(reward)
            _check_achievements()
            for i in range(quantity):
                _record_invoice("SALE", product, 1, int(round(float(reward) / quantity)), int(round(float(reward) / quantity)))
            customer_order.clear()
            order_time_left = 0.0
            status_text = _tr("تم تسليم الطلب بنجاح واستلام المكافأة!", "Order delivered successfully; reward received!")
    branch_stock[active_branch] = stock.duplicate(true)
    _refresh_order_panel()
    _refresh_products()
    _refresh_ui()
    _refresh_finance_report()
    _refresh_branch_panel()
    _save_game()

func _refresh_order_panel() -> void:
    var panel := get_node_or_null("CanvasLayer/Control/OrderPanel")
    if not panel:
        return
    var info := panel.find_child("OrderInfo", true, false) as Label
    if not info:
        return
    if customer_order.is_empty():
        info.text = _tr("لا يوجد طلب حالي. استقبلي طلبًا جديدًا لتحصلي على مكافأة إضافية.", "No active order. Receive a new order for an extra reward.")
    else:
        var product := str(customer_order.get("product", ""))
        var quantity := int(customer_order.get("quantity", 0))
        var reward := int(customer_order.get("reward", 0))
        var seconds := int(ceil(order_time_left))
        info.text = _tr(
            "الفرع: %s\\nالمنتج: %s\\nالكمية المطلوبة: %d\\nالمكافأة: %d\\nالوقت المتبقي: %d ثانية",
            "Branch: %s\\nProduct: %s\\nQuantity: %d\\nReward: %d\\nTime left: %d sec"
        ) % [str(customer_order.get("branch", "")), _product_name(product), quantity, reward, seconds]


func _refresh_daily_missions() -> void:
    if mission_day == market_day and mission_type != "":
        return
    mission_day = market_day
    mission_progress = 0
    mission_completed = false
    var missions := ["sales", "customers", "orders"]
    mission_type = missions[(market_day - 1) % missions.size()]
    _refresh_missions_panel()

func _mission_target() -> int:
    match mission_type:
        "sales":
            return 5
        "customers":
            return 3
        "orders":
            return 1
    return 1

func _mission_description() -> String:
    match mission_type:
        "sales":
            return _tr("بيعي 5 منتجات اليوم", "Sell 5 products today")
        "customers":
            return _tr("اخدمي 3 عملاء اليوم", "Serve 3 customers today")
        "orders":
            return _tr("نفذي طلب عميل واحد اليوم", "Fulfill 1 customer order today")
    return ""

func _record_mission_sale(amount: int) -> void:
    if not mission_completed and mission_type in ["sales", "customers"]:
        mission_progress += 1
    _check_daily_mission()
    _check_achievements()

func _record_mission_order(amount: int) -> void:
    if not mission_completed and mission_type == "orders":
        mission_progress += 1
    _check_daily_mission()
    _check_achievements()

func _check_daily_mission() -> void:
    if mission_completed or mission_progress < _mission_target():
        _refresh_missions_panel()
        return
    mission_completed = true
    coins += 300
    player_xp += 50
    status_text = _tr("اكتملت المهمة اليومية! +300 رصيد و+50 خبرة.", "Daily mission completed! +300 cash and +50 XP.")
    _apply_level_progress()
    _refresh_ui()
    _refresh_missions_panel()
    _save_game()

func _apply_level_progress() -> void:
    while player_xp >= player_level * 100:
        player_xp -= player_level * 100
        player_level += 1
        status_text = _tr("ترقية! وصلت للمستوى ", "Level up! You reached level ") + str(player_level)

func _check_achievements() -> void:
    var checks := {
        "first_sale": sales_total > 0,
        "customers_10": customers_served >= 10,
        "first_order": fulfilled_orders >= 1,
        "branches_3": unlocked_branches.size() >= 3,
        "orders_5": fulfilled_orders >= 5
    }
    var rewards := {"first_sale": 100, "customers_10": 250, "first_order": 200, "branches_3": 500, "orders_5": 500}
    for key in checks.keys():
        if bool(checks[key]) and not bool(achievement_flags.get(key, false)):
            achievement_flags[key] = true
            coins += int(rewards[key])
            player_xp += 25
    _apply_level_progress()
    _refresh_missions_panel()

func _build_missions_panel(root: Control) -> void:
    var panel := PanelContainer.new()
    panel.name = "MissionsPanel"
    panel.position = Vector2(500, 85)
    panel.custom_minimum_size = Vector2(430, 430)
    panel.visible = false
    root.add_child(panel)
    var box := VBoxContainer.new()
    panel.add_child(box)
    var title := Label.new()
    title.text = _tr("المهام والإنجازات", "Missions & Achievements")
    title.add_theme_font_size_override("font_size", 21)
    box.add_child(title)
    var info := Label.new()
    info.name = "MissionInfo"
    info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(info)
    var achievements := Label.new()
    achievements.name = "AchievementInfo"
    achievements.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(achievements)
    var close := Button.new()
    close.text = _tr("إغلاق", "Close")
    close.pressed.connect(func(): panel.visible = false)
    box.add_child(close)
    _refresh_missions_panel()

func _open_missions_panel() -> void:
    var panel := get_node_or_null("CanvasLayer/Control/MissionsPanel")
    if panel:
        panel.visible = true
    _refresh_missions_panel()

func _refresh_missions_panel() -> void:
    var panel := get_node_or_null("CanvasLayer/Control/MissionsPanel")
    if not panel:
        return
    var info := panel.find_child("MissionInfo", true, false) as Label
    var achievements := panel.find_child("AchievementInfo", true, false) as Label
    if info:
        var state := _tr("مكتملة", "Completed") if mission_completed else "%d / %d" % [mission_progress, _mission_target()]
        info.text = _tr("اليوم %d\nالمهمة: %s\nالتقدم: %s\nالمكافأة: 300 رصيد + 50 XP\nالمستوى: %d | الخبرة: %d/%d",
            "Day %d\nMission: %s\nProgress: %s\nReward: 300 cash + 50 XP\nLevel: %d | XP: %d/%d") % [market_day, _mission_description(), state, player_level, player_xp, player_level * 100]
    if achievements:
        var names := {"first_sale": _tr("أول عملية بيع", "First Sale"), "customers_10": _tr("خدمة 10 عملاء", "Serve 10 Customers"), "first_order": _tr("أول طلب مكتمل", "First Order Fulfilled"), "branches_3": _tr("امتلاك 3 فروع", "Own 3 Branches"), "orders_5": _tr("إكمال 5 طلبات", "Fulfill 5 Orders")}
        var lines := [_tr("الإنجازات:", "Achievements:")]
        for key in names.keys():
            var mark := "✓ " if bool(achievement_flags.get(key, false)) else "○ "
            lines.append(mark + str(names[key]))
        achievements.text = "\n".join(lines)
