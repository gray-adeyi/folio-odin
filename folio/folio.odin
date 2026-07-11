/*
 * Folio C ABI — PDF generation library
 * https://github.com/carlos7ags/folio
 * Apache 2.0 License
 *
 * MEMORY OWNERSHIP RULES
 * ----------------------
 * 1. All objects are opaque uint64_t handles. The library owns the memory.
 *    Every folio_*_new() / folio_*_load() has a matching folio_*_free().
 *
 * 2. Strings passed TO the library (const char*) are copied immediately.
 *    The caller retains ownership and may free after the call returns.
 *
 * 3. Strings returned FROM the library:
 *    - folio_version(): persistent pointer, do NOT free.
 *    - folio_last_error(): returns a fresh copy owned by the CALLER; release
 *      it with folio_string_free(). Returns NULL when no error is set.
 *    - All other string data is returned as buffer handles (see below).
 *
 * 4. Buffer handles (folio_buffer_data / folio_buffer_len / folio_buffer_free):
 *    The library allocates the buffer; the caller MUST call folio_buffer_free()
 *    when done. The data pointer is valid until folio_buffer_free() is called.
 *    For buffers that can exceed 2 GiB use folio_buffer_len64; folio_buffer_len
 *    saturates at INT32_MAX and sets the last error.
 *
 * 5. Array arguments (pointer + count): the pointer must reference at least
 *    `count` elements, valid for the duration of the call; the library reads,
 *    never retains, them. count must be in [0, 1048576]; larger counts are
 *    rejected with FOLIO_ERR_ARG (or a 0 handle) and set the last error.
 *    A NULL pointer with count > 0 is rejected the same way.
 *
 * ERROR CONVENTION
 * ----------------
 * Functions returning int32_t: 0 = success, negative = error.
 * Call folio_last_error() for the human-readable message.
 *
 * THREAD SAFETY
 * -------------
 * The library is NOT thread-safe. All calls must be serialized.
 * A single-threaded wrapper is recommended for multi-threaded applications.
 */
package folio

when ODIN_OS == .Windows && ODIN_ARCH == .amd64 {
	foreign import lib "libs/folio-windows-x86_64.dll"
} else when ODIN_OS == .Linux && ODIN_ARCH == .arm64 {
	foreign import lib "libs/libfolio-linux-aarch64.so"
} else when ODIN_OS == .Linux && ODIN_ARCH == .amd64 {
	foreign import lib "libs/libfolio-linux-x86_64.so"
} else when ODIN_OS == .Darwin  && ODIN_ARCH == .arm64 {
	foreign import lib "libs/libfolio-macos-aarch64.dylib"
} else when ODIN_OS == .Darwin && ODIN_ARCH == .amd64 {
	foreign import lib "libs/libfolio-macos-x86_64.dylib"
}


/* ── Error codes ───────────────────────────────────────────────────── */
OK           :: 0
ERR_HANDLE   :: -1   /* invalid or expired handle */
ERR_ARG      :: -2      /* invalid argument (NULL, out of range) */
ERR_IO       :: -3       /* file I/O error */
ERR_PDF      :: -4      /* PDF generation/parsing error */
ERR_TYPE     :: -5     /* handle type mismatch */
ERR_INTERNAL :: -6 /* unexpected internal error */

Align :: enum int {
	/* ── Enums ─────────────────────────────────────────────────────────── */
	
	/* Text alignment (layout.Align) */
	LEFT    = 0,
	CENTER  = 1,
	RIGHT   = 2,
	JUSTIFY = 3,
}

Vertical_Align :: enum int {
	/* Vertical alignment (layout.VAlign) */
	TOP    = 0,
	MIDDLE = 1,
	BOTTOM = 2,
}

Heading_Level :: enum int {
	/* Heading levels (layout.HeadingLevel) */
	H1 = 1,
	H2 = 2,
	H3 = 3,
	H4 = 4,
	H5 = 5,
	H6 = 6,
}

List_Style :: enum int {
	/* List styles (layout.ListStyle) */
	BULLET      = 0,
	DECIMAL     = 1,
	LOWER_ALPHA = 2,
	UPPER_ALPHA = 3,
	LOWER_ROMAN = 4,
	UPPER_ROMAN = 5,
}

Pdf_A_Level :: enum int {
	/* PDF/A levels (document.PdfALevel) */
	LEVEL2B = 0,
	LEVEL2U = 1,
	LEVEL2A = 2,
	LEVEL3B = 3,
	LEVEL1B = 4,
	LEVEL1A = 5,
	LEVEL3A = 6, /* ISO 19005-3:2012 Level A */
	LEVEL4  = 7, /* ISO 19005-4:2020 base, PDF 2.0 */
	LEVEL4F = 8, /* ISO 19005-4:2020 with files */
	LEVEL4E = 9, /* ISO 19005-4:2020 engineering */
}

Encryption_Algorithm :: enum int {
	/* Encryption algorithms (document.EncryptionAlgorithm) */
	RC4_128 = 0,
	AES_128 = 1,
	AES_256 = 2,
}

/* Encryption permissions (ISO 32000 Table 22, combine with |) */
PERM_PRINT          :: (1<<2)      /* bit 3: print */
PERM_MODIFY         :: (1<<3)     /* bit 4: modify contents */
PERM_EXTRACT        :: (1<<4)    /* bit 5: copy/extract text */
PERM_ANNOTATE       :: (1<<5)   /* bit 6: annotations, fill forms */
PERM_FILL_FORMS     :: (1<<8)  /* bit 9: fill form fields */
PERM_EXTRACT_ACCESS                                              :: (1<<9)
PERM_ASSEMBLE       :: (1<<10)   /* bit 11: insert/rotate/delete pages */
PERM_PRINT_HIGH     :: (1<<11) /* bit 12: high-quality print */
PERM_ALL            :: 0x0F3C

Ecc_Level :: enum int {
	/* QR error correction levels (barcode.ECCLevel) */
	L = 0, /* 7% recovery */
	M = 1, /* 15% recovery */
	Q = 2, /* 25% recovery */
	H = 3, /* 30% recovery */
}

Flex_Wrap :: enum int {
	/* Flex direction (layout.FlexDirection) */
	ROW    = 0,
	COLUMN = 1,

	/* Flex wrap (layout.FlexWrap) */
	NOWRAP = 0,
	WRAP   = 1,
}

