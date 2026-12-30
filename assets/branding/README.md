# Authentication asset provenance

- cow-mascot.png: original image X1 (xref 92) and soft mask (xref 87), extracted losslessly from `Figma/01 Splash.pdf`. RGBA, 544 x 452. The same artwork is embedded in screens 02/03. No generated substitute or screen background.
- google-g.png: unchanged 80 x 80 central mark cropped from Google's official 4x Android/Web light square icon (160 x 160), downloaded 2026-12-27 from https://developers.google.com/static/identity/images/signin-assets.zip. Button text and interaction are Flutter widgets. Guidelines: https://developers.google.com/identity/branding-guidelines.
- Login brand mark: original mascot clipped into a real 72-point Flutter rounded blue container using the PDF geometry; no screenshot used.

Font limitation: all inspected authentication PDFs and component sheets use unnamed Type 3 glyph resources. There is no identifiable family name or usable TTF/OTF. The existing platform font remains a documented temporary fallback. Obtain original font family, weights (regular, medium, semibold, bold), license and font files from Figma before claiming pixel-perfect typography.
