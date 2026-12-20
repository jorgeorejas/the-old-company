"""CLI: python -m tools.factorio start|stop|lua|mod-lua|tick|status|save|log|maps"""
import json
import sys

from .server import REPO, Factorio, FactorioError, place_maps

USAGE = """usage: python -m tools.factorio <command>
  start [debug|act1|signals|mod/scenario]   start the private headless server (default: debug)
  start --save FILE.zip             start it from a save
  stop                              stop it
  lua "<code>"                      run Lua in the game (use rcon.print; '=expr' prints a value)
  mod-lua "<code>"                  the same inside the mod (its storage)
  tick N                            advance N ticks as fast as possible, then pause
  resume                            unpause, normal speed
  status                            tick, ruin states, radio
  save NAME                         save to the private saves folder
  log [N] [REGEX]                   last lines of the server logs
  maps                              put the Valley map into the test scenarios (act-1-debug...)
                                    (every test does it; this is for a checkout no test has run in)
  screens [SHOT...] [--at NAME=X,Y[@ZOOM]]... [--setup LUA] [--map] [--client] [--gui] [--branch B] [--save FILE] [--keep]
          [--res WxH] [--no-alt] [--locale L] [--full] [--no-aa]   (text judging: real client)
                                    pictures of the game: no shots = the whole Act I set
                                    (before/after each ruin, capsule) plus a contact sheet;
                                    shots: capsule-before, washery-before, washery-after, ..., radio.
                                    Drawn without any window from the game's sprites; --map draws the
                                    map view instead. --client (and --gui, radio) use a real client.
  render-why ENTITY...              how the drawings draw these entities (graphics keys, layers, files)
  dump-data                         refresh the cached data.raw dump the drawings use"""


def main(argv):
    if not argv:
        print(USAGE)
        return 2
    cmd, rest = argv[0], argv[1:]
    try:
        if cmd == "start":
            if rest[:1] == ["--save"]:
                f = Factorio.start(save=rest[1])
            else:
                f = Factorio.start(rest[0] if rest else "debug")
            print(json.dumps(f.status(), indent=1))
        elif cmd == "maps":
            done = place_maps()
            for t in done:
                print(t.relative_to(REPO), "(link)" if t.is_symlink() else "(copy)")
            print(f"{len(done)} placed" if done else "all in place")
        elif cmd == "stop":
            f = Factorio.running()
            if f:
                f.stop()
                print("stopped")
            else:
                print("not running")
        elif cmd in ("lua", "mod-lua"):
            print(Factorio.get().lua(" ".join(rest), mod=cmd == "mod-lua"))
        elif cmd == "tick":
            print(Factorio.get().run_ticks(int(rest[0])))
        elif cmd == "resume":
            Factorio.get().resume()
        elif cmd == "status":
            print(json.dumps(Factorio.get().status(), indent=1))
        elif cmd == "save":
            print(Factorio.get().save(rest[0])[0])
        elif cmd == "log":
            n = int(rest[0]) if rest else 50
            f = Factorio.running() or Factorio({"source": "", "pid": 0})
            print(f.tail(n, rest[1] if len(rest) > 1 else None))
        elif cmd == "screens":
            from . import screens
            names, targets, opts = [], [], {}
            i = 0
            while i < len(rest):
                a = rest[i]
                if a == "--at":
                    targets.append(rest[i + 1]); i += 1
                elif a in ("--setup", "--branch", "--save", "--res", "--locale"):
                    opts[a[2:]] = rest[i + 1]; i += 1
                elif a in ("--gui", "--keep", "--client", "--full"):
                    opts[a[2:]] = True
                elif a == "--no-alt":
                    opts["alt"] = False
                elif a == "--no-aa":
                    opts["aa"] = False
                elif a == "--map":
                    opts["style"] = "map"
                else:
                    names.append(a)
                i += 1
            if "branch" in opts:
                opts["out_branch"] = opts.pop("branch")
            print(json.dumps(screens.run(names=names, targets=targets, **opts), indent=1))
        elif cmd == "render-why":
            from . import render
            r = render.renderer()
            print(json.dumps([r.why(n) for n in rest], indent=1))
        elif cmd == "dump-data":
            from . import render
            raw = render.data_raw(refresh=True)
            print(f"{sum(len(v) for v in raw.values() if isinstance(v, dict))} prototypes, "
                  f"{raw.get('_meta', {}).get('dump_seconds')} s")
        else:
            print(USAGE)
            return 2
    except FactorioError as e:
        print(f"error: {e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
