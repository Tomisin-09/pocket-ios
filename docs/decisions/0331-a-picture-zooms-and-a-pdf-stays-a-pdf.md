# ADR 0331 — A picture zooms, and a PDF stays a PDF

- **Status:** Accepted. Built on `pocket-500-references-pdf-and-zoom`.
- **Date:** 2026-12-03
- **Amends:** ADR 0167 — phase 2 decided *"The picture viewer does not zoom; the PDF viewer does."* D2
  reverses that for pictures. The 2048 px cap on a stored picture, and every other phase 2 decision,
  stands. D1 fixes a bug against 0167's *"stored whole"* for PDFs; that rule was right and stands.
- **Relates to:** `docs/research/feasibility-tab-to-fretboard.md` (Phase T3, tab OCR, still not
  planned; zoom isn't a step towards it)
- **Schema:** none. A reference's `kindRaw` and file are written as before.

## Context

Tomisin's phone notes on 2026-12-02 asked to zoom into references. The one that didn't zoom,
*Minor Formations 1-4* on two exercises, turned out to be a picture, and pictures were kept from zooming
on purpose by ADR 0167. Its reasons: a picture is glanced at beside the thing being practised, and a
pinch-zoom picture reader would be the first step towards reading a tab out of a photo.

Neither held up in use. The picture was a page of tab, which can't be read at card size on a phone.
Zooming is how a person reads it, which has nothing to do with the app reading it.

The picture was 595 × 842 pixels. That is an A4 page measured in PDF points, and Tomisin had attached the
original PDF. So a second problem was underneath: **every PDF was being stored as a picture of its first
page.**

`ReferenceAttachmentStore.resolve` asked *"is this an image?"* first, by trying the ImageIO downscale.
ImageIO reads PDFs: given one, it draws page one at 72 dpi. So every PDF with a page came back as a
JPEG, and the later PDF check was never reached. The unit test said exactly the right thing (*"not
flattened to a picture of page one"*), but its fixture was a PDF with no pages, which is the one kind
ImageIO can't draw, so it passed. The manual's *"Nothing is flattened or dropped"* was false for every
PDF a player had attached.

## Decision

### D1. A PDF is identified before an image

`resolve` checks for `%PDF-` first, within the first 1,024 bytes, which is where PDF readers look. A
PDF goes to the PDF branch: it keeps its size cap and is stored byte for byte. Only then are the bytes
offered to ImageIO. The order is the fix, and the code says so where it happens.

The downscale itself is unchanged. A list row's thumbnail of a PDF still draws page one, and that's
correct for a thumbnail.

The fixture is now a real two-page A4 PDF. The test first checks that ImageIO *can* draw it. Without
that, the test can't fail, which is how the original bug got through.

**PDFs attached before this fix stay pictures.** The original bytes were never kept, so there's nothing
to recover them from. The CHANGELOG tells players to attach the PDF again.

### D2. A picture zooms

The picture viewer pinches to zoom, from fitted-whole up to 4×. A double tap zooms in 2.5× at the spot
tapped, and a second double tap goes back out. `UIScrollView` does the zooming, because it already
provides zoom about the fingers, bounce at the limits, panning and momentum. The double tap's
arithmetic is pure `ImageZoom`, and unit-tested.

The picture now takes the viewer's full height, so any note sits above it, as it does for a PDF.

**The 2048 px cap stays** (Tomisin, 2026-12-03). A phone screenshot is stored at its own size, which is
as sharp as zooming into it can get. A page that has to stay sharp at any zoom should be attached as a
PDF, and D1 means a PDF now stays one. Zoom past a picture's own pixels goes soft. That's accepted,
because the aim is to read a fret number, not to keep it crisp.

## Consequences

- *Minor Formations 1-4* zooms after this, but softly: it's 595 px wide. Attaching the PDF again gives
  every page, sharp at any zoom.
- The in-app picker (`ReferenceAttachmentPresentation`) and the share extension's inbox
  (`ShareInboxDrain`) both store through `ReferenceLinkStore.addAttachment` → `adopt` → `resolve`, so a
  PDF chosen in the app and one shared in from Files or Safari are fixed by the same change.
- Pictures have no new data and no new permission.

## Verification

- `ReferenceAttachmentStoreTests`: a real PDF is kept as a PDF; a PDF claimed as a JPEG is still a PDF;
  the header counts within 1,024 bytes and not past it; an oversize PDF is refused as too large.
  `ImageZoomTests`: the double tap's rect and direction.
- Not yet: a device check that a PDF from Files arrives as a PDF and pages, and that a picture pinches
  and double-taps.
