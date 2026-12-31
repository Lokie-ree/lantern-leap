shader_type canvas_item;
// A cover with a round hole in it. The graphics card runs fragment() once for every pixel, and each one asks the
// same thing: how far am I from the hole's middle? That's the distance formula. Pixels on the same answer make a
// circle, so near ones turn see-through and far ones stay solid.

// The hole's middle and its size, in pixels. Below zero it's shut.
uniform vec2 middle = vec2(0.0);
uniform float radius = 0.0;
// How many pixels the edge takes to go from clear to solid.
uniform float soft = 60.0;

varying vec2 here;

void vertex() {
	here = VERTEX;
}

void fragment() {
	COLOR.a *= smoothstep(radius, radius + soft, distance(here, middle));
}
