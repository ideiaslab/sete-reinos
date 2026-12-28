package com.ideiaslab.setereinos;

public class NativeBridge {
    static {
        try {
            System.loadLibrary("setereinos");
        } catch (Throwable t) {
            // biblioteca ausente: o jogo usa o fallback em JavaScript
        }
    }

    public static native double nativeTerrainHeight(double x, double z);
    public static native int nativePing();

    public static boolean available() {
        try {
            return nativePing() == 42;
        } catch (Throwable t) {
            return false;
        }
    }
}
