# Protagonist visual prototype

`art/source/hero_turnaround_reference.jpg` is the four-pose turnaround supplied by the project owner (front, back, profile right, profile left). The four PNGs here are transparent-background crops of those poses, used to exercise the 3D billboard pipeline; they are not a claim that the final art or animation is complete. The grey page was removed with edge-connected neutral-background flood fill by `tools/art/extract_hero_alpha.py` (requires Pillow); this preserves isolated pale highlights inside the silhouette.

## Eight-way view mapping

Facing is quantized camera-relative into eight sectors (`north`, `northeast`, `east`, `southeast`, `south`, `southwest`, `west`, `northwest`). The supplied reference has only four unique views, so current diagonal idle slots temporarily reuse the nearest cardinal/profile pose:

| Direction slot | Current image |
| --- | --- |
| north | front |
| northeast | front |
| east | profile_right |
| southeast | profile_right |
| south | back |
| southwest | back |
| west | profile_left |
| northwest | profile_left |

The controller supports adding eight distinct views later by replacing the diagonal frames in `directional_frames.tres`. There is no walk-cycle art in the reference: while moving, the renderer safely holds the matching idle pose rather than pretending the single still image is a walk animation. Add walk frames when a real animation set has been rendered and reviewed.

The source image is retained so the cutouts can be regenerated or replaced under the owner's art direction. Rebuild the edge-connected alpha masks with `python tools/art/extract_hero_alpha.py` (Pillow required).

## Current character animation pass

`tools/art/build_character_sequences.py` derives six pixel-aligned front-view walk frames by separating and rotating the supplied leg cutouts around fixed hip pivots, and four spear-thrust keyframes with a drawn forward spear. It also rebuilds `directional_frames.tres`; run it after changing the front cutout. In game, `AnimatedSprite3D` remains `BILLBOARD_FIXED_Y`, plays `walk_north` while moving toward the camera, and `attack_north` during the spear active frame. Other angles safely fall back to their authored still views until matching sequences are made. These are procedural interim motion frames, not hand-painted final animation; inspect their edges/foot sliding and replace them under the owner's art direction.
