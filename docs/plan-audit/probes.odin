package main

// Independent public-API probes for the plan audit. Invoked from the project root.
import lg "../../lisbongui"
import "core:fmt"
import "core:mem"
import "core:os"
import "core:strings"
import "core:time"

key :: proc(k: lg.Key, mods: lg.Modifiers = {}) -> lg.Input_State {
	input := lg.Input_State {
		mods = mods,
	}
	input.hit[k] = true
	return input
}

click :: proc(x, y: f32) -> lg.Input_State {
	return {mouse = {x, y}, pressed = {.Left}, released = {.Left}}
}

selection :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	for mode in 0 ..< 5 {
		b := lg.text_buffer_make("São")
		lg.text_select(&b, 0, 0)
		lg.set_focus(c, lg.get_id(c, "Name"))
		for input in ([]lg.Input_State{key(.A, {lg.Primary_Mod}), key(.RIGHT), {count = 1, text = {0 = '!'}}}) {
			lg.begin_frame(c, input)
			switch mode {
			case 0:
				lg.text_input(c, "Name", &b)
			case 1:
				lg.password_input(c, "Name", &b)
			case 2:
				lg.search_input(c, "Name", &b)
			case 3:
				lg.text_area(c, "Name", &b)
			case 4:
				lg.code_editor(c, "Name", &b)
			}
			lg.end_frame(c)
		}
		names := [5]string{"text_input", "password_input", "search_input", "text_area", "code_editor"}
		assert(lg.text_buffer_string(&b) == "São!")
		fmt.printf("selection %s, expected São!, got %s\n", names[mode], lg.text_buffer_string(&b))
		lg.text_buffer_destroy(&b)
	}
}

file_filter :: proc(path: string) {
	c := lg.init_null()
	defer lg.destroy(c)
	browser := lg.file_browser_make(path, .Open_File)
	defer lg.file_browser_destroy(&browser)
	assert(browser.error == nil)
	for i in 0 ..< 3 {
		input: lg.Input_State
		if i == 0 { input = click(140, 142) }
		if i == 2 { input = click(580, 390) }
		lg.begin_frame(c, input)
		chosen := lg.file_browser(c, "Files", &browser, {i == 0 ? ".txt" : ".csv"}, {rect = {0, 0, 650, 420}})
		lg.end_frame(c)
		assert(len(browser.filtered) == 1)
		assert(
			!chosen && browser.result == "" && lg.text_buffer_string(&browser.filename) == (i == 0 ? "a.txt" : ""),
		)
		fmt.printf(
			"filter frame %d, displayed name %s, row %s, chosen %v, result ends in b.csv %v\n",
			i,
			lg.text_buffer_string(&browser.filename),
			browser.entries[browser.filtered[0]].name,
			chosen,
			strings.has_suffix(browser.result, "b.csv"),
		)
	}
}

tree :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	items := []lg.Tree_Item{{"A", -1, false, .File}, {"B", -1, false, .File}, {"C", -1, false, .File}}
	chosen := 1
	lg.set_focus(c, lg.get_id(c, "Tree"))
	for i in 0 ..< 2 {
		input: lg.Input_State
		if i == 1 { input = key(.DOWN) }
		lg.begin_frame(c, input)
		lg.tree_view(c, "Tree", items, &chosen)
		lg.end_frame(c)
	}
	assert(chosen == 2)
	fmt.printf("tree initially B then Down, expected C, got %s\n", items[chosen].title)
}

spin :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	x := i32(1)
	for _ in 0 ..< 2 {
		lg.begin_frame(c, click(185, 15), 0.12)
		lg.spinbox_i32(c, "Count", &x, 0, 20, {rect = {0, 0, 200, 34}})
		lg.end_frame(c)
	}
	assert(x == 3 && !lg.get_state(c, lg.get_id(c, "Count")).open)
	fmt.printf("two plus clicks, expected 3, got %d, typing %v\n", x, lg.get_state(c, lg.get_id(c, "Count")).open)
	large := i32(16_777_216)
	for i in 0 ..< 3 {
		lg.set_focus(c, lg.get_id(c, "Large"))
		lg.begin_frame(c, key(.RIGHT))
		switch i {
		case 0:
			lg.slider_i32(c, "Large", &large, 0, 20_000_000)
		case 1:
			lg.drag_i32(c, "Large", &large, 0, 20_000_000)
		case 2:
			lg.spinbox_i32(c, "Large", &large, 0, 20_000_000)
		}
		lg.end_frame(c)
		assert(large == 16_777_217)
		fmt.printf("integer control %d, expected 16777217, got %d\n", i, large)
		large = 16_777_216
	}
}

