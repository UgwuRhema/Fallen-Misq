.PHONY: build run clean smoke test test-bosses shots

build:
	zig build

run: build
	./zig-out/bin/fallen-misq

clean:
	rm -rf zig-out .zig-cache

smoke: build
	DISPLAY=$${DISPLAY:-:0} ./zig-out/bin/fallen-misq --smoke --frames=90

test: build
	@set -e; for s in intro mara_gift grim_tasks night_arrest estate_escape anselm_meet bandit_cleared keep_approach vane_intro vane_defeat capital_arrive capital_rumor lys_meet manor_enter amara_meet darius_intro darius_defeat crypt_descent morvane_intro morvane_defeat king_refusal ending; do \
		DISPLAY=$${DISPLAY:-:0} ./zig-out/bin/fallen-misq --no-audio --smoke --scene=$$s --frames=20 >/dev/null 2>&1; \
	done
	@echo "all story scenes rendered successfully"

test-bosses: build
	@set -e; \
	DISPLAY=$${DISPLAY:-:0} ./zig-out/bin/fallen-misq --no-audio --smoke --zone=keep --scene=vane_intro --auto-advance --frames=300 2>&1 | grep -q 'boss=vane'; \
	DISPLAY=$${DISPLAY:-:0} ./zig-out/bin/fallen-misq --no-audio --smoke --zone=manor --scene=darius_intro --auto-advance --frames=300 2>&1 | grep -q 'boss=darius'; \
	DISPLAY=$${DISPLAY:-:0} ./zig-out/bin/fallen-misq --no-audio --smoke --zone=sanctum --scene=morvane_intro --auto-advance --frames=300 2>&1 | grep -q 'boss=morvane'; \
	echo "Vane, Darius, and Morvane all activate correctly"

shots: build
	@mkdir -p shots
	@set -e; for z in estate ashwood keep capital manor sanctum; do \
		DISPLAY=$${DISPLAY:-:0} ./zig-out/bin/fallen-misq --no-audio --zone=$$z --frames=120 --shot=shots/$$z.png >/dev/null 2>&1; \
	done
	DISPLAY=$${DISPLAY:-:0} ./zig-out/bin/fallen-misq --no-audio --frames=120 --shot=shots/title.png >/dev/null 2>&1
	@echo "screenshots written to shots/"
