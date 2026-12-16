"""Unit tests for the headless renderer, with a made-up data.raw and tiny PNGs (no Factorio needed).

    python3 -m unittest tools.factorio.test_render
"""
import tempfile
import unittest
from pathlib import Path

from PIL import Image

from . import render


def solid(path, size, colour):
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.new("RGBA", size, colour).save(path)


class RenderTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        root = Path(cls.tmp.name)
        base = root / "base"
        # grass: material_background sheet of 2 tiles, 64 px each at scale 0.5
        sheet = Image.new("RGBA", (128, 64), (0, 200, 0, 255))
        sheet.paste((0, 160, 0, 255), (64, 0, 128, 64))
        (base / "graphics").mkdir(parents=True)
        sheet.save(base / "graphics" / "grass.png")
        # a 2x2 machine: body red, shadow layer; 4 directions in a sheet (north red, east blue...)
        body = Image.new("RGBA", (4 * 128, 128), (0, 0, 0, 0))
        for i, c in enumerate([(255, 0, 0, 255), (0, 0, 255, 255), (255, 255, 0, 255), (255, 0, 255, 255)]):
            body.paste(c, (i * 128 + 16, 16, i * 128 + 112, 112))
        body.save(base / "graphics" / "machine.png")
        solid(base / "graphics" / "machine-shadow.png", (160, 96), (0, 0, 0, 255))
        # ore: 2 variations x 2 stages
        ore = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
        ore.paste((90, 90, 200, 255), (0, 0, 128, 64))   # stage 0 (rich)
        ore.paste((40, 40, 90, 255), (0, 64, 128, 128))  # stage 1 (poor)
        ore.save(base / "graphics" / "ore.png")
        cls.roots = {"base": base}
        cls.raw = {
            "tile": {"grass": {"type": "tile", "name": "grass", "variants": {
                "material_background": {"picture": "__base__/graphics/grass.png", "count": 2, "scale": 0.5}}}},
            "furnace": {"machine": {"type": "furnace", "name": "machine", "graphics_set": {"animation": {
                "north": {"layers": [{"filename": "__base__/graphics/machine.png", "size": 128, "scale": 0.5},
                                     {"filename": "__base__/graphics/machine-shadow.png", "size": [160, 96],
                                      "scale": 0.5, "draw_as_shadow": True, "shift": [0.5, 0]}]},
                "east": {"layers": [{"filename": "__base__/graphics/machine.png", "size": 128, "x": 128,
                                     "scale": 0.5}]}}}}},
            "resource": {"ore": {"type": "resource", "name": "ore", "stage_counts": [1000, 0], "stages": {"sheet": {
                "filename": "__base__/graphics/ore.png", "size": 64, "variation_count": 2, "frame_count": 2,
                "scale": 0.5}}}},
            "container": {"mystery": {"type": "container", "name": "mystery"}},
        }

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def export(self, entities):
        # 8 x 6 tiles from (-4, -3), all grass
        return {"area": [-4, -3, 4, 3], "step": 1, "tile_names": ["grass"], "tiles": [[1, 8]] * 6,
                "tile_colors": {"grass": [0.1, 0.5, 0.1]}, "entities": entities,
                "entity_colors": {"machine": [1, 0, 0], "ore": [0.3, 0.3, 0.8], "mystery": [0.9, 0.6, 0.1]}}

    def renderer(self):
        return render.Renderer(self.raw, roots=self.roots)

    def test_tiles_use_the_sheet(self):
        im = self.renderer().render(self.export([]), 0, 0, 1, (256, 192))
        colours = {im.getpixel((x, y)) for x in range(0, 256, 32) for y in range(0, 192, 32)}
        self.assertTrue(colours <= {(0, 200, 0), (0, 160, 0)}, colours)

    def test_machine_by_direction_with_shadow(self):
        r = self.renderer()
        e = {"n": "machine", "t": "furnace", "x": 0, "y": 0, "d": 0, "b": [-1, -1, 1, 1]}
        im = r.render(self.export([e]), 0, 0, 1, (256, 192))
        self.assertEqual(im.getpixel((128, 96)), (255, 0, 0))
        # shadow darkens the grass to the right of the body
        sx, sy = 128 + 46, 96
        g = im.getpixel((sx, sy))
        self.assertLess(g[1], 160)
        self.assertEqual(r.boxed, set())
        e["d"] = 4  # east
        im = r.render(self.export([e]), 0, 0, 1, (256, 192))
        self.assertEqual(im.getpixel((128, 96)), (0, 0, 255))

    def test_resource_stage_by_amount(self):
        r = self.renderer()
        rich = {"n": "ore", "t": "resource", "x": -2.5, "y": 0.5, "a": 5000, "b": [-3, 0, -2, 1]}
        poor = {"n": "ore", "t": "resource", "x": 2.5, "y": 0.5, "a": 10, "b": [2, 0, 3, 1]}
        im = r.render(self.export([rich, poor]), 0, 0, 1, (256, 192))
        self.assertEqual(im.getpixel((128 - 80, 96 + 16)), (90, 90, 200))
        self.assertEqual(im.getpixel((128 + 80, 96 + 16)), (40, 40, 90))

    def test_unknown_sprite_is_a_box_in_map_colour(self):
        r = self.renderer()
        e = {"n": "mystery", "t": "container", "x": 0.5, "y": 0.5, "b": [0, 0, 1, 1]}
        im = r.render(self.export([e]), 0, 0, 1, (256, 192))
        self.assertEqual(im.getpixel((128 + 16, 96 + 16)), (229, 153, 25))
        self.assertIn("mystery", r.boxed)

    def test_map_style(self):
        e = {"n": "machine", "t": "furnace", "x": 0, "y": 0, "d": 0, "b": [-1, -1, 1, 1]}
        im = self.renderer().render(self.export([e]), 0, 0, 0.25, (64, 48), style="map")
        self.assertEqual(im.getpixel((32, 24)), (255, 0, 0))
        self.assertEqual(im.getpixel((2, 2)), (25, 127, 25))

    def test_map_has_no_seams_at_fractional_zoom(self):
        ex = self.export([])
        im = self.renderer().render(ex, 0, 0, 0.05 * 7, (60, 40), style="map")
        inside = {im.getpixel((x, y)) for x in range(20, 40) for y in range(14, 26)}
        self.assertEqual(inside, {(25, 127, 25)})

    def test_frames(self):
        s = {"filename": "a.png", "size": 10, "frame_count": 4, "line_length": 2}
        self.assertEqual(render._frame(s, 3), ("a.png", 10, 10, 10, 10))
        s = {"filenames": ["a.png", "b.png"], "size": 10, "line_length": 2, "lines_per_file": 1}
        self.assertEqual(render._frame(s, 3), ("b.png", 10, 0, 10, 10))
        s = {"stripes": [{"filename": "a.png", "width_in_frames": 2, "height_in_frames": 1},
                         {"filename": "b.png", "width_in_frames": 2, "height_in_frames": 1}], "size": 10}
        self.assertEqual(render._frame(s, 2), ("b.png", 0, 0, 10, 10))


if __name__ == "__main__":
    unittest.main()