record_key :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	binding: lg.Keybind
	for i in 0 ..< 2 {
		lg.begin_frame(c, i == 0 ? click(8, 15) : key(.TAB, {.Ctrl}))
		lg.keybind_recorder(c, "Shortcut", &binding)
		lg.button(c, "After")
		lg.end_frame(c)
	}
	assert(binding.key == .TAB && binding.mods == {.Ctrl} && c.focus_id == lg.get_id(c, "Shortcut"))
	fmt.printf("Ctrl Tab shortcut, got %v, focus left recorder %v\n", binding, c.focus_id == lg.get_id(c, "After"))
}

layers :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	open := true
	for i in 0 ..< 3 {
		lg.begin_frame(c, i == 2 ? key(.ENTER) : lg.Input_State{})
		if lg.begin_modal_dialog(c, "Question", &open) {
			lg.label(c, "Review this")
			lg.end_modal_dialog(c)
		}
		lg.end_frame(c)
	}
	assert(!open)
	fmt.printf("default modal dismissal, expected false, got %v\n", open)
}

labels :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	lg.begin_frame(c)
	lg.begin_column(c, "Test", {rect = {0, 0, 220, 200}})
	lg.label(c, "First\nSecond")
	r := lg.last_item_rect(c)
	lg.label(c, "Following")
	lg.end_column(c)
	lg.end_frame(c)
	cmd := c.commands[0]
	assert(cmd.rect.y + cmd.rect.h <= r.y + r.h && r.y + r.h <= c.commands[1].rect.y)
	fmt.printf(
		"multiline allocation bottom %.1f, text command bottom %.1f, next text top %.1f\n",
		r.y + r.h,
		cmd.rect.y + cmd.rect.h,
		c.commands[1].rect.y,
	)
	lg.begin_frame(c)
	lg.heading(c, "Two lines", .H1, {width = lg.px(62), wrap = true})
	r = lg.last_item_rect(c)
	lg.label(c, "Next")
	lg.end_frame(c)
	assert(r.h > 35 && c.commands[len(c.commands) - 1].rect.y >= r.y + r.h)
	fmt.printf(
		"wrapped heading bottom %.1f, last heading line top %.1f, next label top %.1f\n",
		r.y + r.h,
		c.commands[len(c.commands) - 2].rect.y,
		c.commands[len(c.commands) - 1].rect.y,
	)
}

dialogs :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	outer, inner := true, true
	for i in 0 ..< 3 {
		input: lg.Input_State
		if i == 2 { input = key(.ESCAPE) }
		lg.begin_frame(c, input)
		if lg.begin_modal_dialog(c, "Parent", &outer) {
			if lg.begin_modal_dialog(c, "Child", &inner) { lg.end_modal_dialog(c) }
			lg.end_modal_dialog(c)
		}
		lg.end_frame(c)
	}
	assert(outer && !inner)
	fmt.printf("nested Escape expected parent true child false, got %v %v\n", outer, inner)
}

keyboard_access :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	lg.begin_frame(c)
	lg.toast_push(c, "Saved", "Test")
	lg.end_frame(c)
	assert(len(c.focus_order) > 0)
	fmt.printf("toast focus targets %d, accessible nodes %d\n", len(c.focus_order), len(c.access.nodes))
	lg.begin_frame(c)
	lg.button(c, "Disable me")
	lg.end_frame(c)
	lg.access_request(c, lg.get_id(c, "Disable me"), .Activate)
	lg.begin_frame(c)
	pressed := lg.button(c, "Disable me", {disabled = true})
	lg.end_frame(c)
	assert(!pressed)
	fmt.printf("disabled action executed %v\n", pressed)
}

main :: proc() {
	selection()
	tree()
	spin()
	record_key()
	labels()
	layers()
	dialogs()
	keyboard_access()
	ordered_grid()
	chips()
	thumbs()
	range_access()
	calendar()
	two_menus()
	streaming()
	contrast()
	calendar_pointer(false)
	calendar_pointer(true)
	shortcut_after_idle()
	filter_keyboard()
	clip_target()
	spin_mouse()
	editor_chord()
	palette()
	window_press()
	metric()
	tree_row_cost()
	if len(os.args) > 1 {
		file_filter(os.args[1])
	} else {
		fmt.println("File filter check skipped. Supply a fixture directory.")
	}
	time_clicks()
	motion_feedback()
}

