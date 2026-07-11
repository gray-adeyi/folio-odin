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
