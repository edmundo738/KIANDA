# Protagonist visual prototype

`art/source/hero_turnaround_reference.jpg` is the four-pose turnaround supplied by the project owner (front, back, profile right, profile left). The four PNGs here are transparent-background crops of those poses, used to exercise the 3D billboard pipeline; they are not a claim that the final art or animation is complete.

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

The source image is retained so the cutouts can be regenerated or replaced under the owner's art direction.
