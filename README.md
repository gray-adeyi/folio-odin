# folio-odin

An odin binding to [`libfolio`](https://github.com/carlos7ags/folio) PDF library: layout engine, HTML to PDF, forms, signatures, barcodes, and PDF/A.
generated using [odin-c-bindgen](https://github.com/karl-zylinski/odin-c-bindgen)

## Generating PDFs from html

```odin
package main

import f "folio"

main :: proc() {
  html := "<h1 style="color:blue;">Hellope!</h1>"
	out := cstring("result.pdf")
	f.html_to_pdf(html, out)
}
```

## Try example

```cmd
odin run examples/html_to_pdf/main.odin -file
```
```
