package main

import f "../../folio"

HTML :: #load("index.html", cstring)

main :: proc() {
	out := cstring("result.pdf")
	f.html_to_pdf(HTML, out)
}