Justify_Content :: enum int {
	/* Flex justify-content (layout.JustifyContent) */
	START         = 0,
	END           = 1,
	CENTER        = 2,
	SPACE_BETWEEN = 3,
	SPACE_AROUND  = 4,
	SPACE_EVENLY  = 5,
}

Align_Items :: enum int {
	/* Flex align-items / align-self (layout.AlignItems) */
	STRETCH = 0,
	START   = 1,
	END     = 2,
	CENTER  = 3,
}

/*
* Page decorator callback. Invoked for each page during rendering.
* page_handle is a temporary handle valid only inside the callback.
*/
page_decorator_fn :: proc "c" (page_index: i32, total_pages: i32, page_handle: u64, user_data: rawptr)

/* ── WriteOptions (writer optimizer, v0.7.0) ──────────────────────── */

/* Direction values for *_set_direction setters. */
DIR_AUTO :: 0
DIR_LTR  :: 1
DIR_RTL  :: 2

/* ── TextRun builder (styled text for headings, lists) ─────────────── */

/* Decoration constants */
DECORATION_NONE          :: 0
DECORATION_UNDERLINE     :: 1
DECORATION_STRIKETHROUGH :: 2

/* ── Digital Signatures ─────────────────────────────────────────────── */

/* PAdES conformance levels (sign.PAdESLevel) */
PADES_BB   :: 0   /* B-B: basic signature */
PADES_BT   :: 1   /* B-T: + timestamp */
PADES_BLT  :: 2  /* B-LT: + revocation data */
PADES_BLTA :: 3 /* B-LTA: + document timestamp */

/* ── Grid (container) ─────────────────────────────────────────────── */

/* Grid track types: 0=px, 1=percent, 2=fr, 3=auto */
GRID_PX      :: 0
GRID_PERCENT :: 1
GRID_FR      :: 2
GRID_AUTO    :: 3

/* Float sides */
FLOAT_LEFT  :: 0
FLOAT_RIGHT :: 1

/* Tab alignment */
TAB_LEFT   :: 0
TAB_RIGHT  :: 1
TAB_CENTER :: 2

