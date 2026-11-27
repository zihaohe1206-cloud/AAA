# Caption rules for Z-Image Turbo

Condensed from the prompt-upsampler system prompt in ComfyUI's official FLUX.3 klein template (full text: `upsampler_flux3_template.txt`). The round-1 captions in `experiments/image-gen/prompts/set1.json` were written this way and won 14:2 and 15:1 over the short requests in blind judging.

- Keep everything the user asked for: subjects, counts, attributes, positions, style, wording. Do not swap, drop or narrow anything. Decide every open choice yourself, once, with no alternatives and no hedging.
- No style given: write a real photograph and open with the medium ("Full-color outdoor photograph, ...", "Studio photograph, ...", "Close-up photograph, ..."). Add a few ordinary, imperfect details from the scene itself (chipped paint, a crate, worn boots) instead of a stock-photo ideal. Add depth of field or bokeh only if asked or implied.
- Order: medium and style, then scene, lighting and camera position, then subjects with concrete colors, materials and state, then background (about a sixth of the text).
- Make the layout reconstructable: frame-left, frame-right, foreground, midground, background, upper, lower; relations such as holds, faces, behind. Describe up to about ten instances one by one; beyond that, give the exact count and arrangement.
- Every person in focus gets ethnicity, gender, age range, skin tone, hair and clothing.
- Text in the image: put every wording verbatim in double quotes, in its own language and script, with typography, color and placement. Z-Image renders Chinese and English correctly. Prefer printed or block lettering for Latin text; casual handwriting styles can turn capital I into a dotted lowercase i (seen in the 2026-11-27 smoke test).
- Be definite and physical: no "beautiful", "masterpiece", "8k", no mood sentence at the end; turn moods into visible facts (light, weather, posture).
- English prose, 100 to 350 words.
