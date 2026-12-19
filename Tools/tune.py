#!/usr/bin/env python3
"""Searches Core/Tuning.swift's numbers for the set that best meets the lab's targets.

  python3 Tools/tune.py long            tune the Long Watch (Tools/Lab.swift, struct Vigil)
  python3 Tools/tune.py roads           tune the campaign roads (struct Score)
  python3 Tools/tune.py long --trials 80 --seeds 2 --out Tools/tuning-long.json

Each trial writes a tuning file, plays a set of headless watches with `Tools/lab.sh --score` and
reads back one score: the summed distance from every target, so lower is better. With Optuna
installed (`pip install optuna`) the search uses its samplers and keeps a study in .build/tune.db
that a later run on the same rules, roster and seed count resumes. Without it, a seeded random search followed by a local
refinement of the best point does the same job with no dependencies.

The best set is written as JSON. Try it with `Tools/lab.sh --long --tuning <file>`, and when it
holds up over more seeds, copy its numbers into the defaults in Core/Tuning.swift.
"""
import argparse, json, os, random, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# name -> (path into the tuning JSON, low, high, integer?)
SPACES = {
    "long": {
        "linear": (("march", "linear"), 0.05, 0.45, False),
        "square": (("march", "square"), 0.0, 0.04, False),
        "cube": (("march", "cube"), 0.0, 0.002, False),
        "scale": (("march", "scale"), 0.6, 1.5, False),
        "abbey": (("march", "lands", 1), 0.5, 1.2, False),
        "vault": (("march", "lands", 2), 0.5, 1.3, False),
        "vaultCrowd": (("march", "crowd", 2), 0.6, 1.0, False),
        "boss2": (("march", "boss", 1), 1.0, 3.0, False),
        "boss3": (("march", "boss", 2), 1.0, 4.0, False),
        "boss4": (("march", "boss", 3), 1.5, 6.0, False),
        "eliteHealth": (("march", "eliteHealth"), 1.1, 2.2, False),
        "waveCap": (("march", "waveCap"), 20, 28, True),
        "elderMight": (("march", "elderMight"), 1.3, 2.0, False),
        "haste": (("march", "haste"), 0.0, 0.03, False),
        "grit": (("march", "grit"), 0.0, 0.03, False),
        "gritCap": (("march", "gritCap"), 0.2, 0.8, False),
        "songFade": (("march", "songFade"), 0.0, 0.2, False),
    },
    "roads": {
        "linear": (("roads", "linear"), 0.06, 0.16, False),
        "square": (("roads", "square"), 0.008, 0.02, False),
        "scale": (("roads", "scale"), 1.0, 1.4, False),
        "clear": (("economy", "clear"), 45, 70, True),
        "supplies": (("economy", "supplies"), 15, 40, True),
    },
}
LAB = {
    "long": ["--long", "--bots", "Rush,Bell,Staff,Splash,Economy,Beginner"],
    "roads": ["--kits", "fresh,geared", "--bots", "Rush,Bell,Splash,Economy,Beginner"],
}


def defaults():
    out = subprocess.run([os.path.join(ROOT, "Tools/lab.sh"), "--defaults"], capture_output=True, text=True, check=True)
    return json.loads(out.stdout)


def put(doc, path, value):
    node = doc
    for key in path[:-1]:
        node = node.setdefault(key, {}) if isinstance(key, str) else node[key]
    node[path[-1]] = value


def overlay(space, point, base):
    doc = {}
    for name, value in point.items():
        path = space[name][0]
        if any(isinstance(k, int) for k in path):
            # Arrays are replaced whole, so start from the default array.
            head = path[: next(i for i, k in enumerate(path) if isinstance(k, int))]
            node, src = doc, base
            for key in head[:-1]:
                node, src = node.setdefault(key, {}), src[key]
            node.setdefault(head[-1], list(src[head[-1]]))
        put(doc, path, value)
    return doc


def evaluate(mode, space, point, base, seeds, first=0):
    doc = overlay(space, point, base)
    with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as f:
        json.dump(doc, f)
    try:
        out = subprocess.run(
            # Through lab.sh, so an edit to the rules mid-search is never scored with a stale lab.
            [os.path.join(ROOT, "Tools/lab.sh"), *LAB[mode], "--runs", str(seeds), "--seed-base", str(first), "--score",
             "--tuning", f.name],
            capture_output=True, text=True, timeout=1800)
    finally:
        os.unlink(f.name)
    line = next((l for l in out.stdout.splitlines() if l.startswith("score ")), None)
    if line is None and out.stdout.startswith("Can't read"):
        # The game refused these numbers. That is a point outside the space, not a broken lab.
        return float("inf"), "refused: " + out.stdout.strip().split(": ", 1)[-1]
    if line is None or out.returncode != 0:
        raise RuntimeError(out.stdout + out.stderr)
    return float(line.split()[1]), line


def leaves(node, path=()):
    """Every number in a tuning file, with its path."""
    if isinstance(node, dict):
        for key, value in node.items():
            yield from leaves(value, path + (key,))
    elif isinstance(node, list):
        for k, value in enumerate(node):
            yield from leaves(value, path + (k,))
    else:
        yield path, node


def at(doc, path):
    try:
        for key in path:
            doc = doc[key]
        return doc
    except (KeyError, IndexError, TypeError):
        return None