ordered_grid :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	cols := []lg.Table_Column{{"Index", 240, false}}
	order := lg.Table_Sort{0, .Descending}
	current := 1
	lg.set_focus(c, lg.get_id(c, "Grid"))
	for i in 0 ..< 2 {
		input: lg.Input_State
		if i == 1 { input = key(.DOWN) }
		lg.begin_frame(c, input)
		lg.data_table(c, "Grid", 4, cols, &current, nil, {
			sort = &order,
			compare = proc(a, b, col: int, data: rawptr) -> int { return a - b },
		})
		lg.end_frame(c)
	}
	assert(current == 0)
	fmt.printf("rows 3, 2, 1, 0 starting on 1, Down expected 0, got %d\n", current)
}

chips :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	flags := [3]bool{}
	lg.begin_frame(c)
	lg.chip_group(c, "Filters", flags[:], {"First", "Second", "Third"}, {width = lg.px(100)})
	lg.button(c, "After")
	lg.end_frame(c)
	assert(len(c.access.nodes) == 4)
	for i in 1 ..< 4 {
		previous := c.access.nodes[i - 1].bounds
		assert(c.access.nodes[i].bounds.y >= previous.y + previous.h)
	}
	for n in c.access.nodes { fmt.printf("chip flow %s at y %.0f to %.0f\n", n.name, n.bounds.y, n.bounds.y + n.bounds.h) }
}

thumbs :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	low, high := f32(0), f32(0)
	for i in 0 ..< 3 {
		input := lg.Input_State {
			mouse = {8, 36},
			pressed = {.Left},
			down = {.Left},
		}
		if i == 1 {input = {
				mouse = {146, 36},
				down = {.Left},
				delta = {138, 0},
			}}
		if i == 2 {input = {
				mouse = {146, 36},
				released = {.Left},
			}}
		lg.begin_frame(c, input)
		lg.range_slider(c, "Range", &low, &high, 0, 1, {rect = {0, 0, 200, 48}})
		lg.end_frame(c)
	}
	assert(low == 0 && abs(high - 0.75) < 0.001)
	fmt.printf("drag overlapped range thumbs from minimum to 75 percent, got %.2f and %.2f\n", low, high)
}

range_access :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	lo, hi := f32(0.2), f32(0.6)
	for i in 0 ..< 2 {
		lg.begin_frame(c)
		lg.range_slider(c, "Range", &lo, &hi, 0, 1)
		lg.end_frame(c)
		if i == 0 { assert(lg.access_request(c, lg.get_id(c, "Range"), .Set_Value, 0.5)) }
	}
	assert(lo == 0.5 && hi == 0.6)
	fmt.printf("accessible range request lower 0.5 upper 0.6, got %.2f and %.2f\n", lo, hi)
}

calendar :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	v := lg.Date{2026, 1, 1}
	for i in 0 ..< 3 {
		input := click(20, 18)
		if i == 1 { input = key(.RIGHT) }
		if i == 2 { input = key(.ENTER) }
		lg.begin_frame(c, input)
		lg.date_picker(c, "Date", &v)
		lg.end_frame(c)
		state := lg.get_state(c, lg.get_id(c, "Date"))
		assert(state.open == (i < 2) && v.day == (i == 0 ? 1 : 2))
		focused := lg.access_node(c, c.focus_id)
		fmt.printf(
			"date frame %d, value %v, display year %d, open %v, focus %s\n",
			i,
			v,
			state.anchor,
			state.open,
			focused != nil ? focused.name : "none",
		)
	}
}

two_menus :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	for i in 0 ..< 3 {
		input := lg.Input_State{}
		if i == 0 { input = click(25, 15) }
		if i == 1 { input.mouse = {20, 60} }
		if i == 2 { input = key(.ENTER) }
		lg.begin_frame(c, input)
		first, second := false, false
		lg.begin_menu_bar(c)
		if lg.begin_menu(c, "File") {
			if lg.begin_menu(c, "Recent") {
				first = lg.menu_item(c, "Project")
				lg.end_menu(c)
			}
			second = lg.menu_item(c, "Print")
			lg.end_menu(c)
		}
		lg.end_menu_bar(c)
		lg.end_frame(c)
		assert(first == (i == 2) && !second)
		fmt.printf("submenu frame %d, open regions %d, Project %v Print %v\n", i, len(c.regions), first, second)
	}
}

