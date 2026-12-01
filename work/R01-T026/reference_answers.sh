#!/usr/bin/env bash

case "$1" in
    1) sed 's/A-[^-]*-e//g' ;;
    2) sed 's/A-[0-9]\+-e//g' ;;
    3) sed 's/A-[^-]*-e/X/g' ;;
    4) awk '{gsub(/A-[0-9]+-e/, ""); print}' ;;
    5) sed 's/A-[^-]*-e//g' ;;
    6) sed 's/A-[^-]*-e//g' ;;
    *) exit 1 ;;
esac
