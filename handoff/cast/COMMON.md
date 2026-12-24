# The cast: rules for everyone who works on it

Read `handoff/swarm/COMMON.md` first (the game, how parts fit, how to check, style, saving); its table of owners is out of date,
your brief says what is yours. Then `decisions.md`, `mistakes.md` and `uncertainties.md`.

The person sent a woman they like: Joan, `godot/models/joan.glb`, built by the scripts in `tools/people/joan/src/`. Everyone else gets a body
like hers. Their words: "keep the style coherent, visible muscle, fit, so on (but also a couple older folks ... the shopkeeper in his 20s and
more dandy". No MakeHuman and no other ready-made human, rig or skin.

## Every figure
- `godot/models/<name>.glb`. Meshes `<Name>_LOD0`, `_LOD1`, `_LOD2` (from 0, 12 and 35 m): 6,000 to 9,000 triangles, about 1,500, about 400.
  What comes off in warm weather is a mesh of its own, `<Name>_coat_LOD0` to `_LOD2`, counted in that sum, with the shirt or shift whole
  underneath. Off by default is wrong: the game hides it.
- Joan's 24 bones by the same names, faces +Z in the file, feet at the origin, metres. One material, one 1024 set (albedo, normal, ORM),
  under 2.5 MB. Shapes on LOD0: `blink`, `mouth_open`, `smile`. Animations: `idle`, `walk`, `talk`.
- `walk` covers about 1.4 m in a second (Joan's first walk was 0.72). The true number goes in `godot/models/figures.json` as `{"joan": {"walk": 1.4}}`.
  Feet slide less than 3 cm a step.
- Nothing pokes through in any animation, nor with an arm lifted level, a knee bent to 80 degrees or the head turned 50 degrees: the
  game does that to them.

## What good is
1 silhouette. 2 proportion. 3 a skull under the face. 4 living eyes with lids. 5 mouth and nose with form. 6 nothing symmetrical. 7 anatomy that
flows, with muscle where the work puts it: forearms, neck, calves, shoulders under the shirt. 8 a face that is thinking something. 9 clothes that
hang from where they are held, with thick edges. 10 painted surface, muted natural dyes, wear where it would be. 11 hair in shaped locks.
12 weight over the standing leg. 13 a clean mesh. 14 good from every side, near and far, in sun and shade.
Score every picture from 1 to 10 on each, as a harsh art director. Fix the lowest first. Done means every point at least 8, and looking like
they belong beside Joan: same amount of detail, same paint, same light, same kind of face. Nobody is a copy of anybody.
Early spring is raw and cold: coats and shawls over working clothes. By hay time the coat is off, sleeves rolled, collar open.

## Tools
`python3` here has bpy, numpy, scipy and Pillow. Four cores are shared by several agents: small quick pictures while you work (400 px, 16 samples),
full ones only at the end, one render at a time, `nice -n 10`. Your scratch folder is `/tmp/claude-0/s/448588256847/scratchpad/cast/<name>`.