@(default_calling_convention="c", link_prefix="folio_")
foreign lib {
	/* ── Core ──────────────────────────────────────────────────────────── */
	version     :: proc() -> cstring ---
	last_error  :: proc() -> cstring ---
	string_free :: proc(s: cstring) ---

	/* ── Buffer ────────────────────────────────────────────────────────── */
	buffer_data  :: proc(buf: u64) -> rawptr ---
	buffer_len   :: proc(buf: u64 /* saturates at INT32_MAX; see folio_buffer_len64 */) -> i32 --- /* saturates at INT32_MAX; see folio_buffer_len64 */
	buffer_len64 :: proc(buf: u64) -> i64 ---
	buffer_free  :: proc(buf: u64) ---

	/* ── Document ──────────────────────────────────────────────────────── */
	document_new             :: proc(width: f64, height: f64) -> u64 ---
	document_new_letter      :: proc() -> u64 ---
	document_new_a4          :: proc() -> u64 ---
	document_free            :: proc(doc: u64) ---
	document_set_title       :: proc(doc: u64, title: cstring) -> i32 ---
	document_set_author      :: proc(doc: u64, author: cstring) -> i32 ---
	document_set_language    :: proc(doc: u64, lang: cstring) -> i32 ---
	document_set_margins     :: proc(doc: u64, top: f64, right: f64, bottom: f64, left: f64) -> i32 ---
	document_add_page        :: proc(doc: u64) -> u64 ---
	document_page_count      :: proc(doc: u64) -> i32 ---
	document_add             :: proc(doc: u64, element: u64) -> i32 ---
	document_save            :: proc(doc: u64, path: cstring) -> i32 ---
	document_write_to_buffer :: proc(doc: u64) -> u64 ---

	/* Optimizer-aware writer (v0.7.0). Pass opts=0 to use defaults. */
	document_save_with_options            :: proc(doc: u64, path: cstring, opts: u64) -> i32 ---
	document_write_to_buffer_with_options :: proc(doc: u64, opts: u64) -> u64 ---

	/* Document features */
	document_set_tagged                      :: proc(doc: u64, enabled: i32) -> i32 ---
	document_set_pdfa                        :: proc(doc: u64, level: i32) -> i32 ---
	document_set_actual_text                 :: proc(doc: u64, enabled: i32) -> i32 ---
	document_set_encryption                  :: proc(doc: u64, user_pw: cstring, owner_pw: cstring, algorithm: i32) -> i32 ---
	document_set_encryption_with_permissions :: proc(doc: u64, user_pw: cstring, owner_pw: cstring, algorithm: i32, permissions: i32 /* FOLIO_PERM_* */) -> i32 --- /* FOLIO_PERM_* */
	write_options_new                        :: proc() -> u64 ---
	write_options_free                       :: proc(opts: u64) ---
	write_options_set_use_xref_stream        :: proc(opts: u64, enabled: i32) -> i32 ---
	write_options_set_use_object_streams     :: proc(opts: u64, enabled: i32) -> i32 ---
	write_options_set_object_stream_capacity :: proc(opts: u64, capacity: i32) -> i32 ---
	write_options_set_orphan_sweep           :: proc(opts: u64, enabled: i32) -> i32 ---
	write_options_set_clean_content_streams  :: proc(opts: u64, enabled: i32) -> i32 ---
	write_options_set_deduplicate_objects    :: proc(opts: u64, enabled: i32) -> i32 ---
	write_options_set_recompress_streams     :: proc(opts: u64, enabled: i32) -> i32 ---

	/* Convenience: serialize document to a buffer handle (caller must
	* folio_buffer_free). */
	document_to_bytes           :: proc(doc: u64) -> u64 ---
	document_validate_pdfa      :: proc(doc: u64) -> i32 ---
	document_set_auto_bookmarks :: proc(doc: u64, enabled: i32) -> i32 ---
	document_set_form           :: proc(doc: u64, form: u64) -> i32 ---

	/* Callbacks (low-level, absolute positioning) */
	document_set_header :: proc(doc: u64, fn: page_decorator_fn, user_data: rawptr) -> i32 ---
	document_set_footer :: proc(doc: u64, fn: page_decorator_fn, user_data: rawptr) -> i32 ---

	/* Header/footer text (high-level, auto space reservation) */
	/* align: 0=left, 1=center, 2=right. Text may contain {page} and {pages}. */
	document_set_header_text :: proc(doc: u64, text: cstring, font: u64, size: f64, align: i32) -> i32 ---
	document_set_footer_text :: proc(doc: u64, text: cstring, font: u64, size: f64, align: i32) -> i32 ---

	/* Watermark */
	document_set_watermark        :: proc(doc: u64, text: cstring) -> i32 ---
	document_set_watermark_config :: proc(doc: u64, text: cstring, font_size: f64, color_r: f64, color_g: f64, color_b: f64, angle: f64, opacity: f64) -> i32 ---

	/* Outlines / Bookmarks */
	document_add_outline     :: proc(doc: u64, title: cstring, page_index: i32) -> u64 ---
	document_add_outline_xyz :: proc(doc: u64, title: cstring, page_index: i32, left: f64, top: f64, zoom: f64) -> u64 ---
	outline_add_child        :: proc(outline: u64, title: cstring, page_index: i32) -> u64 ---
	outline_add_child_xyz    :: proc(outline: u64, title: cstring, page_index: i32, left: f64, top: f64, zoom: f64) -> u64 ---

	/* Named Destinations */
	document_add_named_dest :: proc(doc: u64, name: cstring, page_index: i32, fit_type: cstring, top: f64, left: f64, zoom: f64) -> i32 ---

	/* Viewer Preferences */
	document_set_viewer_preferences :: proc(doc: u64, page_layout: cstring, page_mode: cstring, hide_toolbar: i32, hide_menubar: i32, hide_window_ui: i32, fit_window: i32, center_window: i32, display_doc_title: i32) -> i32 ---

	/* Page Labels */
	document_add_page_label :: proc(doc: u64, page_index: i32, style: cstring, prefix: cstring, start: i32) -> i32 ---

	/* Page management */
	document_remove_page :: proc(doc: u64, index: i32) -> i32 ---

	/* Absolute positioning */
	document_add_absolute :: proc(doc: u64, element: u64, x: f64, y: f64, width: f64) -> i32 ---

	/* File attachments (PDF/A-3b) */
	document_attach_file :: proc(doc: u64, data: rawptr, length: i32, file_name: cstring, mime_type: cstring, description: cstring, af_relationship: cstring) -> i32 ---

	/* Inline HTML */
	document_add_html              :: proc(doc: u64, html: cstring) -> i32 ---
	document_add_html_with_options :: proc(doc: u64, html: cstring, default_font_size: f64, page_width: f64, page_height: f64, base_path: cstring, fallback_font_path: cstring) -> i32 ---

	/* Page-specific margins (@page :first/:left/:right) */
	document_set_first_margins :: proc(doc: u64, top: f64, right: f64, bottom: f64, left: f64) -> i32 ---
	document_set_left_margins  :: proc(doc: u64, top: f64, right: f64, bottom: f64, left: f64) -> i32 ---
	document_set_right_margins :: proc(doc: u64, top: f64, right: f64, bottom: f64, left: f64) -> i32 ---

	/* ── Page ──────────────────────────────────────────────────────────── */
	page_add_text                 :: proc(page: u64, text: cstring, font: u64, size: f64, x: f64, y: f64) -> i32 ---
	page_add_text_embedded        :: proc(page: u64, text: cstring, font: u64, size: f64, x: f64, y: f64) -> i32 ---
	page_add_image                :: proc(page: u64, img: u64, x: f64, y: f64, w: f64, h: f64) -> i32 ---
	page_add_link                 :: proc(page: u64, x1: f64, y1: f64, x2: f64, y2: f64, uri: cstring) -> i32 ---
	page_add_internal_link        :: proc(page: u64, x1: f64, y1: f64, x2: f64, y2: f64, dest_name: cstring) -> i32 ---
	page_add_text_annotation      :: proc(page: u64, x1: f64, y1: f64, x2: f64, y2: f64, text: cstring, icon: cstring) -> i32 ---
	page_set_opacity              :: proc(page: u64, alpha: f64) -> i32 ---
	page_set_rotate               :: proc(page: u64, degrees: i32) -> i32 ---
	page_set_crop_box             :: proc(page: u64, x1: f64, y1: f64, x2: f64, y2: f64) -> i32 ---
	page_set_trim_box             :: proc(page: u64, x1: f64, y1: f64, x2: f64, y2: f64) -> i32 ---
	page_set_bleed_box            :: proc(page: u64, x1: f64, y1: f64, x2: f64, y2: f64) -> i32 ---
	page_set_art_box              :: proc(page: u64, x1: f64, y1: f64, x2: f64, y2: f64) -> i32 ---
	page_set_size                 :: proc(page: u64, width: f64, height: f64) -> i32 ---
	page_add_page_link            :: proc(page: u64, x1: f64, y1: f64, x2: f64, y2: f64, target_page: i32) -> i32 ---
	page_set_opacity_fill_stroke  :: proc(page: u64, fill_alpha: f64, stroke_alpha: f64) -> i32 ---
	page_add_highlight            :: proc(page: u64, x1: f64, y1: f64, x2: f64, y2: f64, r: f64, g: f64, b: f64, quad_points: ^f64, quad_count: i32) -> i32 ---
	page_add_underline_annotation :: proc(page: u64, x1: f64, y1: f64, x2: f64, y2: f64, r: f64, g: f64, b: f64, quad_points: ^f64, quad_count: i32) -> i32 ---
	page_add_squiggly             :: proc(page: u64, x1: f64, y1: f64, x2: f64, y2: f64, r: f64, g: f64, b: f64, quad_points: ^f64, quad_count: i32) -> i32 ---
	page_add_strikeout            :: proc(page: u64, x1: f64, y1: f64, x2: f64, y2: f64, r: f64, g: f64, b: f64, quad_points: ^f64, quad_count: i32) -> i32 ---

	/* ── Font ──────────────────────────────────────────────────────────── */
	font_standard               :: proc(name: cstring) -> u64 ---
	font_helvetica              :: proc() -> u64 ---
	font_helvetica_bold         :: proc() -> u64 ---
	font_helvetica_oblique      :: proc() -> u64 ---
	font_helvetica_bold_oblique :: proc() -> u64 ---
	font_times_roman            :: proc() -> u64 ---
	font_times_bold             :: proc() -> u64 ---
	font_times_italic           :: proc() -> u64 ---
	font_times_bold_italic      :: proc() -> u64 ---
	font_courier                :: proc() -> u64 ---
	font_courier_bold           :: proc() -> u64 ---
	font_courier_oblique        :: proc() -> u64 ---
	font_courier_bold_oblique   :: proc() -> u64 ---
	font_symbol                 :: proc() -> u64 ---
	font_zapf_dingbats          :: proc() -> u64 ---
	font_load_ttf               :: proc(path: cstring) -> u64 ---
	font_parse_ttf              :: proc(data: rawptr, length: i32) -> u64 ---
	font_parse_for_language     :: proc(data: rawptr, length: i32, lang: cstring) -> u64 ---
	font_free                   :: proc(font: u64) ---

	/* ── Paragraph ─────────────────────────────────────────────────────── */
	paragraph_new                 :: proc(text: cstring, font: u64, font_size: f64) -> u64 ---
	paragraph_new_embedded        :: proc(text: cstring, font: u64, font_size: f64) -> u64 ---
	paragraph_free                :: proc(para: u64) ---
	paragraph_set_align           :: proc(para: u64, align: i32) -> i32 ---
	paragraph_set_leading         :: proc(para: u64, leading: f64) -> i32 ---
	paragraph_set_space_before    :: proc(para: u64, pts: f64) -> i32 ---
	paragraph_set_space_after     :: proc(para: u64, pts: f64) -> i32 ---
	paragraph_set_background      :: proc(para: u64, r: f64, g: f64, b: f64) -> i32 ---
	paragraph_set_first_indent    :: proc(para: u64, pts: f64) -> i32 ---
	paragraph_set_direction       :: proc(para: u64, dir: i32 /* FOLIO_DIR_* */) -> i32 --- /* FOLIO_DIR_* */
	paragraph_set_orphans         :: proc(para: u64, n: i32) -> i32 ---
	paragraph_set_widows          :: proc(para: u64, n: i32) -> i32 ---
	paragraph_set_ellipsis        :: proc(para: u64, enabled: i32) -> i32 ---
	paragraph_set_word_break      :: proc(para: u64, mode: cstring) -> i32 ---
	paragraph_set_hyphens         :: proc(para: u64, mode: cstring) -> i32 ---
	paragraph_set_text_align_last :: proc(para: u64, align: i32) -> i32 ---
	paragraph_add_run             :: proc(para: u64, text: cstring, font: u64, font_size: f64, r: f64, g: f64, b: f64) -> i32 ---
	paragraph_measure_lines       :: proc(para: u64, max_width: f64) -> i32 ---
	paragraph_measure_height      :: proc(para: u64, max_width: f64) -> f64 ---
	paragraph_split_after_line    :: proc(para: u64, n: i32, max_width: f64, out_head: ^u64, out_tail: ^u64) -> i32 ---

	/* ── Heading ───────────────────────────────────────────────────────── */
	heading_new           :: proc(text: cstring, level: i32) -> u64 ---
	heading_new_with_font :: proc(text: cstring, level: i32, font: u64, font_size: f64) -> u64 ---
	heading_new_embedded  :: proc(text: cstring, level: i32, font: u64) -> u64 ---
	heading_free          :: proc(heading: u64) ---
	heading_set_align     :: proc(heading: u64, align: i32) -> i32 ---

	/* ── Table ─────────────────────────────────────────────────────────── */
	table_new                         :: proc() -> u64 ---
	table_free                        :: proc(table: u64) ---
	table_set_column_widths           :: proc(table: u64, widths: ^f64, count: i32) -> i32 ---
	table_set_border_collapse         :: proc(table: u64, enabled: i32) -> i32 ---
	table_set_cell_spacing            :: proc(table: u64, h: f64, v: f64) -> i32 ---
	table_set_auto_column_widths      :: proc(table: u64) -> i32 ---
	table_set_direction               :: proc(table: u64, dir: i32 /* FOLIO_DIR_* */) -> i32 --- /* FOLIO_DIR_* */
	table_set_min_width               :: proc(table: u64, pts: f64) -> i32 ---
	table_add_row                     :: proc(table: u64) -> u64 ---
	table_add_header_row              :: proc(table: u64) -> u64 ---
	table_add_footer_row              :: proc(table: u64) -> u64 ---
	row_free                          :: proc(row: u64) ---
	row_add_cell                      :: proc(row: u64, text: cstring, font: u64, font_size: f64) -> u64 ---
	row_add_cell_embedded             :: proc(row: u64, text: cstring, font: u64, font_size: f64) -> u64 ---
	row_add_cell_element              :: proc(row: u64, element: u64) -> u64 ---
	cell_free                         :: proc(cell: u64) ---
	cell_set_align                    :: proc(cell: u64, align: i32) -> i32 ---
	cell_set_padding                  :: proc(cell: u64, padding: f64) -> i32 ---
	cell_set_padding_sides            :: proc(cell: u64, top: f64, right: f64, bottom: f64, left: f64) -> i32 ---
	cell_set_valign                   :: proc(cell: u64, valign: i32) -> i32 ---
	cell_set_background               :: proc(cell: u64, r: f64, g: f64, b: f64) -> i32 ---
	cell_set_colspan                  :: proc(cell: u64, n: i32) -> i32 ---
	cell_set_rowspan                  :: proc(cell: u64, n: i32) -> i32 ---
	cell_set_border                   :: proc(cell: u64, width: f64, r: f64, g: f64, b: f64) -> i32 ---
	cell_set_borders                  :: proc(cell: u64, top_w: f64, top_r: f64, top_g: f64, top_b: f64, right_w: f64, right_r: f64, right_g: f64, right_b: f64, bottom_w: f64, bottom_r: f64, bottom_g: f64, bottom_b: f64, left_w: f64, left_r: f64, left_g: f64, left_b: f64) -> i32 ---
	cell_set_width_hint               :: proc(cell: u64, pts: f64) -> i32 ---
	cell_set_border_radius            :: proc(cell: u64, radius: f64) -> i32 ---
	cell_set_border_radius_per_corner :: proc(cell: u64, tl: f64, tr: f64, br: f64, bl: f64) -> i32 ---

	/* ── Image ─────────────────────────────────────────────────────────── */
	image_load_jpeg                   :: proc(path: cstring) -> u64 ---
	image_load_png                    :: proc(path: cstring) -> u64 ---
	image_load_tiff                   :: proc(path: cstring) -> u64 ---
	image_parse_jpeg                  :: proc(data: rawptr, length: i32) -> u64 ---
	image_parse_png                   :: proc(data: rawptr, length: i32) -> u64 ---
	image_width                       :: proc(img: u64) -> i32 ---
	image_height                      :: proc(img: u64) -> i32 ---
	image_free                        :: proc(img: u64) ---
	image_element_new                 :: proc(img: u64) -> u64 ---
	image_element_set_size            :: proc(elem: u64, w: f64, h: f64) -> i32 ---
	image_element_set_align           :: proc(elem: u64, align: i32) -> i32 ---
	image_element_set_alt_text        :: proc(elem: u64, text: cstring) -> i32 ---
	image_element_set_object_fit      :: proc(elem: u64, fit: cstring) -> i32 ---
	image_element_set_object_position :: proc(elem: u64, pos: cstring) -> i32 ---
	image_element_free                :: proc(elem: u64) ---

	/* ── Div (container) ───────────────────────────────────────────────── */
	div_new                          :: proc() -> u64 ---
	div_free                         :: proc(div: u64) ---
	div_add                          :: proc(div: u64, element: u64) -> i32 ---
	div_set_padding                  :: proc(div: u64, top: f64, right: f64, bottom: f64, left: f64) -> i32 ---
	div_set_background               :: proc(div: u64, r: f64, g: f64, b: f64) -> i32 ---
	div_set_border                   :: proc(div: u64, width: f64, r: f64, g: f64, b: f64) -> i32 ---
	div_set_width                    :: proc(div: u64, pts: f64) -> i32 ---
	div_set_min_height               :: proc(div: u64, pts: f64) -> i32 ---
	div_set_max_width                :: proc(div: u64, pts: f64) -> i32 ---
	div_set_min_width                :: proc(div: u64, pts: f64) -> i32 ---
	div_set_width_percent            :: proc(div: u64, pct: f64) -> i32 ---
	div_set_aspect_ratio             :: proc(div: u64, ratio: f64) -> i32 ---
	div_set_keep_together            :: proc(div: u64, enabled: i32) -> i32 ---
	div_set_border_radius_per_corner :: proc(div: u64, tl: f64, tr: f64, br: f64, bl: f64) -> i32 ---
	div_set_hcenter                  :: proc(div: u64, enabled: i32) -> i32 ---
	div_set_hright                   :: proc(div: u64, enabled: i32) -> i32 ---
	div_set_clear                    :: proc(div: u64, value: cstring) -> i32 ---
	div_set_outline                  :: proc(div: u64, width: f64, style: cstring, r: f64, g: f64, b: f64, offset: f64) -> i32 ---
	div_add_box_shadow               :: proc(div: u64, offset_x: f64, offset_y: f64, blur: f64, spread: f64, r: f64, g: f64, b: f64) -> i32 ---
	div_set_space_before             :: proc(div: u64, pts: f64) -> i32 ---
	div_set_space_after              :: proc(div: u64, pts: f64) -> i32 ---
	div_set_border_radius            :: proc(div: u64, radius: f64) -> i32 ---
	div_set_opacity                  :: proc(div: u64, opacity: f64) -> i32 ---
	div_set_overflow                 :: proc(div: u64, mode: cstring) -> i32 ---
	div_set_tag                      :: proc(div: u64, tag: cstring /* PDF/UA structure tag override */) -> i32 --- /* PDF/UA structure tag override */
	div_set_box_shadow               :: proc(div: u64, offset_x: f64, offset_y: f64, blur: f64, spread: f64, r: f64, g: f64, b: f64) -> i32 ---
	div_set_max_height               :: proc(div: u64, pts: f64) -> i32 ---

	/* ── List ──────────────────────────────────────────────────────────── */
	list_new             :: proc(font: u64, font_size: f64) -> u64 ---
	list_new_embedded    :: proc(font: u64, font_size: f64) -> u64 ---
	list_free            :: proc(list: u64) ---
	list_set_style       :: proc(list: u64, style: i32) -> i32 ---
	list_set_indent      :: proc(list: u64, indent: f64) -> i32 ---
	list_set_leading     :: proc(list: u64, leading: f64) -> i32 ---
	list_set_direction   :: proc(list: u64, dir: i32 /* FOLIO_DIR_* */) -> i32 --- /* FOLIO_DIR_* */
	list_add_item        :: proc(list: u64, text: cstring) -> i32 ---
	list_add_nested_item :: proc(list: u64, text: cstring) -> u64 ---

	/* ── Link (layout element) ────────────────────────────────────────── */
	link_new                           :: proc(text: cstring, uri: cstring, font: u64, font_size: f64) -> u64 ---
	link_new_embedded                  :: proc(text: cstring, uri: cstring, font: u64, font_size: f64) -> u64 ---
	link_new_internal                  :: proc(text: cstring, dest_name: cstring, font: u64, font_size: f64) -> u64 ---
	link_free                          :: proc(link: u64) ---
	link_set_color                     :: proc(link: u64, r: f64, g: f64, b: f64) -> i32 ---
	link_set_underline                 :: proc(link: u64) -> i32 ---
	link_set_align                     :: proc(link: u64, align: i32) -> i32 ---
	run_list_new                       :: proc() -> u64 ---
	run_list_free                      :: proc(rl: u64) ---
	run_list_add                       :: proc(rl: u64, text: cstring, font: u64, font_size: f64, r: f64, g: f64, b: f64) -> i32 ---
	run_list_add_embedded              :: proc(rl: u64, text: cstring, font: u64, font_size: f64, r: f64, g: f64, b: f64) -> i32 ---
	run_list_add_link                  :: proc(rl: u64, text: cstring, font: u64, font_size: f64, r: f64, g: f64, b: f64, uri: cstring, underline: i32) -> i32 ---
	run_list_last_set_underline        :: proc(rl: u64) -> i32 ---
	run_list_last_set_strikethrough    :: proc(rl: u64) -> i32 ---
	run_list_last_set_letter_spacing   :: proc(rl: u64, spacing: f64) -> i32 ---
	run_list_last_set_background_color :: proc(rl: u64, r: f64, g: f64, b: f64) -> i32 ---
	heading_set_runs                   :: proc(heading: u64, run_list: u64) -> i32 ---
	list_add_item_runs                 :: proc(list: u64, run_list: u64) -> i32 ---
	list_add_item_runs_with_sublist    :: proc(list: u64, run_list: u64) -> u64 ---

	/* ── Misc layout elements ──────────────────────────────────────────── */
	line_separator_new :: proc() -> u64 ---
	area_break_new     :: proc() -> u64 ---

	/* ── Barcode ──────────────────────────────────────────────────────── */
	barcode_qr                   :: proc(data: cstring) -> u64 ---
	barcode_qr_ecc               :: proc(data: cstring, level: i32) -> u64 ---
	barcode_code128              :: proc(data: cstring) -> u64 ---
	barcode_ean13                :: proc(data: cstring) -> u64 ---
	barcode_width                :: proc(bc: u64) -> i32 ---
	barcode_height               :: proc(bc: u64) -> i32 ---
	barcode_free                 :: proc(bc: u64) ---
	barcode_element_new          :: proc(bc: u64, width: f64) -> u64 ---
	barcode_element_set_height   :: proc(elem: u64, height: f64) -> i32 ---
	barcode_element_set_align    :: proc(elem: u64, align: i32) -> i32 ---
	barcode_element_set_alt_text :: proc(elem: u64, text: cstring) -> i32 ---
	barcode_element_free         :: proc(elem: u64) ---

	/* ── SVG ──────────────────────────────────────────────────────────── */
	svg_parse                :: proc(svg_xml: cstring) -> u64 ---
	svg_parse_bytes          :: proc(data: rawptr, length: i32) -> u64 ---
	svg_width                :: proc(svg: u64) -> f64 ---
	svg_height               :: proc(svg: u64) -> f64 ---
	svg_free                 :: proc(svg: u64) ---
	svg_element_new          :: proc(svg: u64) -> u64 ---
	svg_element_set_size     :: proc(elem: u64, w: f64, h: f64) -> i32 ---
	svg_element_set_align    :: proc(elem: u64, align: i32) -> i32 ---
	svg_element_set_alt_text :: proc(elem: u64, text: cstring) -> i32 ---
	svg_element_free         :: proc(elem: u64) ---

	/* ── Flex (container) ─────────────────────────────────────────────── */
	flex_new                 :: proc() -> u64 ---
	flex_free                :: proc(flex: u64) ---
	flex_add                 :: proc(flex: u64, element: u64) -> i32 ---
	flex_add_item            :: proc(flex: u64, item: u64) -> i32 ---
	flex_set_direction       :: proc(flex: u64, direction: i32) -> i32 ---
	flex_set_justify_content :: proc(flex: u64, justify: i32) -> i32 ---
	flex_set_align_items     :: proc(flex: u64, align: i32) -> i32 ---
	flex_set_wrap            :: proc(flex: u64, wrap: i32) -> i32 ---
	flex_set_gap             :: proc(flex: u64, gap: f64) -> i32 ---
	flex_set_padding         :: proc(flex: u64, padding: f64) -> i32 ---
	flex_set_background      :: proc(flex: u64, r: f64, g: f64, b: f64) -> i32 ---
	flex_set_space_before    :: proc(flex: u64, pts: f64) -> i32 ---
	flex_set_space_after     :: proc(flex: u64, pts: f64) -> i32 ---
	flex_set_row_gap         :: proc(flex: u64, gap: f64) -> i32 ---
	flex_set_column_gap      :: proc(flex: u64, gap: f64) -> i32 ---
	flex_set_align_content   :: proc(flex: u64, align: i32) -> i32 ---
	flex_set_borders         :: proc(flex: u64, top_w: f64, top_r: f64, top_g: f64, top_b: f64, right_w: f64, right_r: f64, right_g: f64, right_b: f64, bottom_w: f64, bottom_r: f64, bottom_g: f64, bottom_b: f64, left_w: f64, left_r: f64, left_g: f64, left_b: f64) -> i32 ---
	flex_set_padding_all     :: proc(flex: u64, top: f64, right: f64, bottom: f64, left: f64) -> i32 ---
	flex_set_border          :: proc(flex: u64, width: f64, r: f64, g: f64, b: f64) -> i32 ---
	flex_item_new            :: proc(element: u64) -> u64 ---
	flex_item_free           :: proc(item: u64) ---
	flex_item_set_grow       :: proc(item: u64, grow: f64) -> i32 ---
	flex_item_set_shrink     :: proc(item: u64, shrink: f64) -> i32 ---
	flex_item_set_basis      :: proc(item: u64, basis: f64) -> i32 ---
	flex_item_set_align_self :: proc(item: u64, align: i32) -> i32 ---
	flex_item_set_margins    :: proc(item: u64, top: f64, right: f64, bottom: f64, left: f64) -> i32 ---

	/* ── HTML to PDF ───────────────────────────────────────────────────── */
	html_to_pdf           :: proc(html: cstring, output_path: cstring) -> i32 ---
	html_to_buffer        :: proc(html: cstring, page_width: f64, page_height: f64) -> u64 ---
	html_convert          :: proc(html: cstring, page_width: f64, page_height: f64) -> u64 ---
	html_parse_css_length :: proc(s: cstring, font_size: f64, relative_to: f64) -> f64 ---

	/* ── Reader (PDF parsing) ──────────────────────────────────────────── */
	reader_open         :: proc(path: cstring) -> u64 ---
	reader_parse        :: proc(data: rawptr, length: i32) -> u64 ---
	reader_free         :: proc(reader: u64) ---
	reader_page_count   :: proc(reader: u64) -> i32 ---
	reader_version      :: proc(reader: u64) -> u64 ---
	reader_info_title   :: proc(reader: u64) -> u64 ---
	reader_info_author  :: proc(reader: u64) -> u64 ---
	reader_extract_text :: proc(reader: u64, page_index: i32) -> u64 ---
	reader_page_width   :: proc(reader: u64, page_index: i32) -> f64 ---
	reader_page_height  :: proc(reader: u64, page_index: i32) -> f64 ---

	/* Structured content extraction (returns JSON buffer handles) */
	reader_structure_tree      :: proc(reader: u64 /* JSON buffer, 0 if not tagged */) -> u64 --- /* JSON buffer, 0 if not tagged */
	reader_text_spans          :: proc(reader: u64, page_index: i32) -> u64 ---
	reader_images              :: proc(reader: u64, page_index: i32) -> u64 ---
	reader_paths               :: proc(reader: u64, page_index: i32) -> u64 ---
	signer_new_pem             :: proc(key_pem: rawptr, key_len: i32, cert_pem: rawptr, cert_len: i32) -> u64 ---
	signer_new_pkcs12          :: proc(data: rawptr, length: i32, password: cstring) -> u64 ---
	signer_free                :: proc(signer: u64) ---
	tsa_client_new             :: proc(url: cstring) -> u64 ---
	tsa_client_free            :: proc(tsa: u64) ---
	ocsp_client_new            :: proc() -> u64 ---
	ocsp_client_free           :: proc(ocsp: u64) ---
	sign_opts_new              :: proc(signer: u64, level: i32 /* FOLIO_PADES_* */) -> u64 --- /* FOLIO_PADES_* */
	sign_opts_set_name         :: proc(opts: u64, name: cstring) -> i32 ---
	sign_opts_set_reason       :: proc(opts: u64, reason: cstring) -> i32 ---
	sign_opts_set_location     :: proc(opts: u64, location: cstring) -> i32 ---
	sign_opts_set_contact_info :: proc(opts: u64, info: cstring) -> i32 ---
	sign_opts_set_tsa          :: proc(opts: u64, tsa: u64) -> i32 ---
	sign_opts_set_ocsp         :: proc(opts: u64, ocsp: u64) -> i32 ---
	sign_opts_free             :: proc(opts: u64) ---
	sign_pdf                   :: proc(pdf_data: rawptr, pdf_len: i32, opts: u64 /* returns buffer handle */) -> u64 --- /* returns buffer handle */

	/* ── Merge (combine PDFs) ──────────────────────────────────────────── */
	reader_merge             :: proc(readers: ^u64, count: i32) -> u64 ---
	merge_files              :: proc(paths: ^cstring, count: i32) -> u64 ---
	merge_set_info           :: proc(merged: u64, title: cstring, author: cstring) -> i32 ---
	merge_add_blank_page     :: proc(merged: u64, width: f64, height: f64) -> i32 ---
	merge_add_page_with_text :: proc(merged: u64, width: f64, height: f64, text: cstring, font: u64, font_size: f64, x: f64, y: f64) -> i32 ---
	merge_save               :: proc(merged: u64, path: cstring) -> i32 ---
	merge_write_to_buffer    :: proc(merged: u64) -> u64 ---
	merge_flatten_forms      :: proc(merged: u64) -> i32 ---
	merge_page_count         :: proc(merged: u64) -> i32 ---
	merge_remove_page        :: proc(merged: u64, index: i32) -> i32 ---
	merge_rotate_page        :: proc(merged: u64, index: i32, degrees: i32) -> i32 ---
	merge_reorder_pages      :: proc(merged: u64, order: ^i32, count: i32) -> i32 ---
	merge_crop_page          :: proc(merged: u64, index: i32, x1: f64, y1: f64, x2: f64, y2: f64) -> i32 ---
	merge_free               :: proc(merged: u64) ---

	/* ── Forms ─────────────────────────────────────────────────────────── */
	form_new                      :: proc() -> u64 ---
	form_free                     :: proc(form: u64) ---
	form_add_text_field           :: proc(form: u64, name: cstring, x1: f64, y1: f64, x2: f64, y2: f64, page_index: i32) -> i32 ---
	form_add_checkbox             :: proc(form: u64, name: cstring, x1: f64, y1: f64, x2: f64, y2: f64, page_index: i32, checked: i32) -> i32 ---
	form_add_dropdown             :: proc(form: u64, name: cstring, x1: f64, y1: f64, x2: f64, y2: f64, page_index: i32, options: ^cstring, opt_count: i32) -> i32 ---
	form_add_signature            :: proc(form: u64, name: cstring, x1: f64, y1: f64, x2: f64, y2: f64, page_index: i32) -> i32 ---
	form_add_multiline_text_field :: proc(form: u64, name: cstring, x1: f64, y1: f64, x2: f64, y2: f64, page_index: i32) -> i32 ---
	form_add_password_field       :: proc(form: u64, name: cstring, x1: f64, y1: f64, x2: f64, y2: f64, page_index: i32) -> i32 ---
	form_add_listbox              :: proc(form: u64, name: cstring, x1: f64, y1: f64, x2: f64, y2: f64, page_index: i32, options: ^cstring, opt_count: i32) -> i32 ---
	form_add_radio_group          :: proc(form: u64, name: cstring, values: ^cstring, rects: ^f64, page_indices: ^i32, count: i32) -> i32 ---

	/* Form field builder — create field, configure, then add to form */
	form_create_text_field          :: proc(name: cstring, x1: f64, y1: f64, x2: f64, y2: f64, page_index: i32) -> u64 ---
	form_create_checkbox            :: proc(name: cstring, x1: f64, y1: f64, x2: f64, y2: f64, page_index: i32, checked: i32) -> u64 ---
	form_add_field                  :: proc(form: u64, field: u64) -> i32 ---
	form_field_free                 :: proc(field: u64) ---
	form_field_set_value            :: proc(field: u64, value: cstring) -> i32 ---
	form_field_set_read_only        :: proc(field: u64) -> i32 ---
	form_field_set_required         :: proc(field: u64) -> i32 ---
	form_field_set_background_color :: proc(field: u64, r: f64, g: f64, b: f64) -> i32 ---
	form_field_set_border_color     :: proc(field: u64, r: f64, g: f64, b: f64) -> i32 ---

	/* Form filling (modify existing PDF forms) */
	form_filler_new           :: proc(reader: u64) -> u64 ---
	form_filler_free          :: proc(filler: u64) ---
	form_filler_field_names   :: proc(filler: u64 /* returns buffer handle (newline-separated) */) -> u64 --- /* returns buffer handle (newline-separated) */
	form_filler_get_value     :: proc(filler: u64, field_name: cstring /* returns buffer handle */) -> u64 --- /* returns buffer handle */
	form_filler_set_value     :: proc(filler: u64, field_name: cstring, value: cstring) -> i32 ---
	form_filler_set_checkbox  :: proc(filler: u64, field_name: cstring, checked: i32) -> i32 ---
	grid_new                  :: proc() -> u64 ---
	grid_free                 :: proc(grid: u64) ---
	grid_add_child            :: proc(grid: u64, element: u64) -> i32 ---
	grid_set_template_columns :: proc(grid: u64, types: ^i32, values: ^f64, count: i32) -> i32 ---
	grid_set_template_rows    :: proc(grid: u64, types: ^i32, values: ^f64, count: i32) -> i32 ---
	grid_set_border           :: proc(grid: u64, width: f64, r: f64, g: f64, b: f64) -> i32 ---
	grid_set_borders          :: proc(grid: u64, top_w: f64, top_r: f64, top_g: f64, top_b: f64, right_w: f64, right_r: f64, right_g: f64, right_b: f64, bottom_w: f64, bottom_r: f64, bottom_g: f64, bottom_b: f64, left_w: f64, left_r: f64, left_g: f64, left_b: f64) -> i32 ---

	/* template_areas: rows is an array of space-separated area names; cols is the
	* column count per row. Example: rows={"header header","nav main"} cols={2,2}.
	*/
	grid_set_template_areas  :: proc(grid: u64, rows: ^cstring, cols: ^i32, row_count: i32) -> i32 ---
	grid_set_auto_rows       :: proc(grid: u64, types: ^i32, values: ^f64, count: i32) -> i32 ---
	grid_set_gap             :: proc(grid: u64, row_gap: f64, col_gap: f64) -> i32 ---
	grid_set_placement       :: proc(grid: u64, child_index: i32, col_start: i32, col_end: i32, row_start: i32, row_end: i32) -> i32 ---
	grid_set_padding         :: proc(grid: u64, padding: f64) -> i32 ---
	grid_set_background      :: proc(grid: u64, r: f64, g: f64, b: f64) -> i32 ---
	grid_set_justify_items   :: proc(grid: u64, align: i32) -> i32 ---
	grid_set_align_items     :: proc(grid: u64, align: i32) -> i32 ---
	grid_set_justify_content :: proc(grid: u64, justify: i32) -> i32 ---
	grid_set_align_content   :: proc(grid: u64, align: i32) -> i32 ---
	grid_set_space_before    :: proc(grid: u64, pts: f64) -> i32 ---
	grid_set_space_after     :: proc(grid: u64, pts: f64) -> i32 ---

	/* ── Columns (multi-column layout) ────────────────────────────────── */
	columns_new          :: proc(cols: i32) -> u64 ---
	columns_free         :: proc(columns: u64) ---
	columns_set_gap      :: proc(columns: u64, gap: f64) -> i32 ---
	columns_set_widths   :: proc(columns: u64, widths: ^f64, count: i32) -> i32 ---
	columns_set_balanced :: proc(columns: u64, enabled: i32) -> i32 ---
	columns_add          :: proc(columns: u64, col_index: i32, element: u64) -> i32 ---

	/* ── Float (text wrapping) ────────────────────────────────────────── */
	float_new        :: proc(side: i32, element: u64 /* FOLIO_FLOAT_LEFT/RIGHT */) -> u64 --- /* FOLIO_FLOAT_LEFT/RIGHT */
	float_free       :: proc(flt: u64) ---
	float_set_margin :: proc(flt: u64, margin: f64) -> i32 ---

	/* ── TabbedLine (tab-stop text) ───────────────────────────────────── */
	tabbed_line_new          :: proc(font: u64, font_size: f64, positions: ^f64, aligns: ^i32, leaders: ^i32, count: i32) -> u64 ---
	tabbed_line_new_embedded :: proc(font: u64, font_size: f64, positions: ^f64, aligns: ^i32, leaders: ^i32, count: i32) -> u64 ---
	tabbed_line_free         :: proc(tl: u64) ---
	tabbed_line_set_segments :: proc(tl: u64, segments: ^cstring, count: i32) -> i32 ---
	tabbed_line_set_color    :: proc(tl: u64, r: f64, g: f64, b: f64) -> i32 ---
	tabbed_line_set_leading  :: proc(tl: u64, leading: f64) -> i32 ---

	/* ── Drawing primitives ────────────────────────────────────────────── */
	page_add_line        :: proc(page: u64, x1: f64, y1: f64, x2: f64, y2: f64, width: f64, r: f64, g: f64, b: f64) -> i32 ---
	page_add_rect        :: proc(page: u64, x: f64, y: f64, w: f64, h: f64, stroke_width: f64, r: f64, g: f64, b: f64) -> i32 ---
	page_add_rect_filled :: proc(page: u64, x: f64, y: f64, w: f64, h: f64, r: f64, g: f64, b: f64) -> i32 ---

	/* ── Page import (template workflows) ─────────────────────────────── */
	extract_page_import :: proc(reader: u64, page_index: i32) -> u64 ---
	page_import_free    :: proc(imp: u64) ---
	page_import_width   :: proc(imp: u64) -> f64 ---
	page_import_height  :: proc(imp: u64) -> f64 ---
	page_import_apply   :: proc(page: u64, imp: u64) -> i32 ---

	/* ── Redaction ────────────────────────────────────────────────────── */
	redact_opts_new                :: proc() -> u64 ---
	redact_opts_free               :: proc(opts: u64) ---
	redact_opts_set_fill_color     :: proc(opts: u64, r: f64, g: f64, b: f64) -> i32 ---
	redact_opts_set_overlay        :: proc(opts: u64, text: cstring, font_size: f64, r: f64, g: f64, b: f64) -> i32 ---
	redact_opts_set_strip_metadata :: proc(opts: u64, strip: i32) -> i32 ---
	redact_text                    :: proc(reader: u64, targets: ^cstring, count: i32, opts: u64) -> u64 ---
	redact_pattern                 :: proc(reader: u64, pattern: cstring, opts: u64) -> u64 ---
	redact_regions                 :: proc(reader: u64, pages: ^i32, x1s: ^f64, y1s: ^f64, x2s: ^f64, y2s: ^f64, count: i32, opts: u64) -> u64 ---
}