streaming :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	for i in 0 ..< 2 {
		lg.begin_frame(c, click(360, 12))
		lg.begin_row(c, "Space", {rect = {0, 0, 400, 40}, align_main = .Space_Between})
		lg.button(c, "A", {width = lg.px(100)})
		fired := lg.button(c, "B", {width = lg.px(60)})
		hit := lg.last_item_rect(c)
		lg.end_row(c)
		lg.end_frame(c)
		assert(fired && hit.x == 340 && c.access.nodes[1].bounds.x == hit.x)
		fmt.printf(
			"layout frame %d, B hit x %.0f, final x %.0f, clicked %v\n",
			i,
			hit.x,
			c.access.nodes[1].bounds.x,
			fired,
		)
	}
}

contrast :: proc() {
	for mode in lg.Theme_Mode {
		t := lg.lisbon_theme(mode)
		assert(
			lg.contrast(t.text_primary, t.bg_surface) >= 7 &&
			lg.contrast(t.text_secondary, t.bg_surface) >= 4.5 &&
			lg.contrast(t.on_accent, t.accent) >= 4.5,
		)
		fmt.printf(
			"%v primary %.2f secondary %.2f on accent %.2f accent on selected %.2f warning on surface %.2f success on surface %.2f\n",
			mode,
			lg.contrast(t.text_primary, t.bg_surface),
			lg.contrast(t.text_secondary, t.bg_surface),
			lg.contrast(t.on_accent, t.accent),
			lg.contrast(t.accent, t.accent_subtle),
			lg.contrast(t.warning, t.bg_surface),
			lg.contrast(t.success, t.bg_surface),
		)
	}
}

calendar_pointer :: proc(inline_grid: bool) {
	c := lg.init_null()
	defer lg.destroy(c)
	v := lg.Date{2026, 1, 1}
	p: lg.Vec2
	for i in 0 ..< 4 {
		input: lg.Input_State
		if !inline_grid && i == 0 { input = click(25, 15) }
		if i == 2 {input = {
				mouse = p,
				pressed = {.Left},
				down = {.Left},
			}}
		if i == 3 {input = {
				mouse = p,
				released = {.Left},
			}}
		lg.begin_frame(c, input)
		lg.date_picker(c, "Date", &v, {inline_picker = inline_grid})
		lg.end_frame(c)
		if i == 1 {
			for n in lg.access_nodes(c) {
				if n.name == "2026-01-15" {
					assert(n.layer == (inline_grid ? lg.Layer.Base : lg.Layer.Popup) && .Inert not_in n.states)
					p = lg.center(n.bounds)
					fmt.printf(
						"calendar inline %v, day 15 in layer %v, inert %v\n",
						inline_grid,
						n.layer,
						.Inert in n.states,
					)
				}
			}
			assert(p.y > 0)
		}
	}
	assert(v.day == 15)
	fmt.printf("calendar inline %v, click day 15, got day %d\n", inline_grid, v.day)
}

filter_keyboard :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	i := 0
	for trigger in ([]lg.Input_State{click(10, 10), key(.DOWN), key(.ENTER)}) {
		lg.begin_frame(c, trigger)
		lg.dropdown(c, "Unit", &i, {"One", "Two"})
		lg.end_frame(c)
	}
	assert(i == 1)
	fmt.printf("dropdown click Down Enter expected 1, got %d\n", i)
}

clip_target :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	lg.begin_frame(c)
	lg.begin_scroll_area(c, "Only labels", {height = lg.px(72)})
	for i in 1 ..= 15 { lg.label_fmt(c, "Item %d", i) }
	lg.end_scroll_area(c)
	lg.end_frame(c)
	assert(len(c.focus_order) > 0)
	fmt.printf("scrolling plain labels, focus targets %d\n", len(c.focus_order))
	for k in ([]lg.Key{.F7, .DOWN, .DOWN, .DOWN, .DOWN, .DOWN, .DOWN}) {
		lg.begin_frame(c, key(k))
		lg.begin_scroll_area(c, "Only labels", {height = lg.px(72)})
		for i in 1 ..= 15 { lg.label_fmt(c, "Item %d", i) }
		lg.end_scroll_area(c)
		lg.end_frame(c)
	}
	assert(
		c.access.nodes[c.access.read_index].name == "Item 7" &&
		.Offscreen not_in c.access.nodes[c.access.read_index].states &&
		lg.get_state(c, lg.get_id(c, "Only labels")).offset.y > 0,
	)
	fmt.printf(
		"F7 reading %s, offscreen %v, offset %.1f\n",
		c.access.nodes[c.access.read_index].name,
		.Offscreen in c.access.nodes[c.access.read_index].states,
		lg.get_state(c, lg.get_id(c, "Only labels")).offset.y,
	)
}

