#include <stdio.h>
#include <stdlib.h>

int main(void) {
    printf("========================================\n");
    printf("   LAB 04: Cross-Compilation Pipeline   \n");
    printf("========================================\n");

#if defined(__aarch64__)
    printf("[+] Target Architecture: ARM64 (AArch64)\n");
#elif defined(__x86_64__)
    printf("[+] Target Architecture: AMD64 (x86_64)\n");
#else
    printf("[+] Target Architecture: Unknown / Other\n");
#endif

    return 0;
}