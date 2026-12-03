#!/usr/bin/env bash

color_convert() {
    local color="${1:-}"
    local format="${2:-hex}"

    color=$(normalize_color "$color") || return 1

    pastel format "$format" "$color"
}