shortcut_after_idle :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	binding: lg.Keybind
	for i in 0 ..< 3 {
		input: lg.Input_State
		if i == 0 { input = click(12, 10) }
		if i == 2 { input = key(.TAB, {.Ctrl}) }
		lg.begin_frame(c, input)
		lg.keybind_recorder(c, "Shortcut", &binding)
		lg.button(c, "After")
		lg.end_frame(c)
	}
	assert(binding.key == .TAB && binding.mods == {.Ctrl})
	fmt.printf("Ctrl Tab after idle frame, got %v\n", binding)
}

spin_mouse :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	n := i32(1)
	for i in 0 ..< 4 {
		input := lg.Input_State {
			mouse = {185, 15},
		}
		if i % 2 == 0 { input.down = {.Left}; input.pressed = {.Left} } else { input.released = {.Left} }
		lg.begin_frame(c, input, 0.06)
		lg.spinbox_i32(c, "Count", &n, 0, 20, {rect = {0, 0, 200, 34}})
		lg.end_frame(c)
	}
	assert(n == 3 && !lg.get_state(c, lg.get_id(c, "Count")).open)
	fmt.printf(
		"two plus clicks on separate frames, expected 3, got %d, typing %v\n",
		n,
		lg.get_state(c, lg.get_id(c, "Count")).open,
	)
}

editor_chord :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	lg.set_focus(c, lg.get_id(c, "Code"))
	b := lg.text_buffer_make("fmt.pr")
	defer lg.text_buffer_destroy(&b)
	for i in 0 ..< 2 {
		lg.begin_frame(c, i == 0 ? key(.SPACE, {lg.Primary_Mod}) : key(.ENTER))
		lg.code_editor(c, "Code", &b)
		lg.end_frame(c)
	}
	assert(lg.text_buffer_string(&b) == "fmt.println")
	fmt.printf("completion fmt.pr, expected fmt.println, got %s\n", lg.text_buffer_string(&b))
}

palette :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	calls := 0
	open := true
	for i in 0 ..< 3 {
		input: lg.Input_State
		if i == 1 { input = key(.TAB) }
		if i == 2 { input = key(.ENTER) }
		lg.begin_frame(c, input)
		executed := lg.command_palette(
			c,
			&open,
			{{title = "First command", run = proc(ptr: rawptr) { (^int)(ptr)^ += 1 }, data = &calls}},
		)
		lg.end_frame(c)
		assert(executed == -1 && calls == 0 && open == (i < 2))
		if !open { assert(c.focus_id == 0) }
		focused := lg.access_node(c, c.focus_id)
		fmt.printf(
			"palette frame %d, focus %s, open %v, executed index %d, callback count %d\n",
			i,
			focused != nil ? focused.name : "None",
			open,
			executed,
			calls,
		)
	}
}

window_press :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	for i in 0 ..< 2 {
		input: lg.Input_State
		if i == 1 { input = click(90, 95) }
		lg.begin_frame(c, input)
		behind := lg.button(c, "Behind", {rect = {60, 70, 200, 70}})
		front := false
		if lg.begin_window(c, "Top", {rect = {40, 40, 300, 200}}) {
			front = lg.button(c, "Front", {rect = {60, 88, 200, 52}})
			lg.end_window(c)
		}
		lg.end_frame(c)
		assert(i == 0 || (front && !behind))
		if i == 1 { fmt.printf("window click, front %v, behind %v\n", front, behind) }
	}
}

metric :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	for k in 0 ..< 2 {
		lg.begin_frame(c)
		lg.set_theme_mode(c, lg.Theme_Mode(k))
		lg.label(c, "Warning", {variant = .Warning})
		lg.label(c, "Success", {variant = .Success})
		lg.end_frame(c)
		count := 0
		for d in c.commands {
			if d.kind != .Text { continue }
			ratio := lg.contrast(d.color, c.theme.bg_surface)
			assert(ratio >= 4.5)
			fmt.printf("%v %s label on surface %.2f\n", c.theme.mode, d.text, ratio)
			count += 1
		}
		assert(count == 2)
		lg.begin_frame(c)
		index := 0
		collapsed := false
		lg.sidebar(c, "Side", {0, 0, 220, 500}, &collapsed, &index, {{"Chosen", .Star, ""}})
		lg.end_frame(c)
		found := false
		for d in c.commands {
			if d.kind == .Text && d.text == "Chosen" {
				ratio := lg.contrast(d.color, c.theme.accent_subtle)
				assert(ratio >= 4.5)
				fmt.printf("%v selected sidebar text %.2f\n", c.theme.mode, ratio)
				found = true
			}
		}
		assert(found)
	}
}

