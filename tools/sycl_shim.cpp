// Minimal symbol shim for Blender builds whose Cycles oneAPI kernel imports
// sycl::_V1::detail::defaultAsyncHandler from a newer libsycl than the one
// installed. Build:
//   g++ -shared -fPIC -o tools/sycl_shim.so tools/sycl_shim.cpp
// Run:
//   LD_PRELOAD=$PWD/tools/sycl_shim.so blender -b -P tools/render_dock.py
// Only needed on affected machines; harmless otherwise.
namespace sycl { namespace _V1 { namespace detail { class exception_list; } } }
extern "C" void
_ZN4sycl3_V16detail19defaultAsyncHandlerENS0_14exception_listE(void*) {}
