all: dist

.PHONY: install
install:
	npm ci

.PHONY: dist
dist:
	go run ./cmd/build build --route-prefix "/recipes"
	$(MAKE) dist/style.css

.PHONY: local
local:
	go run ./cmd/build build --dist ./local
	$(MAKE) local/style.css

dist/style.css local/style.css: assets/style/app.sass
	npx --no-install sass $^ $@

serve:
	python3 -m http.server -d local

clean:
	rm -rf dist local