tree_row_cost :: proc() {
	tracking: mem.Tracking_Allocator
	mem.tracking_allocator_init(&tracking, context.allocator)
	defer mem.tracking_allocator_destroy(&tracking)
	defer { assert(len(tracking.allocation_map) == 0 && len(tracking.bad_free_array) == 0) }
	items := make([]lg.Tree_Item, 1_000_000)
	defer delete(items)
	for &item in items {item = {
			title = "Row",
			parent = -1,
		}}
	context.allocator = mem.tracking_allocator(&tracking)
	c := lg.init_null()
	defer lg.destroy(c)
	selected := -1
	for mode in 0 ..< 4 {
		warmup := mode == 3 ? 350 : 5
		begin := time.tick_now()
		start := tracking.total_allocation_count
		for i in 0 ..< warmup + 100 {
			if i == warmup { begin = time.tick_now(); start = tracking.total_allocation_count }
			lg.begin_frame(c)
			if mode == 0 {
				id := lg.hash_id("scroll", lg.get_id(c, "List"))
				lg.get_state(c, id).offset.y = f32(i) * 260_000
				lg.list_view(c, "List", 1_000_000, &selected, nil, {rect = {0, 0, 640, 750}})
			} else {
				id := lg.get_id(c, "Tree")
				lg.get_state(c, id).offset.y = mode == 1 ? 0 : mode == 2 ? f32(i) * 260_000 : f32(i) * 60_000
				lg.tree_view(c, "Tree", items, &selected, {rect = {0, 0, 640, 750}})
			}
			lg.end_frame(c)
		}
		elapsed := time.duration_milliseconds(time.tick_since(begin)) / 100
		delta := tracking.total_allocation_count - start
		assert(delta == 0)
		names := [4]string{"moving list", "stationary tree", "moving tree", "moving tree after 350 warmups"}
		fmt.printf(
			"one million rows, %s: %.4f ms/frame, %d tracked allocations in 100 frames\n",
			names[mode],
			elapsed,
			delta,
		)
	}
}

time_clicks :: proc() {
	c := lg.init_null()
	defer lg.destroy(c)
	v := lg.Clock_Time{1, 15, 0}
	for i in 0 ..< 4 {
		input := lg.Input_State {
			mouse = {104, 16},
		}
		if i % 2 == 0 { input.down = {.Left}; input.pressed = {.Left} } else { input.released = {.Left} }
		lg.begin_frame(c, input, 0.06)
		lg.time_picker(c, "Time", &v, {rect = {0, 0, 360, 34}})
		lg.end_frame(c)
	}
	assert(v.hour == 3)
	fmt.printf("two hour increments starting at 1, expected 3, got %d\n", v.hour)
}

motion_feedback :: proc() {
	for mode in 0 ..< 3 {
		c := lg.init_null()
		defer lg.destroy(c)
		before: string
		defer delete(before)
		enabled := false
		selected := 0
		for i in 0 ..< 3 {
			input := lg.Input_State {
				mouse = {200, 100},
			}
			if i >= 1 { input.mouse = {6, 6} }
			if i == 2 { input.pressed = {.Left}; input.down = {.Left} }
			lg.begin_frame(c, input)
			switch mode {
			case 0:
				lg.switch_toggle(c, "Switch", &enabled)
			case 1:
				lg.radio_button(c, "Radio", &selected, 1)
			case 2:
				lg.checkbox(c, "Check", &enabled)
			}
			lg.end_frame(c)
			now := fmt.aprintf("%v", lg.recording(c))
			if i == 0 { before = now; continue }
			assert(c.last.hovered && c.last.held == (i == 2) && before != now)
			names := [3]string{"Switch", "Radio", "Checkbox"}
			fmt.printf(
				"%s hover %v held %v, draw commands changed from idle %v\n",
				names[mode],
				c.last.hovered,
				c.last.held,
				now != before,
			)
			delete(now)
		}
	}
}