def stamp(mode, seeds):
    """What a stored study's scores depend on: the rules, the lab, the roster and the seed count."""
    import glob, hashlib
    h = hashlib.sha1(repr((mode, seeds, sorted(SPACES[mode].items()), LAB[mode])).encode())
    for file in sorted(glob.glob(os.path.join(ROOT, "Core/*.swift"))) + [os.path.join(ROOT, "Tools/Lab.swift")]:
        with open(file, "rb") as f:
            h.update(f.read())
    return h.hexdigest()[:10]


def sampler(optuna, seed):
    """A Gaussian process suits a noisy score and a budget of a few hundred trials. It needs torch
    and scipy; without them the TPE sampler, which needs nothing extra, takes over."""
    try:
        return optuna.samplers.GPSampler(seed=seed)
    except Exception:
        return optuna.samplers.TPESampler(seed=seed)


def draw(space, rng):
    return {n: (rng.randint(int(lo), int(hi)) if whole else round(rng.uniform(lo, hi), 5))
            for n, (_, lo, hi, whole) in space.items()}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("mode", choices=sorted(SPACES))
    ap.add_argument("--trials", type=int, default=40)
    ap.add_argument("--seeds", type=int, default=1)
    ap.add_argument("--seed-base", type=int, default=0,
                    help="first watch seed; confirm the result on seeds the search never played")
    ap.add_argument("--seed", type=int, default=7)
    ap.add_argument("--out", default=None)
    ap.add_argument("--start", nargs="*", default=[])
    ap.add_argument("--explore", type=float, default=0.4,
                    help="share of trials drawn at random before refining the best; lower it when --start is already good")
    args = ap.parse_args()
    space = SPACES[args.mode]
    subprocess.run([os.path.join(ROOT, "Tools/lab.sh"), "--defaults"], capture_output=True, check=True)  # builds the lab
    base = defaults()
    out = args.out or os.path.join(ROOT, f"Tools/tuning-{args.mode}.json")
    best = (float("inf"), None, "")

    def trial(point, tag):
        nonlocal best
        score, line = evaluate(args.mode, space, point, base, args.seeds, args.seed_base)
        mark = ""
        if score < best[0]:
            best = (score, dict(point), line)
            with open(out, "w") as f:
                json.dump(overlay(space, point, base), f, indent=2, sort_keys=True)
            mark = "  *"
        print(f"{tag:>10} {line}{mark}", flush=True)
        return score

    start, moved = {}, []
    for n, (path, lo, hi, whole) in space.items():
        node = base
        for key in path:
            node = node[key]
        start[n] = min(hi, max(lo, node))
        if start[n] != node:
            moved.append(n)
    # A default outside the search space is pulled to its edge, so this trial is not the defaults.
    trial(start, "clamped" if moved else "defaults")
    if moved:
        print("  defaults outside the space, pulled in: " + ", ".join(moved), flush=True)
    # Earlier candidates can seed the search: --start a.json b.json
    for file in args.start:
        with open(file) as f:
            seed = json.load(f)
        point = dict(start)
        for n, (path, lo, hi, whole) in space.items():
            node = seed
            try:
                for key in path:
                    node = node[key]
            except (KeyError, IndexError, TypeError):
                continue
            point[n] = min(hi, max(lo, node))
        # Only numbers in the search space carry over. Say what the file holds that doesn't.
        known = {path for path, *_ in space.values()}
        extra = sorted(".".join(map(str, path)) for path, value in leaves(seed)
                       if path not in known and value != at(base, path))
        if extra:
            print(f"  {os.path.basename(file)}: not searched, left at the defaults: " + ", ".join(extra), flush=True)
        trial(point, "start")

    try:
        import optuna
    except ImportError:
        optuna = None
    if optuna:
        optuna.logging.set_verbosity(optuna.logging.WARNING)
        os.makedirs(os.path.join(ROOT, ".build"), exist_ok=True)
        study = optuna.create_study(
            # Scores from other rules, rosters or seed counts must not steer this search.
            study_name=f"{args.mode}-{stamp(args.mode, (args.seeds, args.seed_base))}", storage="sqlite:///" + os.path.join(ROOT, ".build/tune.db"), load_if_exists=True,
            sampler=sampler(optuna, args.seed))
        study.enqueue_trial(start)

        def objective(t):
            point = {n: (t.suggest_int(n, int(lo), int(hi)) if whole else t.suggest_float(n, lo, hi))
                     for n, (_, lo, hi, whole) in space.items()}
            return trial(point, f"optuna {t.number}")

        study.optimize(objective, n_trials=args.trials)
    else:
        rng = random.Random(args.seed)
        wide = max(1, round(args.trials * args.explore))
        for k in range(wide):
            trial(draw(space, rng), f"random {k}")
        # Local refinement: nudge one or two numbers of the best point, shrinking the step as it goes.
        for k in range(args.trials - wide):
            step = 0.25 * (1 - k / max(1, args.trials - wide)) + 0.04
            if best[1] is None:
                # Every trial so far was refused: there is nothing to refine, so keep drawing.
                trial(draw(space, rng), f"random {wide + k}")
                continue
            point = dict(best[1])
            for n in rng.sample(sorted(space), rng.choice([1, 1, 2, 3])):
                _, lo, hi, whole = space[n]
                v = point[n] + rng.gauss(0, step) * (hi - lo)
                v = min(hi, max(lo, v))
                point[n] = int(round(v)) if whole else round(v, 5)
            trial(point, f"refine {k}")
    print(f"\nbest {best[2]}\n{json.dumps(best[1], sort_keys=True)}\nwritten to {out}")


if __name__ == "__main__":
    main()
