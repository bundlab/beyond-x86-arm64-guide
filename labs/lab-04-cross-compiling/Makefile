CC_NATIVE = gcc
CC_CROSS = aarch64-linux-gnu-gcc

all: app_native app_cross

app_native: main.c
	$(CC_NATIVE) main.c -o app_native

app_cross: main.c
	@if command -v $(CC_CROSS) >/dev/null 2>&1; then \
		$(CC_CROSS) main.c -o app_cross; \
		echo "[✔] Cross-compiled app_cross successfully for ARM64!"; \
	else \
		echo "[!] $(CC_CROSS) not found on host. Skipping local cross-compile."; \
	fi

clean:
	rm -f app_native app_cross app_cross_docker