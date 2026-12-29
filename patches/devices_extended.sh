#!/usr/bin/env bash
# Extended A12 / A12X / A12Z / A13 devices + native LCD sizes for centered boot logos.

nr_chip_for_cpid() {
    case "$1" in
        0x8020) echo "A12" ;;
        0x8030) echo "A13" ;;
        0x8027) echo "A12X" ;;
        *) echo "unknown" ;;
    esac
}

nr_is_supported_cpid() {
    case "$1" in
        0x8020|0x8030|0x8027) return 0 ;;
        *) return 1 ;;
    esac
}

nr_panel_for_board() {
    case "$1" in
        # iPhone A12
        n841ap) echo "828 1792" ;;
        d321ap) echo "1125 2436" ;;
        d331ap|d331pap) echo "1242 2688" ;;
        # iPhone A13
        n104ap) echo "828 1792" ;;
        d421ap) echo "1125 2436" ;;
        d431ap) echo "1242 2688" ;;
        d79ap)  echo "750 1334" ;;
        # iPad A12 / A13
        j210ap|j210aap) echo "1536 2048" ;; # iPad mini 5
        j217ap|j218ap)  echo "1668 2224" ;; # iPad Air 3
        j171aap|j172aap) echo "1620 2160" ;; # iPad 8th gen (A12)
        j181ap|j182ap|j307ap|j308ap) echo "1620 2160" ;; # iPad 9th gen (A13)
        # iPad Pro A12X (2018 — CPID 0x8027)
        j317ap|j317xap|j318ap|j318xap) echo "1668 2388" ;; # iPad Pro 11" 1st Gen (iPad8,1..8,4)
        j320ap|j320xap|j321ap|j321xap) echo "2048 2732" ;; # iPad Pro 12.9" 3rd Gen (iPad8,5..8,8)
        # iPad Pro A12Z (2020 — CPID 0x8027)
        j417ap|j418ap) echo "1668 2388" ;; # iPad Pro 11" 2nd Gen (iPad8,9..8,10)
        j420ap|j421ap) echo "2048 2732" ;; # iPad Pro 12.9" 4th Gen (iPad8,11..8,12)
        *)
            echo "1668 2388"
            return 1
            ;;
    esac
    return 0
}

nr_logo_mark_for_panel() {
    local w="$1" h="$2"
    local short="$w"
    ((h < w)) && short="$h"
    local mark=$((short * 35 / 100))
    ((mark < 240)) && mark=240
    ((mark > 720)) && mark=720
    mark=$((mark - mark % 2))
    echo "$mark"
}
