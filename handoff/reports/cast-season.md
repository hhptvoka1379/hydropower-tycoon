# season: cold spring into hay time

**What is there.** `weather.season` is 0 on day 1 and 1 from day 6, a fifth more each day, and changes only with `tale.day`. `weather.warmth()` is that
with the hour on top: 0 on the first morning, 1 at noon in hay time, 0.95 at its coldest then. For coats use `warmth()` with some slack, as noon is up to 0.12 above dawn.
- **Light.** The table by the hour is now hay time's, a little warmer. Early in the year the sun stands lower and is whiter, dawn comes later and dusk sooner,
  the sky has more high cloud, and the mist is thicker and lies until about half past ten (hay time: nine). Noon on day 1 is as clear as before.
- **Trees.** Bare twigs with buds on day 1, willow and thorn green first, then elm and alder, oak and ash last. Blackthorn flowers on the bare twig from day 1, apple from day 2 to 5. Yew never changes.
- **Hedges** are brown and lower, with white in them. **Grass** is pale and laid flat, then stands up; hay is waist high at most and ripe at the top, with sorrel, knapweed
  and ragged robin among the cowslips. **Corn** goes from a hand high to the knee.
- **Breath** at dawn and dusk on days 1 to 3, people within 20 m and Juno. **Midges** over the banks on warm evenings.
- **Mown.** From day 6 the dry meadow's grass is cut as far as cottage.gd's swathes have come, so they lie on stubble.
- Parched and drowned meadows heal as before, under all this.

**How.** Nothing is sown or built again on a new day. The alpha of each tuft's and spray's colour says what it is (`SORT`, `LEAF`, `BLOOM` in `land.gd`), and `land.ripen()` hands one
number to the few materials. A new plant needs only the right alpha; 1 means it is green all the year. Any material from `land._paint()` follows by itself.

**Cost**, five views, days 1 and 7, against the commit before:
- Triangles and draw calls within 3 per cent of before in every view (mostly the same). Breath and midges are one draw each, and none when there are none.
- A new day: one uniform on each of a handful of materials. Grass and leaves: a few more sums at each corner, half of them skipped from day 6.
- The mist now runs from 9.2 to about 10.6 on day 1 (less each day). It is the only real cost: 0.6 ms of 7.5 on the Vega in `air.md`, and no more than it already costs at six.
- Frame times in software here were too noisy, with others at work, to say more than "no clear difference". **Not measured on a real graphics card.**

**Pictures** were taken with the real renderer (Forward+ in software, `mesa-vulkan-drivers`), so mist and light are true: `cast-season-jam.jpg`, `cast-season-meadow.jpg` (days 1, 4, 7, 10 down; dawn, noon,
dusk across). More: `tests/look_season.gd`. Checks: `run.sh season` (15 ok), and jam, body, tour, valley, far, channels, days all pass.

**Not right, or not known.**
- Breath sits where today's heads are. If the new figures have another height or `look` means something else, change `nose` in `weather._small`.
- Bramble in the thickets and the hazel by the cottage are green all the year; their files are not mine.
- Bare woods far off are brown shapes, not a haze of twigs. The oldest fault stays: the sky's streaks bend into rings overhead.
- The change shows only between days. Somebody awake at 20.4 sees it at the same moment as night turns to morning.

**Requests.** `ground.gdshader` is not mine, so `land.gd` (`WINTRY`, `_wintry`) puts the pale grass into it as it loads, as `LEAFY` does for trees. It looks for the line `grass *= 0.32 + 0.95 * g.r;`:
whoever changes that line should move the season into the shader itself.
