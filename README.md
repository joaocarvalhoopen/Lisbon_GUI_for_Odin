# Lisbon GUI for Odin
A fast immediate mode GUI for Odin with many features and widgets.

## Description
LisbonGUI is an immediate-mode GUI library for Odin. Declare controls inside a Raylib loop and pass pointers to your application’s values. The context remembers interaction state such as focus, animation, scroll positions and window geometry. Use the same controls with the recording backend to test without a display.

[First window](#first-window) · [Images and drawing](#images-and-drawing) · [Examples](#module-examples) · [API reference](reference_manual.md) · [Architecture](HOW_IT_ALL_WORKS.md) · [Accessibility](ACCESSIBILITY.md) · [Test record](VERIFICATION.md)

## Some screen shoots

![./image_001.png](./image_001.png) <br>

![./image_002.png](./image_002.png) <br>

![./image_003.png](./image_003.png) <br>


## Run the studio

From the repository root, use a recent [Odin toolchain with Raylib](#toolchain), GNU Make and Bash.

```sh
make run
```

This builds and launches `build/examples_demo`. Without Make, use `./scripts/run_demo.sh` or, with a matching Odin and Raylib installation, `odin run examples/demo`. To exercise the studio without opening a window, run `make headless`.

![Lisbon Light dashboard with the Audience chart, traffic sources and appearance inspector](docs/dashboard-light.png)

The studio opens at a nominal 1440 × 940 logical pixels, adjusted for the monitor. It uses sample data. The file browser returns a path, and the demo keeps edits in memory. **Snapshot** displays a notification. It does not write a project file.

| Studio page | Try it |
| --- | --- |
| Dashboard | Choose Week, Month or Year, switch Audience between lines and bars, then toggle a series in its legend. [See the dark theme](docs/dashboard-dark.png). |
| [Plot gallery](#explore-the-plot-gallery) | Compare four charts at a time or expand one. |
| Controls | Try a range slider, edit a numeric value directly, and filter a dropdown. [See the scrolling panel](docs/scrolling.png). |
| [Text & code](#odin-editor) | Edit the sample Odin source and accept a completion. |
| Data | Sort the 100,000-row table, drag a column divider or navigate the million-row list. |
| [Node & curve](docs/node-lab.png) | Add a node, wire matching pins and change the interpolation mode. |
| Overlays | Open a dialog or drawer, drag a tab to reorder it and try the file browser. |
| Theme & stats | Compare text roles and drag a swatch onto the accent preview. |
| [Image & canvas](#images-and-drawing) | Select a landscape, inspect pixels, edit a path or draw a freehand sketch. |

Press **Ctrl+K** on Linux or Windows, or **Command+K** on macOS, to search commands. Use **View → Inspector** for the dockable appearance and performance panel. Its UI time, command count and arena use come from the preceding frame. Frame rate is the inverse of the frame interval. **F8** opens a separate [state inspector](ACCESSIBILITY.md#state-inspector) for individual controls.

Drag a panel title or dock tab to rearrange windows. Use **View → Floating notes** to open an editor you can dock. When space is tight the studio may start with a compact navigation rail or a closed inspector. Use the menu icon to expand the rail.

## First window

Copy the entire `lisbongui/` package into your application directory. Keep both fragment shaders, `api_words.txt` and the [fonts directory and license](lisbongui/fonts/README.md) with the Odin sources. Include the [MIT license](LICENSE) from the repository root when distributing LisbonGUI. No separate library build is needed.

```text
my_app/
  main.odin
  lisbongui/
    *.odin
    box.frag
    text.frag
    api_words.txt
    fonts/
```

Save this as `my_app/main.odin` and run `odin run .` inside `my_app`. Adjust the import if you keep the package elsewhere.

```odin
package main
import lg "lisbongui"
import rl "vendor:raylib"

main :: proc() {
    rl.SetConfigFlags({.WINDOW_RESIZABLE, .WINDOW_HIGHDPI, .MSAA_4X_HINT})
    rl.InitWindow(880, 520, "LisbonGUI")
    if !rl.IsWindowReady() {return}
    defer rl.CloseWindow()
    rl.SetExitKey(.KEY_NULL)
    rl.SetTargetFPS(60)
    c := lg.init_raylib({theme = .Dark})
    defer lg.destroy(c)
    level := f32(0.65)
    enabled := true
    for !rl.WindowShouldClose() {
        lg.begin_frame(c)
        if lg.begin_panel(c, "Audio") {
            defer lg.end_panel(c)
            lg.heading(c, "Audio settings", .H1)
            lg.switch_toggle(c, "Enabled", &enabled)
            lg.slider_f32(c, "Level", &level, 0, 1, {disabled = !enabled})
            if lg.button(c, "Change theme") {lg.toggle_theme(c)}
        }
        rl.BeginDrawing()
        rl.ClearBackground(lg.to_raylib_color(c.theme.bg_canvas))
        lg.end_frame_and_render(c)
        rl.EndDrawing()
    }
}
```

Raylib normally treats Escape as an exit key. The call to `SetExitKey` lets the editor and dialogs handle Escape. Use one context per UI. Destroy GPU resources before closing the Raylib window. Put each conditional container's matching `defer` inside its successful branch. Use `lg.end_frame` for recording and `lg.end_frame_and_render` for presentation. Call one of them per frame.

### Test a control without a window

This complete program injects a click, checks the returned action and inspects the recorded commands. It uses the same directory layout as the graphical example.

```odin
package main
import lg "lisbongui"

main :: proc() {
    c := lg.init_null({width = 640, height = 360, reduced_motion = true})
    defer lg.destroy(c)
    lg.begin_frame(c, {mouse = {20, 15}, pressed = {.Left}, released = {.Left}})
    clicked := lg.button(c, "Apply")
    lg.end_frame(c)
    assert(clicked && len(lg.recording(c)) > 0)
}
```

Read the recording and accessibility snapshot before the next `begin_frame`. Copy any data you need to keep. For drag, focus and popup behavior, submit several frames using the same context and stable widget names. The [test harness](tests/test_harness.odin) shows how to inject input and track allocations.

## Sizing and interaction

### Change only the font size

Open **F1 → Font size** in any example, or use **Font size** in the studio’s appearance inspector. Choose **75% to 300%**, or use **Ctrl+Alt** with **+**, **−** or **0** to enlarge, shrink or reset text. Use **Command+Option** on macOS. This changes every text role, including editor code, captions and headings. Controls can grow to fit the text. Images, icons and the pointer coordinate system keep their scale.

To start with 50% larger text and ordinary interface geometry on any monitor, run

```sh
make run LISBONGUI_SCALE=1 LISBONGUI_FONT_SCALE=1.5
```

Set `LISBONGUI_FONT_SCALE` in your shell to reuse the setting across examples. The default is `1`. The two scales multiply, so setting only the font preference keeps the examples' automatic interface zoom.

In an application, pass `font_scale = 1.5` to any initializer or call `lg.set_font_scale(c, 1.5)` before building the frame. Use [the scaled metrics](reference_manual.md#font_size) in custom controls. Allow enough space for fixed rectangles and explicit row heights. Use wrapping, fitted containers and scroll areas where the available size can change.

[Studio at 150% font size](docs/font-scale.png) · [Typography example](examples/modules/03_typography_and_fonts)

### Display size and 4K monitors

All 36 examples choose a starting zoom from the current monitor when they open. On an unscaled 3840 × 2160 display, they start at **200%**. Body text renders at 28 pixels, [editor text](docs/editor-4k.png) at 26 and captions at 22. The window and controls grow with the text. A 2560 × 1440 desktop starts at 125% and a 1920 × 1080 desktop at 100%. The examples account for scaling already provided by the framebuffer.

Use **F1 → Interface zoom** or **Ctrl** with **+** and **−** to adjust the current window. On macOS use **Command**. To set a starting zoom for every example launched from the same terminal, run `export LISBONGUI_SCALE=2`. Values from `1` to `3` are supported, including fractions such as `1.75`. Run `unset LISBONGUI_SCALE` to restore automatic sizing. For one launch, use `make run LISBONGUI_SCALE=2`.

### Choose the scale for your application

| Setting | Range | Effect |
| --- | --- | --- |
| `font_scale` or `lg.set_font_scale` | 0.75–3 | Changes glyph sizes, spacing, text measurement and natural control heights. |
| `ui_scale` or `lg.set_ui_scale` | 1–3 | Magnifies the whole interface and adjusts the logical viewport and pointer mapping at frame start. |
| `dpi_scale` or `lg.set_dpi_scale` | 1–4, or 0 for automatic | Overrides the renderer’s DPI estimate for font atlases and shader antialiasing. |

The examples read the two environment variables at startup. Library users pass preferences explicitly. With the default body size of 14, a font multiplier of 1.5 produces 21 logical pixels. With interface zoom 2 the renderer receives 42 window pixels before any framebuffer scaling. [See all eight roles and their defaults](lisbongui/fonts/README.md#roles-and-sizes).

### Scrolling and clipping

Scroll with the wheel, use Shift+wheel in a horizontal area, or move the pointer to the scrollbar edge and drag the thumb. A stationary pointer lets the bar disappear after about 1.3 seconds. A vertical scrollbar uses its own 12-pixel gutter when the panel is wide enough. A full-width button stays clear of it even when the bar is visible.

For custom placement, calculate widths from `lg.remaining_rect(c)` **inside** the scroll area. A fixed rectangle sized against the outer panel can extend past the content clip. See the [scroll area API](reference_manual.md#19-scroll-areas-and-virtual-ranges) for explicit content sizes and first-frame measurement.

### Accessibility and inspection

Press **F1** for access settings, **F2** for high contrast, **F3** for reduced motion and **F4** for local narration. **F6** moves focus out of the editor. **F7** reviews the interface in reading order. **F8** opens the state inspector and lets you focus, activate or adjust controls. Use the primary modifier with plus, minus or zero for zoom. Keyboard paths are available for docking, drag-and-drop, curve editing and node wiring.

The [accessibility guide](ACCESSIBILITY.md) covers screen-reader adapters, interaction settings, shortcuts and application integration. [View settings](docs/accessibility.png) · [High contrast](docs/high-contrast.png) · [Inspect controls](docs/inspector.png)

### Odin editor

Open **Text & code** in the showcase or run `odin run examples/widgets/08_text_area_and_code_editor`. In a code line outside quotes and comments, type `fmt.pr`, press **Ctrl+Space** or choose **Complete**. The popup and highlighted row persist across redraws. Navigate with Up and Down. Tab or Enter inserts a suggestion, Escape closes the list and the primary modifier plus Z undoes the insertion. The editor uses Odin’s tokenizer, local identifiers, keywords, imported package aliases and optional application-provided snippets. Type `lg.` followed by a prefix to narrow the public API list. The local provider returns up to 128 matches and displays up to seven at once. The [editor guide](HOW_IT_ALL_WORKS.md#completion-and-tokenization) describes how to extend it.

![Odin completion menu in the code editor](docs/completion.png)

## Explore the plot gallery

Choose **Plot gallery** in the sidebar, search for it with **Ctrl+K** or **Cmd+K**, or launch `make run EXAMPLE=widgets/21_charts_and_plots`. Select the expand icon on any card to inspect one chart. Select the grid icon to return to the comparison. The gallery remembers which series you hid. On the dashboard, change the period or switch Audience between lines and bars. The inspector previews the theme, accent, corner radius and font size.

| Family | Examples |
| --- | --- |
| Trends | Smooth line, step, range band, sparklines |
| Bars | Grouped, stacked, horizontal, lollipop |
| [Patterns](docs/plot-gallery.png) | Scatter, bubble, heatmap, histogram |
| [Shares](docs/plot-shares.png) | Donut, pie, radar, area |
| [Markets](docs/plot-markets.png) | Candlestick, open-high-low-close, waterfall, box and whisker |

![Scatter, bubble, heatmap and histogram in the studio](docs/plot-gallery.png)

See the [plotting API](reference_manual.md#32-plots-and-charts) for inputs, return values and usage examples. The [gallery source](examples/workbench/plots.odin) shows how to combine interactive plots with responsive cards.

For a chart that remembers its legend toggles, keep the series in application storage across frames. The data slices must also stay valid.

```odin
// Before the frame loop
visits := []f32{18, 35, 27, 42}
series := []lg.Series{{title = "Visits", values = visits}}

// Inside the frame, between begin_frame and end_frame
i := lg.plot_line(c, "Traffic", series, {
    labels = {"Mon", "Tue", "Wed", "Thu"},
    area = true,
    smooth = true,
})
if i >= 0 {lg.label_fmt(c, "Visits %.0f", visits[i])}
```

A plot returns the highlighted input index, or `-1` when nothing is highlighted. Use Tab to focus the chart and arrows to inspect data. The [keyboard guide](ACCESSIBILITY.md#widget-specific-operation) covers heatmaps, horizontal bars and legends.

## Images and drawing

Open **Image & canvas** from the studio sidebar, search for it in the command palette or run the standalone example.

```sh
make run EXAMPLE=widgets/25_image_and_canvas
```

![Image view with two selectable landscape thumbnails and an editable seven-point path](docs/image-canvas.png)

1. Select **Sunset** or **Moonlight** using the thumbnails. Move over the panorama to read the original pixel coordinates. Click a pixel to add its position to the path.
2. In **Points**, click to add a marker, drag to move it and right-click to remove it. Escape cancels a drag. A hand identifies a marker and a move cursor follows it during a drag.
3. Switch to [**Sketch**](docs/sketch.png) to draw independent strokes. Try the eight pointer shapes in the dropdown and toggle **Grid**. The trash button clears the active drawing. The reset button restores the sample path.
4. With keyboard focus on the point canvas, use Page Up or Page Down to select a point, arrows to move it, Enter to add and Delete to remove. [More keyboard controls](ACCESSIBILITY.md#work-with-images-and-points)

| In your program | API |
| --- | --- |
| Display an application-owned texture | [image](reference_manual.md#image) |
| Use a thumbnail as an action | [image_button](reference_manual.md#image_button) |
| Read or select pixels in a fitted or cropped texture | [image_view](reference_manual.md#image_view) |
| Edit a path that survives resizing | [canvas](reference_manual.md#canvas) |
| Build a drawing tool with local mouse input and clipping | [begin_canvas](reference_manual.md#begin_canvas) and [end_canvas](reference_manual.md#end_canvas) |

Keep the texture and drawing data alive between frames. The [example program](examples/widgets/25_image_and_canvas/main.odin) shows setup and cleanup. The [shared implementation](examples/workbench/image_canvas.odin) generates the two images at startup, handles the tools and replays strokes each frame. Like the rest of the studio, the example keeps your work in memory for the session.

## Build and test

### Toolchain

- The verified toolchain is Odin `dev-2026-12` with its bundled Raylib 6.2 and rlgl bindings. The macOS accessibility adapter uses `vendor:darwin/AppKit` and `core:sys/darwin/ObjectiveC` from that distribution. No additional Odin package is required.
- On Linux use the libraries shipped with the matching Odin distribution. A desktop build also needs the system linker, X11 development files and an OpenGL driver. Debian-family package names include `libx11-dev`, `libgl1-mesa-dev`, `libxrandr-dev`, `libxi-dev`, `libxcursor-dev` and `libxinerama-dev`. A Raylib build targeting X11 can run through XWayland. Native Wayland support depends on the selected Raylib build.
- On Linux, Make and the scripts use the Odin installation on `PATH` when its Raylib library is available. If the library is missing, they look for a compiler with bundled Raylib in `~/odin/Odin`, `~/Odin` and `~/odin`, in that order. For direct commands in Bash, run `source scripts/odin_env.sh` from the repository root first. To choose a specific installation, run `make ODIN="$HOME/odin/Odin/odin"`. If you set `ODIN_ROOT`, keep it paired with the same compiler.
- On Windows use the Odin distribution and its Windows SDK toolchain. On macOS install the command-line developer tools. The cross-target script checks the examples and generates studio object files for Windows, macOS and Linux. Runtime tests here were on Linux x86-64.
- The SDF programs target GLSL 330. Disable them with `no_shaders = true`. The renderer selects native primitives and raster text if a program is unavailable. Five [embedded font subsets](lisbongui/fonts/README.md) cover regular, medium, semibold, bold and monospace roles. The loader can also use them to supply missing symbols in a system font. Set `no_system_fonts = true` to force those fonts or `bitmap_only = true` to use the Raylib bitmap face.

### Using Make

With GNU Make and Bash installed, run `make` from the repository root to build `build/examples_demo`. Use `make run` to launch it or `make headless` to exercise the same studio without a display. Run `make help` for the target list.

```sh
make list-examples
make run EXAMPLE=widgets/08_text_area_and_code_editor
make headless EXAMPLE=modules/01_minimal_app
make release ODIN_FLAGS=-define:EMBEDDED=true
make test
make verify
```

| Target | Purpose |
| --- | --- |
| `build`, `debug`, `release` | Compile the selected example. Debug and optimized executables have separate `-debug` and `-release` suffixes. |
| `examples`, `build-examples` | Build all 36 applications. The first target also runs each application headlessly. |
| `check`, `test`, `test-debug`, `asan` | Vet the package and studio, run optimized tests, run unoptimized tests or check with AddressSanitizer. |
| `bench`, `render`, `audit`, `cross` | Run benchmarks, Linux EGL pixel tests, regression probes or checks for five compilation targets. |
| `docs`, `update-index` | Verify documentation and introductory programs, or regenerate the editor's tracked completion index after changing exports. |
| `verify`, `verify-all` | Run tests, audit, documentation checks and all examples. The full run adds AddressSanitizer, Linux EGL and cross-target checks. |
| `clean` | Remove known outputs under the selected build directory. Unrelated files are preserved. |

`EXAMPLE` defaults to `demo`. Set `BUILD_DIR` to change the output directory, `ODIN` to select the compiler, and `ODIN_FLAGS` for application builds. For a single test, try `make test TEST_FLAGS=-define:ODIN_TEST_NAMES=tests.widget_catalog`. For software rendering on Linux, use `make render LIBGL_ALWAYS_SOFTWARE=1`.

### Troubleshooting

| Symptom | What to check |
| --- | --- |
| Raylib is missing or Odin reports errors inside `base` or `core` | Clear any stale `ODIN_ROOT` override. Run `source scripts/odin_env.sh` in Bash, then check `odin version` and `odin root`. |
| The application cannot open a display | Use `make headless` to check the application logic. A graphical run needs a working desktop and OpenGL driver. |
| A fixed row clips larger text | Use natural heights or measure with `lg.text_line_height` and leave padding. Use fitted wrapping groups in a scroll area. |
| Focus jumps when a label changes | Keep the ID stable with a suffix such as `"Items 12###count"`. Use unique IDs for repeated controls. |
| The API or completion check fails after an export changes | Update the matching entry and source line in [the reference](reference_manual.md), run `make update-index`, then `make docs`. |
| The Linux render test cannot initialize EGL | The test needs a surfaceless EGL driver. Try `make render LIBGL_ALWAYS_SOFTWARE=1` on a host with Mesa. The ordinary headless suite does not initialize EGL. |

## Verification

Run `make verify` for the standard checks. On Linux, `make verify-all LIBGL_ALWAYS_SOFTWARE=1` adds AddressSanitizer, offscreen OpenGL and cross-target checks. See the [verification record](VERIFICATION.md) for measured results and remaining desktop checks.

| Command | What it exercises |
| --- | --- |
| `odin test tests -vet` | Synthetic mouse, keyboard, clipboard, memory and command-list tests with no window |
| `./scripts/run_tests.sh` | Package vetting, optional GLSL syntax checks and optimized tests with time budgets |
| `./scripts/run_render_tests.sh` | Linux offscreen OpenGL pixel checks and synchronized viewport timing with EGL |
| `./scripts/check_targets.sh` | Check all 36 examples and generate studio objects for five compilation targets |
| `./scripts/run_benchmarks.sh` | Five warmup frames and 100 measured frames per workload, plus a longer tree run |
| `./scripts/build_all_examples.sh` | All 36 graphical builds followed by headless runs. Binaries go in `build/` |
| `./scripts/run_demo.sh -define:HEADLESS=true` | Five passes over the nine showcase pages with allocation tracking |
| `./docs/plan-audit/run.sh` | Independent assertion checks for the original regressions, file identity, contrast and moving views |
| `./scripts/check_reference.sh` | Match exported declarations and completion names, then compile both introductory programs |
| `./scripts/check_no_latex.sh` | Plain-text formula checks in the project guides, test record, API reference and plan |

The CPU benchmark lays out 1,000 visible controls, verifies their focus and draw counts and asserts an average below 0.5 ms. A mixed workload combines 1,000 checkboxes, sliders, toggles, buttons and numeric fields with a code editor and data table under the same budget. Moving million-row tables, lists and trees have a 120 Hz CPU budget. The tree runs again after 350 warmup frames, beyond the default lifetime of unused state. All workloads require zero additional tracked heap allocations after warmup. These tests measure UI construction and recording. GPU execution, display synchronization, initial font creation, sorting a new data set, text edits and directory I/O have separate costs. The optional Linux render test needs the host EGL runtime and an OpenGL driver with a surfaceless platform. It checks shader and fallback pixels and waits for each rendered frame to complete.

## Module examples

Use the directory name with `make run EXAMPLE=modules/03_typography_and_fonts` or substitute `make headless` for a display-free run. `make list-examples` lists the studio, ten modules and 25 widget groups.

| Module | What to inspect |
| --- | --- |
| [`01_minimal_app`](examples/modules/01_minimal_app/main.odin) | Window setup, frame order and cleanup |
| [`02_layout_engine`](examples/modules/02_layout_engine/main.odin) | Measured tracks, grid, wrapping and stack layout |
| [`03_typography_and_fonts`](examples/modules/03_typography_and_fonts/main.odin) | Role selection, wrapping, ellipsis and effective size |
| [`04_themes_light_dark`](examples/modules/04_themes_light_dark/main.odin) | Theme switching, scoped accent and radius |
| [`05_animations_and_springs`](examples/modules/05_animations_and_springs/main.odin) | Exponential smoothing and damped springs |
| [`06_scroll_and_virtualization`](examples/modules/06_scroll_and_virtualization/main.odin) | Virtual rows and two-axis scrolling |
| [`07_drag_and_drop`](examples/modules/07_drag_and_drop/main.odin) | Typed payloads and drop targets |
| [`08_windows_and_docking`](examples/modules/08_windows_and_docking/main.odin) | Dock splits, tab groups and floating windows |
| [`09_custom_widget_and_draw_list`](examples/modules/09_custom_widget_and_draw_list/main.odin) | A custom meter and clipped drawing commands |
| [`10_keyboard_navigation_and_focus`](examples/modules/10_keyboard_navigation_and_focus/main.odin) | Focus order, traversal and a modal focus trap |

### Control checklist

Each group links to a standalone application. Run any directory with `odin run` or use the compiled example in `build/`.

- [x] [Display](examples/widgets/01_display_widgets) — labels, headings, styled spans and links, badges, tags, dividers, icons, images and avatars
- [x] [Feedback](examples/widgets/02_progress_and_loading) — spinner, skeleton, progress bar and radial gauge
- [x] [Actions](examples/widgets/03_buttons_and_toggles) — buttons, icon buttons, toggles, segmented controls and switches
- [x] [Selection](examples/widgets/04_checkbox_radio_chips) — binary and tri-state checkboxes, radio buttons, radio groups and wrapping chips
- [x] [Continuous values](examples/widgets/05_sliders_and_knobs) — floating-point, integer, range and vertical sliders, rotary knobs
- [x] [Numeric editors](examples/widgets/06_numeric_inputs) — scrubbing, spinboxes, two-, three- and four-component inputs
- [x] [Single-line text](examples/widgets/07_text_inputs) — text, password and search inputs
- [x] [Editors](examples/widgets/08_text_area_and_code_editor) — text area, code editor, token highlighting, code completion, syntax callback and line numbers
- [x] [Choices](examples/widgets/09_dropdown_and_multiselect) — dropdown, searchable combo and multi-select
- [x] [Color](examples/widgets/10_color_picker) — inline picker, color button, RGB, HSV, alpha, hex and presets
- [x] [Time and keys](examples/widgets/11_date_time_and_keybind) — date, time and shortcut recorder
- [x] [Surfaces](examples/widgets/12_panels_and_accordions) — panels, cards, collapsing headers and accordions
- [x] [Navigation](examples/widgets/13_tabs_and_navigation) — tabs, breadcrumbs, pagination and stepper
- [x] [Panes](examples/widgets/14_splitters_and_sidebar) — splitter and collapsible sidebar
- [x] [Scrolling](examples/modules/06_scroll_and_virtualization) and [window management](examples/modules/08_windows_and_docking) — scroll areas, floating windows and binary dock trees
- [x] [Menus](examples/widgets/15_menus_and_context_menu) — menu bar, nested menus, items and context menus
- [x] [Overlays](examples/widgets/16_modals_drawers_popovers) — modal, confirmation, drawer, popover and tooltip
- [x] [Commands](examples/widgets/17_toasts_and_command_palette) — toast manager and fuzzy palette
- [x] [Hierarchy](examples/widgets/18_list_and_tree_view) — virtual lists and expandable trees
- [x] [Tables](examples/widgets/19_data_table) — sortable, resizable data grid with custom cells
- [x] [Properties](examples/widgets/20_property_inspector) — categorized property inspector
- [x] [Charts](examples/widgets/21_charts_and_plots) — 20 examples, including XY plots, distributions, market charts and part-to-whole comparisons
- [x] [Curves](examples/widgets/22_curve_editor) — cubic Bezier and Catmull-Rom interpolation
- [x] [Graph](examples/widgets/23_node_graph) — pan, zoom, typed pins, wiring and marquee selection
- [x] [Files](examples/widgets/24_file_browser) — open, save-path and folder selection
- [x] [Image & canvas](examples/widgets/25_image_and_canvas) — image buttons, pixel inspection, draggable points, sketch strokes and pointer shapes

## Plotting and rendering compatibility

Custom platforms that switch on all cursor kinds should handle `Cursor_Kind.Crosshair`. Accessibility adapters should map `Access_Role.Canvas` to a drawing area or group. Images and canvases use existing draw commands. The existing plot calls retain their signatures. Prefer named fields when initializing `Chart_Opts` and `Draw_Cmd`, which have new fields. Custom renderers need to handle `Draw_Kind.Sector` for pie and donut charts. The [sector reference](reference_manual.md#draw_sector) explains the command representation. Lisbon Light and Lisbon Dark use revised color, shadow and corner tokens. An application can supply its own theme to preserve specific brand colors.

## Updating from 0.2

Accessible numeric ranges and values use `f64` to preserve every `i32` step. Existing `access_request` calls still accept an `f32`. Use `access_set_value` for full precision. If you construct option structs by position, switch to named fields when adding the new `Data_Opts.row_key` callback. Use it when rows can change identity without changing index.

## Package guide

The [engineering companion](plan_odin_gui.md) tracks the original requirements and subsequent changes. The [plan audit](docs/plan-audit/README.md) links each numbered group to its implementation and tests.

| Area | Entry points and implementation |
| --- | --- |
| Frame and ownership | [Lifecycle](lisbongui/lisbongui.odin), [state and memory](lisbongui/memory.odin), [IDs](lisbongui/id_stack.odin) |
| Accessibility | [Semantics and actions](lisbongui/accessibility.odin), [settings](lisbongui/access_settings.odin), [desktop adapters](ACCESSIBILITY.md#desktop-adapters) |
| Input | [Snapshots](lisbongui/input.odin), [focus and layers](lisbongui/focus.odin), [platform conventions](lisbongui/platform.odin) |
| Styling | [Semantic tokens](lisbongui/theme.odin), [motion](lisbongui/animation.odin), [fonts](lisbongui/font.odin), [vector icons](lisbongui/icons.odin) |
| Placement | [Flow and track layouts](lisbongui/layout.odin), [scrolling](lisbongui/scroll.odin), [docking](lisbongui/docking.odin) |
| Drawing | [Commands](lisbongui/draw_list.odin), [Raylib](lisbongui/backend_raylib.odin), [recording backend](lisbongui/backend_null.odin) |
| Interaction | [Text buffer](lisbongui/text_buffer.odin), [drag and drop](lisbongui/drag_drop.odin), [windows](lisbongui/window_manager.odin) |
| Charts | [Series and axes](lisbongui/widget_charts.odin), [points and matrices](lisbongui/chart_points.odin), [circular plots](lisbongui/chart_polar.odin), [ranges and market plots](lisbongui/chart_ranges.odin) |
| Images and drawing | [Passive images](lisbongui/widget_display.odin), [image controls](lisbongui/widget_image.odin), [canvas](lisbongui/widget_canvas.odin) |
| Editing and completion | [Editor](lisbongui/widget_text.odin), [tokenization and suggestions](lisbongui/completion.odin), [completion index](lisbongui/api_words.txt) |

### Design boundaries

The layout engine offers explicit tracks and a measurement callback for first-frame geometry, plus a streaming mode for content-dependent containers. Text cursor positions count UTF-8 bytes at rune boundaries. Complex script shaping, grapheme-aware editing and IME composition are outside this renderer. The state store evicts inactive entries after 300 frames by default. Keep durable project data in application-owned structures. A dockspace has 63 usable tree slots and 32 tabs per leaf. Drag payloads hold up to 256 bytes. See the [architecture guide](HOW_IT_ALL_WORKS.md) for sizing, lifetime and performance details.

## License

LisbonGUI is released under the [MIT License](LICENSE).

The bundled fonts remain under the [SIL Open Font License 1.1](lisbongui/fonts/OFL.txt).

## Have fun
Best regards, <br>
Joao Carvalho
