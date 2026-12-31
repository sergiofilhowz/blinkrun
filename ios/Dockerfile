# What ios/tools builds with: the open Swift compiler for Linux, and Python. Swift's own image has a debugger, an editor's server,
# a formatter, a documentation compiler and the libraries of bare chips besides, and is more than three times this.
FROM swift:6.4.2-noble AS whole
RUN mkdir -p /take/usr/bin /take/usr/lib /take/usr/share && cd /usr \
 && cp -a bin/swift bin/swiftc bin/swift-driver bin/swift-frontend bin/swift-autolink-extract bin/swift-package bin/swift-build bin/swift-build-tool \
      bin/swift-plugin-server bin/swift-demangle bin/clang bin/clang++ bin/clang-21 bin/lld bin/ld.lld bin/llvm-ar /take/usr/bin/ \
 && cp -a lib/swift lib/clang /take/usr/lib/ && cp -a share/pm share/swift /take/usr/share/ \
 && rm -rf /take/usr/lib/swift/embedded /take/usr/lib/swift/FrameworkABIBaseline \
 && find /take/usr/lib/clang -name 'libclang_rt*' ! -name '*builtins*' -delete \
 && find /take/usr/bin -type f -size +1M -exec strip --strip-all {} + && find /take/usr/lib/swift/host -name '*.so' -exec strip --strip-unneeded {} + \
 && ln -s llvm-ar /take/usr/bin/ar \
 && printf '#!/bin/sh\nexec ld.lld "$@"\n' > /take/usr/bin/ld && chmod 755 /take/usr/bin/ld && cp /take/usr/bin/ld /take/usr/bin/ld.gold

FROM ubuntu:24.04
RUN apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
      python3 git ca-certificates tzdata libc6-dev libstdc++-13-dev libgcc-13-dev zlib1g-dev libcurl4t64 libxml2 libsqlite3-0 libncurses6 libedit2 \
 && rm -rf /var/lib/apt/lists/*
COPY --from=whole /take/ /
