// Written by tools/embed.mjs: the library in TypeScript.
#include <stddef.h>
#include <stdint.h>
#include <string.h>

static const uint8_t f0[] = {
#embed "client/api.ts"
};
static const uint8_t f1[] = {
#embed "client/browser.ts"
};
static const uint8_t f2[] = {
#embed "client/codeframe.ts"
};
static const uint8_t f3[] = {
#embed "client/colors.ts"
};
static const uint8_t f4[] = {
#embed "client/context.ts"
};
static const uint8_t f5[] = {
#embed "client/devices.ts"
};
static const uint8_t f6[] = {
#embed "client/emitter.ts"
};
static const uint8_t f7[] = {
#embed "client/errors.ts"
};
static const uint8_t f8[] = {
#embed "client/fetch.ts"
};
static const uint8_t f9[] = {
#embed "client/handles.ts"
};
static const uint8_t f10[] = {
#embed "client/har.ts"
};
static const uint8_t f11[] = {
#embed "client/locator.ts"
};
static const uint8_t f12[] = {
#embed "client/locators.ts"
};
static const uint8_t f13[] = {
#embed "client/network.ts"
};
static const uint8_t f14[] = {
#embed "client/page.ts"
};
static const uint8_t f15[] = {
#embed "client/stack.ts"
};
static const uint8_t f16[] = {
#embed "client/strings.ts"
};
static const uint8_t f17[] = {
#embed "client/valid.ts"
};
static const uint8_t f18[] = {
#embed "empty.ts"
};
static const uint8_t f19[] = {
#embed "expect/asymmetric.ts"
};
static const uint8_t f20[] = {
#embed "expect/diff.ts"
};
static const uint8_t f21[] = {
#embed "expect/equals.ts"
};
static const uint8_t f22[] = {
#embed "expect/format.ts"
};
static const uint8_t f23[] = {
#embed "expect/index.ts"
};
static const uint8_t f24[] = {
#embed "expect/jest.ts"
};
static const uint8_t f25[] = {
#embed "expect/snapshot.ts"
};
static const uint8_t f26[] = {
#embed "expect/utils.ts"
};
static const uint8_t f27[] = {
#embed "expect/web.ts"
};
static const uint8_t f28[] = {
#embed "index.ts"
};
static const uint8_t f29[] = {
#embed "main.ts"
};
static const uint8_t f30[] = {
#embed "node/assert.ts"
};
static const uint8_t f31[] = {
#embed "node/assert_strict.ts"
};
static const uint8_t f32[] = {
#embed "node/async_hooks.ts"
};
static const uint8_t f33[] = {
#embed "node/blob.ts"
};
static const uint8_t f34[] = {
#embed "node/buffer.ts"
};
static const uint8_t f35[] = {
#embed "node/child_process.ts"
};
static const uint8_t f36[] = {
#embed "node/console.ts"
};
static const uint8_t f37[] = {
#embed "node/constants.ts"
};
static const uint8_t f38[] = {
#embed "node/crypto.ts"
};
static const uint8_t f39[] = {
#embed "node/diagnostics_channel.ts"
};
static const uint8_t f40[] = {
#embed "node/dns.ts"
};
static const uint8_t f41[] = {
#embed "node/dns_promises.ts"
};
static const uint8_t f42[] = {
#embed "node/equal.ts"
};
static const uint8_t f43[] = {
#embed "node/errors.ts"
};
static const uint8_t f44[] = {
#embed "node/event_target.ts"
};
static const uint8_t f45[] = {
#embed "node/events.ts"
};
static const uint8_t f46[] = {
#embed "node/fetch.ts"
};
static const uint8_t f47[] = {
#embed "node/fs.ts"
};
static const uint8_t f48[] = {
#embed "node/fs_promises.ts"
};
static const uint8_t f49[] = {
#embed "node/fs_streams.ts"
};
static const uint8_t f50[] = {
#embed "node/globals.ts"
};
static const uint8_t f51[] = {
#embed "node/http.ts"
};
static const uint8_t f52[] = {
#embed "node/https.ts"
};
static const uint8_t f53[] = {
#embed "node/inspect.ts"
};
static const uint8_t f54[] = {
#embed "node/loader.ts"
};
static const uint8_t f55[] = {
#embed "node/missing.ts"
};
static const uint8_t f56[] = {
#embed "node/module.ts"
};
static const uint8_t f57[] = {
#embed "node/net.ts"
};
static const uint8_t f58[] = {
#embed "node/os.ts"
};
static const uint8_t f59[] = {
#embed "node/path.ts"
};
static const uint8_t f60[] = {
#embed "node/perf_hooks.ts"
};
static const uint8_t f61[] = {
#embed "node/process.ts"
};
static const uint8_t f62[] = {
#embed "node/punycode.ts"
};
static const uint8_t f63[] = {
#embed "node/querystring.ts"
};
static const uint8_t f64[] = {
#embed "node/readline.ts"
};
static const uint8_t f65[] = {
#embed "node/stream.ts"
};
static const uint8_t f66[] = {
#embed "node/stream_promises.ts"
};
static const uint8_t f67[] = {
#embed "node/stream_web.ts"
};
static const uint8_t f68[] = {
#embed "node/string_decoder.ts"
};
static const uint8_t f69[] = {
#embed "node/timers.ts"
};
static const uint8_t f70[] = {
#embed "node/timers_promises.ts"
};
static const uint8_t f71[] = {
#embed "node/tls.ts"
};
static const uint8_t f72[] = {
#embed "node/tty.ts"
};
static const uint8_t f73[] = {
#embed "node/url.ts"
};
static const uint8_t f74[] = {
#embed "node/util.ts"
};
static const uint8_t f75[] = {
#embed "node/util_types.ts"
};
static const uint8_t f76[] = {
#embed "node/v8.ts"
};
static const uint8_t f77[] = {
#embed "node/vm.ts"
};
static const uint8_t f78[] = {
#embed "node/webcrypto.ts"
};
static const uint8_t f79[] = {
#embed "node/websocket.ts"
};
static const uint8_t f80[] = {
#embed "node/worker_threads.ts"
};
static const uint8_t f81[] = {
#embed "node/zlib.ts"
};
static const uint8_t f82[] = {
#embed "runner/advice.ts"
};
static const uint8_t f83[] = {
#embed "runner/args.ts"
};
static const uint8_t f84[] = {
#embed "runner/collect.ts"
};
static const uint8_t f85[] = {
#embed "runner/dispatcher.ts"
};
static const uint8_t f86[] = {
#embed "runner/glob.ts"
};
static const uint8_t f87[] = {
#embed "runner/order.ts"
};
static const uint8_t f88[] = {
#embed "runner/rebase.ts"
};
static const uint8_t f89[] = {
#embed "runner/reporters/all.ts"
};
static const uint8_t f90[] = {
#embed "runner/reporters/base.ts"
};
static const uint8_t f91[] = {
#embed "runner/reporters/files.ts"
};
static const uint8_t f92[] = {
#embed "runner/reporters/html.ts"
};
static const uint8_t f93[] = {
#embed "runner/reporters/terminal.ts"
};
static const uint8_t f94[] = {
#embed "runner/run.ts"
};
static const uint8_t f95[] = {
#embed "runner/webserver.ts"
};
static const uint8_t f96[] = {
#embed "test/builtin.ts"
};
static const uint8_t f97[] = {
#embed "test/config.ts"
};
static const uint8_t f98[] = {
#embed "test/fixtures.ts"
};
static const uint8_t f99[] = {
#embed "test/globals.ts"
};
static const uint8_t f100[] = {
#embed "test/info.ts"
};
static const uint8_t f101[] = {
#embed "test/kova.ts"
};
static const uint8_t f102[] = {
#embed "test/kova_build.ts"
};
static const uint8_t f103[] = {
#embed "test/kova_files.ts"
};
static const uint8_t f104[] = {
#embed "test/kova_library.ts"
};
static const uint8_t f105[] = {
#embed "test/kova_mark.ts"
};
static const uint8_t f106[] = {
#embed "test/load.ts"
};
static const uint8_t f107[] = {
#embed "test/suite.ts"
};
static const uint8_t f108[] = {
#embed "test/timeouts.ts"
};
static const uint8_t f109[] = {
#embed "test/type.ts"
};
static const uint8_t f110[] = {
#embed "test/util.ts"
};
static const uint8_t f111[] = {
#embed "test/worker.ts"
};
static const uint8_t f112[] = {
#embed "trace/network.ts"
};
static const uint8_t f113[] = {
#embed "trace/protocol.ts"
};
static const uint8_t f114[] = {
#embed "trace/recording.ts"
};
static const uint8_t f115[] = {
#embed "trace/test.ts"
};
static const uint8_t f116[] = {
#embed "trace/tracing.ts"
};
static const uint8_t f117[] = {
#embed "trace/zip.ts"
};
static const uint8_t f118[] = {
#embed "../../blinkrun/src/api.kova"
};
static const uint8_t f119[] = {
#embed "../../blinkrun/src/clock.kova"
};
static const uint8_t f120[] = {
#embed "../../blinkrun/src/context.kova"
};
static const uint8_t f121[] = {
#embed "../../blinkrun/src/expect.kova"
};
static const uint8_t f122[] = {
#embed "../../blinkrun/src/failure.kova"
};
static const uint8_t f123[] = {
#embed "../../blinkrun/src/files.kova"
};
static const uint8_t f124[] = {
#embed "../../blinkrun/src/like.kova"
};
static const uint8_t f125[] = {
#embed "../../blinkrun/src/line.kova"
};
static const uint8_t f126[] = {
#embed "../../blinkrun/src/locator.kova"
};
static const uint8_t f127[] = {
#embed "../../blinkrun/src/network.kova"
};
static const uint8_t f128[] = {
#embed "../../blinkrun/src/options.kova"
};
static const uint8_t f129[] = {
#embed "../../blinkrun/src/page.kova"
};
static const uint8_t f130[] = {
#embed "../../blinkrun/src/program.kova"
};
static const uint8_t f131[] = {
#embed "../../blinkrun/src/protocol.kova"
};
static const uint8_t f132[] = {
#embed "../../blinkrun/src/socket.kova"
};
static const uint8_t f133[] = {
#embed "../../blinkrun/src/test.kova"
};

