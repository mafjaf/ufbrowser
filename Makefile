.PHONY: build run clean

build:
	./scripts/build.sh

run: build
	open build/UFbrowser.app

clean:
	rm -rf .build build
