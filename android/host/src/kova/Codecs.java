package kova;

/** Of sound and pictures that move: a device without codecs, and not one where the question ends the process. Android's own are programs beside the app's (media.swcodec, mediaserver). */
final class Codecs {
    private static boolean told; private static void tell(String what) { if (!told) System.err.println("kova: " + what + ": there are no codecs here, nothing plays or records video or packed sound"); told = true; }

    static final class All { static int findCodecByName(Object self, String name) { return -2; } }
    static final class One {
        static void native_setup(Object self, String name, boolean type, boolean encoder, int pid, int uid) { tell("MediaCodec " + name); throw new IllegalArgumentException("Failed to initialize " + name + ", error 0xfffffffe (NAME_NOT_FOUND)"); }
    }
}