static const struct {
  const char *path;
  const uint8_t *text;
  size_t length;
} files[] = {
    {"client/api.ts", f0, sizeof f0},
    {"client/browser.ts", f1, sizeof f1},
    {"client/codeframe.ts", f2, sizeof f2},
    {"client/colors.ts", f3, sizeof f3},
    {"client/context.ts", f4, sizeof f4},
    {"client/devices.ts", f5, sizeof f5},
    {"client/emitter.ts", f6, sizeof f6},
    {"client/errors.ts", f7, sizeof f7},
    {"client/fetch.ts", f8, sizeof f8},
    {"client/handles.ts", f9, sizeof f9},
    {"client/har.ts", f10, sizeof f10},
    {"client/locator.ts", f11, sizeof f11},
    {"client/locators.ts", f12, sizeof f12},
    {"client/network.ts", f13, sizeof f13},
    {"client/page.ts", f14, sizeof f14},
    {"client/stack.ts", f15, sizeof f15},
    {"client/strings.ts", f16, sizeof f16},
    {"client/valid.ts", f17, sizeof f17},
    {"empty.ts", f18, sizeof f18},
    {"expect/asymmetric.ts", f19, sizeof f19},
    {"expect/diff.ts", f20, sizeof f20},
    {"expect/equals.ts", f21, sizeof f21},
    {"expect/format.ts", f22, sizeof f22},
    {"expect/index.ts", f23, sizeof f23},
    {"expect/jest.ts", f24, sizeof f24},
    {"expect/snapshot.ts", f25, sizeof f25},
    {"expect/utils.ts", f26, sizeof f26},
    {"expect/web.ts", f27, sizeof f27},
    {"index.ts", f28, sizeof f28},
    {"main.ts", f29, sizeof f29},
    {"node/assert.ts", f30, sizeof f30},
    {"node/assert_strict.ts", f31, sizeof f31},
    {"node/async_hooks.ts", f32, sizeof f32},
    {"node/blob.ts", f33, sizeof f33},
    {"node/buffer.ts", f34, sizeof f34},
    {"node/child_process.ts", f35, sizeof f35},
    {"node/console.ts", f36, sizeof f36},
    {"node/constants.ts", f37, sizeof f37},
    {"node/crypto.ts", f38, sizeof f38},
    {"node/diagnostics_channel.ts", f39, sizeof f39},
    {"node/dns.ts", f40, sizeof f40},
    {"node/dns_promises.ts", f41, sizeof f41},
    {"node/equal.ts", f42, sizeof f42},
    {"node/errors.ts", f43, sizeof f43},
    {"node/event_target.ts", f44, sizeof f44},
    {"node/events.ts", f45, sizeof f45},
    {"node/fetch.ts", f46, sizeof f46},
    {"node/fs.ts", f47, sizeof f47},
    {"node/fs_promises.ts", f48, sizeof f48},
    {"node/fs_streams.ts", f49, sizeof f49},
    {"node/globals.ts", f50, sizeof f50},
    {"node/http.ts", f51, sizeof f51},
    {"node/https.ts", f52, sizeof f52},
    {"node/inspect.ts", f53, sizeof f53},
    {"node/loader.ts", f54, sizeof f54},
    {"node/missing.ts", f55, sizeof f55},
    {"node/module.ts", f56, sizeof f56},
    {"node/net.ts", f57, sizeof f57},
    {"node/os.ts", f58, sizeof f58},
    {"node/path.ts", f59, sizeof f59},
    {"node/perf_hooks.ts", f60, sizeof f60},
    {"node/process.ts", f61, sizeof f61},
    {"node/punycode.ts", f62, sizeof f62},
    {"node/querystring.ts", f63, sizeof f63},
    {"node/readline.ts", f64, sizeof f64},
    {"node/stream.ts", f65, sizeof f65},
    {"node/stream_promises.ts", f66, sizeof f66},
    {"node/stream_web.ts", f67, sizeof f67},
    {"node/string_decoder.ts", f68, sizeof f68},
    {"node/timers.ts", f69, sizeof f69},
    {"node/timers_promises.ts", f70, sizeof f70},
    {"node/tls.ts", f71, sizeof f71},
    {"node/tty.ts", f72, sizeof f72},
    {"node/url.ts", f73, sizeof f73},
    {"node/util.ts", f74, sizeof f74},
    {"node/util_types.ts", f75, sizeof f75},
    {"node/v8.ts", f76, sizeof f76},
    {"node/vm.ts", f77, sizeof f77},
    {"node/webcrypto.ts", f78, sizeof f78},
    {"node/websocket.ts", f79, sizeof f79},
    {"node/worker_threads.ts", f80, sizeof f80},
    {"node/zlib.ts", f81, sizeof f81},
    {"runner/advice.ts", f82, sizeof f82},
    {"runner/args.ts", f83, sizeof f83},
    {"runner/collect.ts", f84, sizeof f84},
    {"runner/dispatcher.ts", f85, sizeof f85},
    {"runner/glob.ts", f86, sizeof f86},
    {"runner/order.ts", f87, sizeof f87},
    {"runner/rebase.ts", f88, sizeof f88},
    {"runner/reporters/all.ts", f89, sizeof f89},
    {"runner/reporters/base.ts", f90, sizeof f90},
    {"runner/reporters/files.ts", f91, sizeof f91},
    {"runner/reporters/html.ts", f92, sizeof f92},
    {"runner/reporters/terminal.ts", f93, sizeof f93},
    {"runner/run.ts", f94, sizeof f94},
    {"runner/webserver.ts", f95, sizeof f95},
    {"test/builtin.ts", f96, sizeof f96},
    {"test/config.ts", f97, sizeof f97},
    {"test/fixtures.ts", f98, sizeof f98},
    {"test/globals.ts", f99, sizeof f99},
    {"test/info.ts", f100, sizeof f100},
    {"test/kova.ts", f101, sizeof f101},
    {"test/kova_build.ts", f102, sizeof f102},
    {"test/kova_files.ts", f103, sizeof f103},
    {"test/kova_library.ts", f104, sizeof f104},
    {"test/kova_mark.ts", f105, sizeof f105},
    {"test/load.ts", f106, sizeof f106},
    {"test/suite.ts", f107, sizeof f107},
    {"test/timeouts.ts", f108, sizeof f108},
    {"test/type.ts", f109, sizeof f109},
    {"test/util.ts", f110, sizeof f110},
    {"test/worker.ts", f111, sizeof f111},
    {"trace/network.ts", f112, sizeof f112},
    {"trace/protocol.ts", f113, sizeof f113},
    {"trace/recording.ts", f114, sizeof f114},
    {"trace/test.ts", f115, sizeof f115},
    {"trace/tracing.ts", f116, sizeof f116},
    {"trace/zip.ts", f117, sizeof f117},
    {"../../blinkrun/src/api.kova", f118, sizeof f118},
    {"../../blinkrun/src/clock.kova", f119, sizeof f119},
    {"../../blinkrun/src/context.kova", f120, sizeof f120},
    {"../../blinkrun/src/expect.kova", f121, sizeof f121},
    {"../../blinkrun/src/failure.kova", f122, sizeof f122},
    {"../../blinkrun/src/files.kova", f123, sizeof f123},
    {"../../blinkrun/src/like.kova", f124, sizeof f124},
    {"../../blinkrun/src/line.kova", f125, sizeof f125},
    {"../../blinkrun/src/locator.kova", f126, sizeof f126},
    {"../../blinkrun/src/network.kova", f127, sizeof f127},
    {"../../blinkrun/src/options.kova", f128, sizeof f128},
    {"../../blinkrun/src/page.kova", f129, sizeof f129},
    {"../../blinkrun/src/program.kova", f130, sizeof f130},
    {"../../blinkrun/src/protocol.kova", f131, sizeof f131},
    {"../../blinkrun/src/socket.kova", f132, sizeof f132},
    {"../../blinkrun/src/test.kova", f133, sizeof f133},
};

const uint8_t *kv_library_find(const char *path, size_t *length) {
  for (size_t i = 0; i < sizeof files / sizeof *files; i++)
    if (!strcmp(files[i].path, path)) {
      *length = files[i].length;
      return files[i].text;
    }
  return NULL;
}
