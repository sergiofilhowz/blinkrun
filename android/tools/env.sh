# Read by the other scripts: where the system, the SDK, the JDK and the NDK are.
H=${BLINKRUN_ANDROID_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/blinkrun/android}
SDK=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}
J=${JAVA_HOME:+$JAVA_HOME/bin}; [ -x "$J/javac" ] || J=$(dirname "$(readlink -f "$(command -v javac || ls -d "$HOME"/.local/share/jdk/*/bin/javac /usr/lib/jvm/*/bin/javac 2> /dev/null | tail -1)" 2> /dev/null)" 2> /dev/null)
BT=$(ls -d "$SDK"/build-tools/3[6-9]* 2> /dev/null | tail -1); CC=$(ls "$SDK"/ndk/*/toolchains/llvm/prebuilt/linux-x86_64/bin/x86_64-linux-android35-clang 2> /dev/null | tail -1)
