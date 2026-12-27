#!/bin/sh
# Runs a Godot script with a software renderer: tests/gd.sh script.gd args...
s=$1; shift
exec timeout ${T:-100} xvfb-run -a -s "-screen 0 1200x2700x24" godot --fixed-fps 60 --audio-driver Dummy --rendering-driver opengl3 -s "$s" -- "$@" 2>&1 | grep -vE "vsync|^$|OpenGL API|Godot Engine|godot-cpu"
