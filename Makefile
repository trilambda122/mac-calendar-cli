.PHONY: build release sign install test clean

build:
	swift build

release:
	swift build -c release

sign: release
	codesign --force --sign - .build/release/calcli

install: sign
	cp .build/release/calcli /usr/local/bin/calcli

test:
	swift test

clean:
	swift package clean
