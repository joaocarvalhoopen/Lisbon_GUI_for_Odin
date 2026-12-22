# LisbonGUI is imported from source. The default executable is the studio.
SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c
.DEFAULT_GOAL := all
# Odin tests share runner filenames, and the timing checks need an idle CPU.
.NOTPARALLEL:

ODIN ?= odin
BUILD_DIR ?= build
EXAMPLE ?= demo
ODIN_FLAGS ?=
TEST_FLAGS ?=
ARGS ?=
export ODIN BUILD_DIR

examples := $(patsubst examples/%/main.odin,%,$(wildcard examples/demo/main.odin \
            examples/modules/*/main.odin examples/widgets/*/main.odin))
requested := $(patsubst examples/%,%,$(patsubst ./%,%,$(patsubst %/,%,$(EXAMPLE))))
app := $(if $(word 2,$(requested)),,$(filter $(examples),$(requested)))
# Match scripts/build_all_examples.sh so individual and bulk builds agree.
binary = $(if $(filter demo,$1),examples_demo,$(subst /,_,$1))
name := $(call binary,$(app))

.PHONY: all help build debug release run demo headless list-examples examples build-examples
.PHONY: check test test-debug asan bench benchmarks render audit cross docs update-index
.PHONY: verify verify-all clean select-example

all: build ## Build the studio or the selected example (default)

help: ## Show targets and common overrides
	@printf 'Usage  make [target] [VARIABLE=value ...]\n\n'
	@awk -F ':.*## ' '/^[a-z-]+:.*## / {printf "  %-17s %s\n", $$1, $$2}' Makefile
	@printf '\n%s\n' 'Examples'
	@printf '  %s\n' 'make run EXAMPLE=widgets/08_text_area_and_code_editor' \
	    'make run LISBONGUI_SCALE=2' \
	    'make run LISBONGUI_SCALE=1 LISBONGUI_FONT_SCALE=1.5' \
	    'make headless EXAMPLE=modules/01_minimal_app' \
	    'make release BUILD_DIR=build ODIN_FLAGS=-define:EMBEDDED=true' \
	    'make test TEST_FLAGS=-define:ODIN_TEST_NAMES=tests.widget_catalog' \
	    'make verify-all LIBGL_ALWAYS_SOFTWARE=1'
	@printf '\n%s\n' 'Set ODIN to the compiler executable and ODIN_ROOT to its distribution if needed.'

list-examples: ## List names accepted by EXAMPLE
	@printf '%s\n' $(examples)

select-example:
ifeq ($(app),)
	$(error Unknown EXAMPLE. Choose one name from make list-examples)
endif
	@mkdir -p -- "$$BUILD_DIR"

# Let Odin resolve package imports and embedded resources on each invocation.
# Give each configuration a separate output so testing never replaces the GUI.
build: profile :=
debug: profile := -debug -o:none
release: profile := -o:speed -microarch:native
build: select-example ## Build a graphical executable in BUILD_DIR
debug: select-example ## Build with debug information and no optimization
release: select-example ## Build an optimized graphical executable
build debug release:
	@source scripts/odin_env.sh; \
	out="$$BUILD_DIR/$(name)$(if $(filter-out build,$@),-$@)"; \
	"$$ODIN" build "examples/$(app)" -vet $(profile) $(ODIN_FLAGS) -out:"$$out"; \
	printf 'Built %s\n' "$$out"

run: build ## Build and launch the selected application
	@"$$BUILD_DIR/$(name)" $(ARGS)

demo: run ## Launch the studio by default

headless: select-example ## Run the selected application without a display
	@source scripts/odin_env.sh; \
	"$$ODIN" run "examples/$(app)" -vet -define:HEADLESS=true $(ODIN_FLAGS) \
	    -out:"$$BUILD_DIR/$(name)-headless"

examples: ## Build all 36 examples and run each headlessly
	@RUN_HEADLESS=1 ./scripts/build_all_examples.sh $(ODIN_FLAGS)

build-examples: ## Build all graphical examples without running them
	@RUN_HEADLESS=0 ./scripts/build_all_examples.sh $(ODIN_FLAGS)

check: ## Type-check the library and studio with vetting
	@source scripts/odin_env.sh; \
	"$$ODIN" check lisbongui -no-entry-point -vet; \
	"$$ODIN" check examples/demo -vet

test: ## Run vetted, optimized headless tests and performance checks
	@./scripts/run_tests.sh $(TEST_FLAGS)

test-debug: ## Run unoptimized headless tests without timing thresholds
	@source scripts/odin_env.sh; \
	env -u DISPLAY -u WAYLAND_DISPLAY "$$ODIN" test tests -vet $(TEST_FLAGS)

asan: ## Run headless tests and the Linux adapter under AddressSanitizer
	@source scripts/odin_env.sh; \
	env -u DISPLAY -u WAYLAND_DISPLAY "$$ODIN" test tests -vet -sanitize:address; \
	if [[ $$(uname -s) == Linux ]]; then \
	    env -u DISPLAY -u WAYLAND_DISPLAY "$$ODIN" test lisbongui -vet -sanitize:address; \
	fi

bench: ## Measure frame times and allocations with budget enforcement
	@./scripts/run_benchmarks.sh

benchmarks: bench

render: ## Run offscreen OpenGL pixel tests (Linux with EGL)
	@./scripts/run_render_tests.sh

audit: ## Run the independent plan regression probes
	@./docs/plan-audit/run.sh

cross: ## Check all examples and produce studio objects for five targets
	@./scripts/check_targets.sh

docs: ## Check the guides, API links, completion index and sample programs
	@./scripts/check_no_latex.sh
	@./scripts/check_reference.sh

update-index: ## Regenerate the tracked editor completion index after API changes
	@./scripts/check_reference.sh --update-index

verify: test audit docs examples ## Run the standard checks without opening windows

verify-all: verify asan render cross ## Include sanitizers, Linux EGL and cross-target checks

clean: ## Remove known build outputs and preserve unrelated files
	@test -n "$$BUILD_DIR" && [[ -d "$$BUILD_DIR" ]] || exit 0; \
	out=$$(unset CDPATH; cd -P -- "$$BUILD_DIR" && pwd -P); \
	if [[ "$$out" == / || "$$PWD/" == "$$out/"* ]]; then \
	    echo 'Unsafe BUILD_DIR' >&2; exit 1; \
	fi; \
	for file in $(foreach item,$(examples),$(call binary,$(item))); do \
	    rm -f -- "$$out/$$file"{,-debug,-release,-headless}; \
	done; \
	rm -f -- "$$out"/{studio,smoke,render-check}; \
	if [[ -d "$$out/targets" && ! -L "$$out/targets" ]]; then \
	    rm -f -- "$$out/targets"/studio-{linux,darwin}_{amd64,arm64}.o "$$out/targets/studio-windows_amd64.obj"; \
	    rmdir -- "$$out/targets" 2>/dev/null || true; \
	fi; \
	rmdir -- "$$out" 2>/dev/null || true
