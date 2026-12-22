# LisbonGUI 0.3.0 plan audit

**22 December 2026** · The package implements all 70 numbered control groups. The current suite passes 167 application tests and one Linux adapter test. The tests cover the original catalog plus later changes to text size, navigation, editing, scrollbars, plots, interactive images, canvases and assistive actions.

[Find a control](#control-by-control-review) · [Recent regression cases](#interaction-and-scrolling) · [Remaining work](#remaining-differences-and-verification-limits) · [Reproduce the checks](#reproducing-the-checks)

[Original engineering plan](../../lisbongui_master_engineering_execution_plan.md) · [Companion and runnable sample](../../plan_odin_gui.md) · [Measured results and platform limits](../../VERIFICATION.md) · [Original output](before-0.2.txt) · [Current output](results.txt)

## Follow-up review

The [original brief](../../lisbongui_master_engineering_execution_plan.md) preserves the initial acceptance criteria. The [implementation companion](../../plan_odin_gui.md) follows the same numbering and records current symbols, defaults and verification commands. The first follow-up started from a baseline of 96 application tests. All of them passed before the additional failures below were reproduced.

| Requirement | Reproduced problem | Result after the fix |
| --- | --- | --- |
| 4.1, 4.3 and 29–30 | A long edit could outlive the snapshot used by Escape. The state store evicted the untouched original value, so cancelling could replace the field with an empty string. | The snapshot stays live while the field has focus. A test types into São, waits beyond the configured lifetime and verifies Escape restores São. |
| 4.3 and 53 | Arrow navigation counted dividers and disabled items. Right could fail to open the highlighted submenu and the parent could process a child's arrows. | The keyboard counts enabled actions and routes movement to the open submenu. A regression test selects a nested action past both a separator and an unavailable command. |
| 4.7 and 21 | A fitted group in a streaming column could reserve the previous height after the font size or wrapping changed. Subsequent controls could overlap it. | The column advances to the actual bottom of the fitted child on close. A test changes font size four times and checks the next button on every frame. |
| 6 and 22 | Showing a stepped slider could round a valid value before the user edited it. This affected fractional scale preferences. | An idle slider preserves the model. Opening settings at 130% keeps the value. |
| 4.7 and 62 | Trees used a literal 30 for drawing, hit testing, virtualization and page navigation even with a custom row height. | All four calculations use the same height. A 56-pixel row test exercises pointer and Page Down selection. |
| 65–66 and 9 | Histogram visibility was stored in a temporary series. The dashboard's Tasks chart also recreated its visibility each frame. | Histogram visibility belongs to the context. The dashboard retains the Audience series flags when switching between lines and bars. The Tasks chart has a fixed visible series. A test hides the histogram, waits a frame and restores it. |
| 69 | Pointer selection could change the node model while the graph returned false. | Selecting a node, clearing the selection and changing a marquee report changes. The test checks selection and deselection separately. |

[Interaction regressions](../../tests/test_plan_followup.odin) · [Scaling regressions](../../tests/test_font_scale.odin) · [OpenGL assertions](../../tests/render/main_linux.odin)

The additional request for independent text sizing is covered by **F1 → Font size**, the [context API](../../reference_manual.md#set_font_scale) and the [example launch options](../../README.md#change-only-the-font-size). A rendering review found overlapping studio actions and clipped dashboard badges at larger sizes. The studio now wraps action groups and adjusts card heights and columns. [View the dashboard at 150% text and 100% zoom](../font-scale.png).

## Follow-up control fixes

The [control regression suite](../../tests/test_control_regressions.odin) adds 17 cases. All 17 failed against the previous source tree and passed after the fixes. These tests are separate from the earlier interaction cases below.

| Area | Verified result |
| --- | --- |
| Images and dragging | Native-size pixel selection maps exact boundaries correctly. Disabling a pressed control or scrollbar cancels its capture. A graph cannot complete an abandoned wire after switching pages. A pointer release in the curve editor preserves the selected point or handle. |
| Editing | Escape restores the original value after a length limit change or an assistive edit. Outdenting preserves the caret. Reversing the selection leaves the indentation of the replacement newline unchanged. |
| Field actions | Accessible labels stay with the text field. Decorative icons and read-only search fields expose no clear action. Enter on a reveal or clear button restores field focus and does not commit a filtered choice. |
| Selection and navigation | Repeated labels have independent targets. Table rows and headers agree on the new sort order immediately. Page keys retain focus as the visible page numbers change. The period toggle retains focus. Disabled color and calendar popups stay closed when re-enabled. |

## Interaction and scrolling

The [17 interaction cases](../../tests/test_interaction_regressions.odin) failed on the package before the fixes and passed afterward. The table also includes the redraw and scrollbar cases covered by their own tests.

| Area | Behavior checked | Evidence |
| --- | --- | --- |
| Editing and history | Undo restores the original caret after a rune or word deletion and preserves the prefix after accepting a completion. Empty copy, cut and rejected paste leave existing data intact. | [Text buffer](../../lisbongui/text_buffer.odin) and [input handling](../../lisbongui/widget_text.odin) |
| Indentation and horizontal scroll | Indenting a block excludes a following unselected line and preserves the selection direction. A length limit cannot cut off the end of the source. Horizontal offsets clamp when the text shrinks. | [Editor regression cases](../../tests/test_interaction_regressions.odin) |
| Completion across redraws | Holding the modifier after Ctrl+Space keeps the candidates visible. An immediate Tab accepts. Switching away from an editor removes its popup hit region. | [Completion tests](../../tests/test_completion.odin) |
| Keyboard and modal focus | Enter or Space selects a tab even when the pointer rests above its close icon. A dialog owns Enter ahead of the dropdown beneath it. The palette keeps query focus after an unsuccessful search. | [Interaction tests](../../tests/test_interaction_regressions.odin) |
| Filtering and identity | Filtering a long picker reveals the first match. Duplicate choices and commands have distinct targets. Custom cell controls follow `row_key` through model reordering. | [Pickers](../../lisbongui/widget_pickers.odin), [commands](../../lisbongui/widget_overlays.odin) and [data views](../../lisbongui/widget_data.odin) |
| Current selection | Lists report keyboard activation and multi-select changes. Radios, sidebar items, lists and trees report the committed selection in the same frame. Disabled accordions preserve the model. | [Selection assertions](../../tests/test_interaction_regressions.odin) |
| Scrollbar visibility | A stationary pointer lets the thumb fade. Dragging keeps it visible. The 12-pixel gutter stays clear of controls and hidden thumbs cannot take clicks. Disabled axes and small rounding differences do not draw unwanted bars. | [Geometry and input](../../tests/test_scroll_and_virtual.odin), [pixel checks](../../tests/render/main_linux.odin) and [studio capture](../scrolling.png) |

### Remaining differences and verification limits

| Plan area | Finding |
| --- | --- |
| 1 and 4.2, constant-time hashing | Computing the specified FNV-1a hash reads every byte of a new label. Only pushing a previously computed ID has constant cost. Benchmarks measure particular workloads and cannot establish the plan's performance ranking. |
| 4.7, exact first-frame layout | Explicit tracks and measurement callbacks resolve before interaction. Streaming alignment can reposition recorded commands after earlier hit tests. Use tracks when first-frame hits depend on future siblings. Fixed rectangles, explicit row heights and narrow columns can still truncate text at large font sizes. |
| 4.8 and 5, animation coverage | Several controls still change some states immediately. List and table hover fills now ease toward their target, while selection takes effect immediately. A standalone collapsing header animates the chevron. Animated child height requires `begin_collapse`. The catalog does not establish a hover, press and focus animation for every control. |
| 4.9, exact colors | The visual refresh revises both palettes, shadow strengths and radii. Dark uses dark ink over its brighter accent to meet the contrast threshold. The original plan remains available for comparison. |
| 7.2, exhaustive coverage | The catalog now exercises 73 groups through 13 phases at five scales. It asserts selected outcomes. It does not check every possible value, edge gesture, platform or input combination for every widget. |
| 9–11, platform acceptance | All requested example paths exist. Compilation and Linux software rendering cover only part of the platform goal. Live X11 and Wayland, hardware DPI changes, native clipboard, assistive clients and Windows and macOS execution remain on the [desktop checklist](../../VERIFICATION.md#live-desktop-acceptance-checklist). |

## Images and canvases

The [interactive image controls](../../lisbongui/widget_image.odin) extend original group 8, which continues to display a passive image. The [canvas](../../lisbongui/widget_canvas.odin) adds a point editor and a clipped drawing area. Entries 71–73 in the [test catalog](../../tests/test_catalog.odin) cover these later requests separately from the original audit counts.

| Interaction | Automated evidence |
| --- | --- |
| Inspect or choose an image | [Widget tests](../../tests/test_image_canvas.odin) check source coordinates, inactive margins, invalid textures, keyboard movement, capture and assistive activation. |
| Edit several points | Selection, drag offsets, outside release, Escape, deletion, capacity limits, disabled input, resize, keyboard and assistive actions are exercised. |
| Draw strokes | [The example](../../examples/workbench/image_canvas.odin) retains separate strokes across idle frames. Tests check local coordinates, clipping, cursor requests, zoom, completion and reuse of allocations. |
| Present the result | [Pixel tests](../../tests/render/main_linux.odin) read back cropped images, fitted buttons, path lines, markers and a stroke crossing the clip. [Points](../image-canvas.png) · [Sketch](../sketch.png) |

The desktop cursor shape is requested through the platform callback. The offscreen checks can verify the request, while the actual cursor appearance depends on the window system.

## Plot gallery and visual refresh

The [plot gallery](../../examples/workbench/plots.odin) extends groups 65–67 with 15 more chart types and 20 examples across five families. The [chart tests](../../tests/test_plot_gallery.odin) exercise the public API, selection, clipping, accessibility, input edge cases, editor completions and allocation reuse. The [pixel tests](../../tests/render/main_linux.odin) cover shader and native sector rendering. See the [API reference](../../reference_manual.md#32-plots-and-charts) for all signatures.

## Earlier highest-priority regressions

| Scenario | Expected behavior now checked |
| --- | --- |
| Palette dismissal | Tab from Query to Dismiss and press Enter, or click Dismiss. Both paths close the surface, return minus one, leave the callback count at zero and restore the opener. |
| File filtering | Select a.txt, change the filter to .csv and press Open. The old name and selection clear. Changing filters again preserves a surviving selection by identity. Neither a queued activation of a.txt nor Enter on an empty selection can open b.csv. |
| Text selection | Select São, press Right and type an exclamation mark. All five editors return São! Tests also exercise Left, reversed selections and multiline text. |
| Popup dates | The day grid remains in the popup layer. January 15 is visible, receives a pointer press and release, and becomes the selected day. Arrow navigation, month and year changes, Enter and Escape have separate assertions. |

[Regression tests](../../tests/test_audit.odin) · [Interaction and geometry tests](../../tests/test_audit_controls.odin) · [Rendered calendar checks](../../tests/render/main_linux.odin)

## Requirements beyond the catalog

| Plan area | Implementation and evidence |
| --- | --- |
| [1. Performance](../../lisbongui_master_engineering_execution_plan.md#L19) | The optimized 1,000-button and mixed workloads stayed below 0.5 ms. Table, list and tree viewports over a million rows met the 120 Hz CPU budget. All measured loops recorded zero new tracked heap allocations after warmup. [Workloads](../../tests/test_performance_and_allocs.odin) |
| [1. Presentation and API](../../lisbongui_master_engineering_execution_plan.md#L24) | One package and explicit context. The light and dark themes support motion settings and contrast checks. [Studio](../../examples/demo/main.odin) · [Captures](../../VERIFICATION.md#regression-coverage) |
| [2. Build rules](../../lisbongui_master_engineering_execution_plan.md#L42) | Vetted Odin code uses the standard distribution and vendor Raylib. The native adapters are optional OS integrations. Linux loads D-Bus dynamically. The isolated renderer test loads EGL dynamically. The scripts use an existing matching Odin distribution when the packaged Raylib link is broken. |
| [3. Repository](../../lisbongui_master_engineering_execution_plan.md#L62) | The requested package files, named tests, four required scripts, guides and 35 example paths remain in place. The library adds accessibility, glyph coverage, completion and regression tests. |
| [4.1–4.2. Memory and identity](../../lisbongui_master_engineering_execution_plan.md#L185) | Reusable buffers, a 128 MiB frame reservation and recency-based state eviction with a 300-frame default. Virtual rows reuse viewport slots. A change of widget role resets transient fields. A precomputed scoped ID can be pushed in constant time. Fresh string hashing reads each byte as specified by FNV-1a. [State](../../lisbongui/memory.odin) · [IDs](../../lisbongui/id_stack.odin) |
| [4.3. Interaction](../../lisbongui_master_engineering_execution_plan.md#L217) | Previous-frame regions include tooltips. Nested focus traps restore their openers in reverse order. Drag cancellation, click thresholds and shortcut recording have regression tests. [Focus](../../lisbongui/focus.odin) · [Tests](../../tests/test_input_and_focus.odin) |
| [4.4. Platform](../../lisbongui_master_engineering_execution_plan.md#L232) | All 36 examples passed checks on five OS and architecture pairs. Linux x86-64 ran the automated tests. Physical clipboard, monitor transitions, screen readers and non-native runtime behavior remain in the [live checklist](../../VERIFICATION.md#live-desktop-acceptance-checklist). |
| [4.5. Fonts](../../lisbongui_master_engineering_execution_plan.md#L246) | Five embedded faces supply regular, medium, semibold, bold and monospace roles. Glyph lookup checks character maps, shares fallback policy between measurement and rendering, and passes the 481-character coverage test. [Fonts](../../lisbongui/fonts/README.md) |
| [4.6. Renderer](../../lisbongui_master_engineering_execution_plan.md#L280) | The shader and fallback paths draw asymmetric corners, rounded images, gradients, layered shadows and highlights. Pixel tests also check batch boundaries, text and overlapping calendar layers. [Renderer](../../lisbongui/backend_raylib.odin) |
| [4.7. Layout](../../lisbongui_master_engineering_execution_plan.md#L315) | The two-child space-between case now hits and draws the trailing control at x 340 on both frames. Labels, headings and chips measure their final lines. For arbitrary content that depends on later siblings, use explicit tracks or a measure callback for exact first-frame hits. [Layout](../../HOW_IT_ALL_WORKS.md#immediate-flow) |
| [4.8–4.9. Motion and themes](../../lisbongui_master_engineering_execution_plan.md#L339) | Press and hover recordings change for radios, switches and checkboxes. Both themes pass primary and secondary text thresholds. Light warning and success text measure 4.51 and 4.54 on the surface. Selected sidebar text measures 4.99 in Light and 5.66 in Dark. The audit prints raw color tokens separately from the text colors emitted for these backgrounds. Dark action text uses a higher-contrast ink than the original white token. |
| [6. Public API](../../lisbongui_master_engineering_execution_plan.md#L494) | Both standalone introduction programs compile with the project toolchain. The companion uses Odin brace literals in place of the dot-prefixed literals that the installed compiler rejects in the original plan. [Quick start](../../README.md#first-window) |
| [7. Test matrix](../../lisbongui_master_engineering_execution_plan.md#L571) | The [catalog](../../tests/test_catalog.odin) submits 13 consecutive phases per group, preserving input capture and focus. Domain tests cover the specific gestures, callbacks, edge cases and state transitions. The independent audit now fails on incorrect outcomes. |
| [8. Documentation](../../lisbongui_master_engineering_execution_plan.md#L623) | The [reference check](../../scripts/check_reference.sh) compares all 458 public declarations, source links and editor completion names, and builds the 30-line README program and the companion sample. Eight project documents pass the math markup scan. |
| [9. Examples](../../lisbongui_master_engineering_execution_plan.md#L668) | One studio, ten modules of 68–91 lines and 25 widget apps built and ran headlessly. The studio and navigation example show distinct bodies after selection and reordering. The earlier review rendered the original 35 UI bodies using a temporary offscreen host. The new image and canvas page was also rendered offscreen. |
| [10–11. Gates and pitfalls](../../lisbongui_master_engineering_execution_plan.md#L689) | The current build, benchmark, render, sanitizer and documentation results are recorded in [verification](../../VERIFICATION.md). These checks describe the current snapshot. The historical order of the original implementation phases cannot be reconstructed. |

## Control-by-control review

The numbers link to [section 5 of the original plan](../../lisbongui_master_engineering_execution_plan.md#L402). Each name links to the current implementation. The historical column records the original audit, where **Fixed** covered 24 groups with reproduced failures and **Present** covered the other 46. Later fixes are listed [above](#interaction-and-scrolling). See the [companion catalog](../../plan_odin_gui.md#5-control-catalog) for direct API links.

| # | Control | Original audit | Evidence and limits |
| ---: | --- | --- | --- |
| [1](../../lisbongui_master_engineering_execution_plan.md#L407) | [`label`](../../lisbongui/widget_display.odin#L164) | Fixed | Alignment, wrapping, ellipsis and semantic tones. Hard line breaks reserve the full text extent. Warning and success text pass the measured surface contrast threshold. |
| [2](../../lisbongui_master_engineering_execution_plan.md#L408) | [`heading`](../../lisbongui/widget_display.odin#L172) | Fixed | Display and heading levels with the full wrapped line count included in flow height. |
| [3](../../lisbongui_master_engineering_execution_plan.md#L409) | [`rich_text`](../../lisbongui/widget_display.odin#L184) | Present | Color, bold, mono, backgrounds and actionable inline spans. |
| [4](../../lisbongui_master_engineering_execution_plan.md#L410) | [`badge`](../../lisbongui/widget_display.odin#L215) | Present | Rounded status, semantic tones and outline treatment. |
| [5](../../lisbongui_master_engineering_execution_plan.md#L411) | [`tag`](../../lisbongui/widget_display.odin#L227) | Present | Optional icon, close action and removal result. |
| [6](../../lisbongui_master_engineering_execution_plan.md#L412) | [`divider`](../../lisbongui/widget_display.odin#L248) | Present | Horizontal or vertical separator and caption. |
| [7](../../lisbongui_master_engineering_execution_plan.md#L413) | [`icon`](../../lisbongui/widget_display.odin#L274) | Present | 68 icon values excluding None. The draw-list test iterates the icon set. |
| [8](../../lisbongui_master_engineering_execution_plan.md#L414) | [`image`](../../lisbongui/widget_display.odin#L280) | Present | Contain, cover, stretch, border and rounded clipping. Both rendering paths pass the clipped image pixel test. |
| [9](../../lisbongui_master_engineering_execution_plan.md#L415) | [`avatar`](../../lisbongui/widget_display.odin#L294) | Present | Images, initials, derived color and presence dots. |
| [10](../../lisbongui_master_engineering_execution_plan.md#L416) | [`spinner`](../../lisbongui/widget_display.odin#L340) | Present | Rotating arc with a stationary reduced-motion treatment. |
| [11](../../lisbongui_master_engineering_execution_plan.md#L417) | [`skeleton`](../../lisbongui/widget_display.odin#L354) | Present | Moving shimmer, rounded placeholder and reduced-motion behavior. |
| [12](../../lisbongui_master_engineering_execution_plan.md#L418) | [`progress_bar`](../../lisbongui/widget_display.odin#L368) | Present | Clamped fill, percent display and indeterminate motion. |
| [13](../../lisbongui_master_engineering_execution_plan.md#L419) | [`radial_gauge`](../../lisbongui/widget_display.odin#L398) | Present | Arc, value, thickness and color controls. |
| [14](../../lisbongui_master_engineering_execution_plan.md#L422) | [`button`](../../lisbongui/widget_buttons.odin#L41) | Present | Six requested variants, three sizes, icons, growing width, loading and disabled input. |
| [15](../../lisbongui_master_engineering_execution_plan.md#L423) | [`icon_button`](../../lisbongui/widget_buttons.odin#L128) | Present | Square and circular options with a derived tooltip. |
| [16](../../lisbongui_master_engineering_execution_plan.md#L424) | [`toggle_button`](../../lisbongui/widget_buttons.odin#L143) | Present | Pointer and keyboard activation update the caller’s boolean. |
| [17](../../lisbongui_master_engineering_execution_plan.md#L425) | [`segmented_control`](../../lisbongui/widget_buttons.odin#L299) | Present | Animated indicator, pointer selection and arrow stepping. |
| [18](../../lisbongui_master_engineering_execution_plan.md#L426) | [`checkbox`](../../lisbongui/widget_buttons.odin#L217) | Present | Binary and tri-state helpers and animated mark. |
| [19](../../lisbongui_master_engineering_execution_plan.md#L427) | [`radio_group`](../../lisbongui/widget_buttons.odin#L256) | Fixed | Single radios and groups support arrow selection, animated dots, hover and held feedback. |
| [20](../../lisbongui_master_engineering_execution_plan.md#L428) | [`switch_toggle`](../../lisbongui/widget_buttons.odin#L238) | Fixed | Spring motion, activation, distinct hover and press drawings and reduced motion. |
| [21](../../lisbongui_master_engineering_execution_plan.md#L429) | [`chip_group`](../../lisbongui/widget_buttons.odin#L343) | Fixed | Narrow chip rows reserve enough height. In the 100-pixel case the last chip ends at y 90 and the following button starts at y 98. |
| [22](../../lisbongui_master_engineering_execution_plan.md#L432) | [`slider_i32`](../../lisbongui/widget_numeric.odin#L309) | Fixed | Float and integer sliders with tick marks and keyboard and pointer input. Right moves 16,777,216 to 16,777,217. |
| [23](../../lisbongui_master_engineering_execution_plan.md#L433) | [`range_slider`](../../lisbongui/widget_numeric.odin#L163) | Fixed | Ordered endpoints separate by drag direction when coincident. The shared minimum drag yields 0 and 0.75. Space switches the active endpoint. |
| [24](../../lisbongui_master_engineering_execution_plan.md#L434) | [`vertical_slider`](../../lisbongui/widget_numeric.odin#L167) | Present | Vertical fader, pointer and keyboard adjustment. |
| [25](../../lisbongui_master_engineering_execution_plan.md#L435) | [`drag_i32`](../../lisbongui/widget_numeric.odin#L313) | Fixed | Scrubbing, modifiers and exact entry with full signed 32-bit precision for integer values. |
| [26](../../lisbongui_master_engineering_execution_plan.md#L436) | [`spinbox_i32`](../../lisbongui/widget_numeric.odin#L317) | Fixed | Quick step presses and hold repeat stay separate from exact entry. Integer precision survives the signed 32-bit boundary tests. |
| [27](../../lisbongui_master_engineering_execution_plan.md#L437) | [`knob`](../../lisbongui/widget_numeric.odin#L297) | Present | Vertical scrubbing, reset and radial indicator. |
| [28](../../lisbongui_master_engineering_execution_plan.md#L438) | [`vec2_input`](../../lisbongui/widget_numeric.odin#L321) | Present | Two-, three- and four-axis input procedures with per-axis accents. |
| [29](../../lisbongui_master_engineering_execution_plan.md#L441) | [`text_input`](../../lisbongui/widget_text.odin#L488) | Fixed | UTF-8 editing, filters, validation, history and clipboard. Moving to either endpoint clears the selection. |
| [30](../../lisbongui_master_engineering_execution_plan.md#L442) | [`password_input`](../../lisbongui/widget_text.odin#L492) | Fixed | Selection collapses correctly. Masking, reveal and semantic protection remain covered. |
| [31](../../lisbongui_master_engineering_execution_plan.md#L443) | [`search_input`](../../lisbongui/widget_text.odin#L496) | Fixed | Search icon, clear target and Escape. Endpoint movement preserves the selected text before insertion. |
| [32](../../lisbongui_master_engineering_execution_plan.md#L444) | [`text_area`](../../lisbongui/widget_text.odin#L500) | Fixed | Multiline movement, scrolling and UTF-8 selection collapse in both directions. |
| [33](../../lisbongui_master_engineering_execution_plan.md#L445) | [`code_editor`](../../lisbongui/widget_text.odin#L504) | Fixed | Odin token colors, indentation, brackets, custom callback, selection collapse, undoable completions, imported aliases and indexed LisbonGUI names. |
| [34](../../lisbongui_master_engineering_execution_plan.md#L448) | [`dropdown`](../../lisbongui/widget_pickers.odin#L239) | Present | Filtering through combo_box, icons, popup placement and keyboard choice. Click, Down, Enter selected item 2. |
| [35](../../lisbongui_master_engineering_execution_plan.md#L449) | [`multi_select`](../../lisbongui/widget_pickers.odin#L249) | Present | Independent checkbox rows, tags, filtering and selection. |
| [36](../../lisbongui_master_engineering_execution_plan.md#L450) | [`color_picker`](../../lisbongui/widget_pickers.odin#L258) | Present | Saturation and value field, hue, checkerboard alpha, two previews, hex, RGB and HSV editors and presets. |
| [37](../../lisbongui_master_engineering_execution_plan.md#L451) | [`color_button`](../../lisbongui/widget_pickers.odin#L413) | Present | Swatch opens an anchored color picker. |
| [38](../../lisbongui_master_engineering_execution_plan.md#L452) | [`date_picker`](../../lisbongui/widget_pickers.odin#L464) | Fixed | Popup and inline day selection, date and week stepping, Page keys, calendar limits, focus restoration and popup layering. |
| [39](../../lisbongui_master_engineering_execution_plan.md#L453) | [`time_picker`](../../lisbongui/widget_pickers.odin#L620) | Fixed | 12-hour and 24-hour controls. Two rapid increments move the hour from 1 to 3. |
| [40](../../lisbongui_master_engineering_execution_plan.md#L454) | [`keybind_recorder`](../../lisbongui/widget_pickers.odin#L663) | Fixed | Ctrl+Tab and modified global shortcuts reach the listening control first. Bare Escape cancels and Backspace clears. |
| [41](../../lisbongui_master_engineering_execution_plan.md#L457) | [`begin_panel`](../../lisbongui/widget_containers.odin#L140) | Present | Panel and card scopes expose surface, header, border, padding and elevation settings. |
| [42](../../lisbongui_master_engineering_execution_plan.md#L458) | [`begin_scroll_area`](../../lisbongui/scroll.odin#L178) | Fixed | Both axes, inertia, rebound, thumb dragging, inactivity fade and reserved vertical gutter. A text-only view accepts keyboard scrolling and F7 reveals the seventh item. |
| [43](../../lisbongui_master_engineering_execution_plan.md#L459) | [`collapsing_header`](../../lisbongui/widget_containers.odin#L203) | Present | Animated chevron. The separate begin_collapse scope animates child height. |
| [44](../../lisbongui_master_engineering_execution_plan.md#L460) | [`accordion`](../../lisbongui/widget_containers.odin#L243) | Present | Shared single- and multiple-expansion state. |
| [45](../../lisbongui_master_engineering_execution_plan.md#L461) | [`tab_bar`](../../lisbongui/widget_containers.odin#L276) | Present | Icons, close, add, reordering and repeated navigation. Example tabs switch their body by identity. |
| [46](../../lisbongui_master_engineering_execution_plan.md#L462) | [`breadcrumbs`](../../lisbongui/widget_containers.odin#L375) | Present | Actionable path segments return the selected index. |
| [47](../../lisbongui_master_engineering_execution_plan.md#L463) | [`pagination`](../../lisbongui/widget_containers.odin#L397) | Present | Previous and next actions, endpoints, ellipses and a configurable window with a five-slot minimum. |
| [48](../../lisbongui_master_engineering_execution_plan.md#L464) | [`stepper_wizard`](../../lisbongui/widget_containers.odin#L468) | Present | Completion checkmarks, current state, pending steps and connecting lines. |
| [49](../../lisbongui_master_engineering_execution_plan.md#L465) | [`splitter`](../../lisbongui/widget_containers.odin#L508) | Present | Both directions, minimum sizes, pointer and keyboard adjustment, reset. |
| [50](../../lisbongui_master_engineering_execution_plan.md#L466) | [`sidebar`](../../lisbongui/widget_containers.odin#L569) | Present | Animated icon rail, sections and navigation. The repeated-arrow regression passes. |
| [51](../../lisbongui_master_engineering_execution_plan.md#L467) | [`begin_window`](../../lisbongui/window_manager.odin#L63) | Present | Drag, resize, collapse, close, promotion and clamping. The front window received the independent overlap click. |
| [52](../../lisbongui_master_engineering_execution_plan.md#L468) | [`begin_dockspace`](../../lisbongui/docking.odin#L158) | Present | Binary splits, tabs, drop previews, dividers and cleanup. The implementation uses 63 available node slots and 32 tabs per leaf. |
| [53](../../lisbongui_master_engineering_execution_plan.md#L471) | [`begin_menu_bar`](../../lisbongui/widget_overlays.odin#L48) | Present | Menu items, checkmarks, separators, shortcut labels and nested menus. A submenu selection also worked in the independent probe. |
| [54](../../lisbongui_master_engineering_execution_plan.md#L472) | [`begin_context_menu`](../../lisbongui/widget_overlays.odin#L184) | Present | Bound region, secondary press and Shift+F10 path. |
| [55](../../lisbongui_master_engineering_execution_plan.md#L473) | [`begin_popover`](../../lisbongui/widget_overlays.odin#L205) | Present | Anchoring, viewport fit, outside dismissal and nested focus ownership. |
| [56](../../lisbongui_master_engineering_execution_plan.md#L474) | [`tooltip`](../../lisbongui/widget_overlays.odin#L220) | Present | Delayed plain and rich tips. The visible rectangle blocks pointer input to controls behind it. |
| [57](../../lisbongui_master_engineering_execution_plan.md#L475) | [`begin_modal_dialog`](../../lisbongui/widget_overlays.odin#L299) | Fixed | Titles, footers, confirmation actions and focus trapping. Escape closes only the child and restores the opener. |
| [58](../../lisbongui_master_engineering_execution_plan.md#L476) | [`begin_drawer`](../../lisbongui/widget_overlays.odin#L367) | Present | Four entry sides, spring opening, optional backdrop and dialog focus management. |
| [59](../../lisbongui_master_engineering_execution_plan.md#L477) | [`toast_manager`](../../lisbongui/widget_overlays.odin#L421) | Fixed | Corner stacks, duration, severity and pause on focus or hover. A dedicated Dismiss control supports keyboard and pointer input. |
| [60](../../lisbongui_master_engineering_execution_plan.md#L478) | [`command_palette`](../../lisbongui/widget_overlays.odin#L505) | Fixed | Fuzzy matches, categories, shortcut badges and command callbacks. Dismissing with Enter or a click leaves the callback count at zero. |
| [61](../../lisbongui_master_engineering_execution_plan.md#L481) | [`list_view`](../../lisbongui/widget_data.odin#L342) | Present | Virtualized selection, primary and Shift modifiers and keyboard paths. A moving million-row list incurred no tracked allocations. |
| [62](../../lisbongui_master_engineering_execution_plan.md#L482) | [`tree_view`](../../lisbongui/widget_data.odin#L516) | Fixed | Expansion, guides, icons, reparenting and sibling swap. Down from B selects C. Moving views reuse a bounded pool of row state. |
| [63](../../lisbongui_master_engineering_execution_plan.md#L483) | [`data_table`](../../lisbongui/widget_data.odin#L363) | Fixed | Data grid alias, sticky header, sort, resize, custom cells and both scroll axes. In descending order, Down from model row 1 selects row 0. |
| [64](../../lisbongui_master_engineering_execution_plan.md#L484) | [`property_inspector`](../../lisbongui/widget_data.odin#L639) | Present | Aligned property editors grouped by category. |
| [65](../../lisbongui_master_engineering_execution_plan.md#L485) | [`plot_line`](../../lisbongui/widget_charts.odin#L469) | Present | Series, smooth curves, area, steps, bands, axes, hover crosshair, legend and keyboard inspection. Hardware anti-aliasing remains unverified. |
| [66](../../lisbongui_master_engineering_execution_plan.md#L486) | [`plot_bar`](../../lisbongui/widget_charts.odin#L477) | Present | Grouped, stacked and horizontal bars, automatic histogram bins, legend and hover values. |
| [67](../../lisbongui_master_engineering_execution_plan.md#L487) | [`sparkline`](../../lisbongui/widget_charts.odin#L518) | Present | Compact line and optional area rendering. |
| [68](../../lisbongui_master_engineering_execution_plan.md#L488) | [`curve_editor`](../../lisbongui/widget_advanced.odin#L62) | Present | Cubic Bezier, Catmull-Rom, evaluation, point and tangent editing and deletion. |
| [69](../../lisbongui_master_engineering_execution_plan.md#L489) | [`node_graph`](../../lisbongui/widget_advanced.odin#L337) | Present | Pan, cursor-centered zoom, grid, pins, wires, connection removal, marquee and group movement. Keyboard-axis and wiring tests pass. |
| [70](../../lisbongui_master_engineering_execution_plan.md#L490) | [`file_browser`](../../lisbongui/widget_advanced.odin#L662) | Fixed | Directory navigation, filters, sorting and three selection modes. File identity survives a filter change or clears, including queued assistive actions. |

## Reproducing the checks

From the repository root, use `make audit` for the standalone probes and `make test` for the application suite. To run just the scrollbar and completion checks, use

```sh
make test TEST_FLAGS=-define:ODIN_TEST_NAMES=tests.vertical_thumb_fades_without_moving_controls,tests.completion_survives_redraws
```

The direct equivalent of `make audit` is `./docs/plan-audit/run.sh`. The [runner](run.sh) creates two temporary file fixtures, builds the [standalone program](probes.odin) and cleans up on exit. The assertions check values, selections, focus, callbacks, geometry, emitted colors and allocation counts. Timing output varies by host. The [full test procedure](../../README.md#verification) also exercises code paths outside the audit.

The moving-view probe prepares the application model before measuring the library. It compares a stationary tree with fresh viewports, then repeats the moving test after 350 warmup frames. The original probe recorded 2,700 allocations over 100 frames in that last case. The [current output](results.txt) records zero. The tracking allocator also checks for leaks and invalid frees on teardown.

## Accessibility and editing

The [accessibility guide](../../ACCESSIBILITY.md) describes keyboard alternatives, narration, scanning, zoom, protected text, semantic actions and desktop bridges. The Linux adapter test exercises D-Bus messages in memory. Desktop registration and a session with an actual screen reader remain unverified.

The [Odin editor tests](../../tests/test_completion.odin) cover completion acceptance, undo, cancellation, comments, strings, UTF-8 and providers. The standalone audit completes `fmt.pr` to `fmt.println`. The tokenizer provides local lexical completion and explicit import matching. Applications can provide project-aware results through the completion provider.
