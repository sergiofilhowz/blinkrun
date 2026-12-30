package kova;

import android.os.Binder;
import android.os.IBinder;
import android.os.IInterface;
import java.lang.reflect.Array;
import java.lang.reflect.InvocationHandler;
import java.lang.reflect.Method;
import java.lang.reflect.Proxy;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Map;
import java.util.Set;

/** A service of the system, in this process: the calls that matter have an answer, all others get an empty one. */
final class Fake implements InvocationHandler {
    interface Answer { Object to(Object[] a) throws Throwable; }

    final Class<?> type; final Map<String, Answer> answers = new HashMap<>(); final Binder binder = new Binder(); final Object proxy;
    static final boolean TRACE = System.getenv("KOVA_TRACE") != null;
    private static final Set<String> told = new HashSet<>();

    Fake(Class<?> type) {
        this.type = type;
        proxy = Proxy.newProxyInstance(Fake.class.getClassLoader(), new Class<?>[] {type}, this);
        String descriptor;
        try { java.lang.reflect.Field f = type.getField("DESCRIPTOR"); descriptor = (String) f.get(null); }
        catch (ReflectiveOperationException e) {
            try { java.lang.reflect.Field f = Class.forName(type.getName() + "$Stub").getDeclaredField("DESCRIPTOR"); f.setAccessible(true); descriptor = (String) f.get(null); }
            catch (ReflectiveOperationException e2) { descriptor = type.getName(); }
        }
        binder.attachInterface((IInterface) proxy, descriptor);
    }

    Fake on(String name, Answer a) { answers.put(name, a); return this; }

    @Override public Object invoke(Object self, Method m, Object[] a) throws Throwable {
        String n = m.getName();
        if (n.equals("asBinder") && m.getParameterCount() == 0) return binder;
        if (m.getDeclaringClass() == Object.class) {
            switch (n) { case "hashCode": return System.identityHashCode(self); case "equals": return self == a[0]; default: return "Fake " + type.getName(); }
        }
        Answer answer = answers.get(n);
        if (answer != null) return answer.to(a);
        if (TRACE && told.add(type.getSimpleName() + "." + n)) System.err.println("kova: " + type.getSimpleName() + "." + n + " -> " + m.getReturnType().getSimpleName());
        // Whoever asks for the answer in an object of its own gets "nothing", at once: some wait for it with the main thread, five seconds.
        if (a != null) for (Object x : a) {
            if (x instanceof com.android.internal.os.IResultReceiver) ((com.android.internal.os.IResultReceiver) x).send(0, null);
            else if (x instanceof com.android.internal.infra.AndroidFuture) ((java.util.concurrent.CompletableFuture) x).complete(null);
        }
        return empty(m.getReturnType());
    }

    static Object empty(Class<?> t) throws Throwable {
        if (t == void.class) return null;
        if (t == boolean.class) return false;
        if (t == int.class) return 0;
        if (t == long.class) return 0L;
        if (t == float.class) return 0f;
        if (t == double.class) return 0d;
        if (t == byte.class) return (byte) 0;
        if (t == char.class) return (char) 0;
        if (t == short.class) return (short) 0;
        if (t.isArray()) return Array.newInstance(t.getComponentType(), 0);
        if (t == java.util.List.class) return new ArrayList<Object>();
        if (t == java.util.Map.class) return new HashMap<Object, Object>();
        if (t == android.content.pm.ParceledListSlice.class) return new android.content.pm.ParceledListSlice(new ArrayList<Object>());
        if (t == IBinder.class) return null;
        if (t.isInterface() && IInterface.class.isAssignableFrom(t)) return new Fake(t).proxy;
        return null;
    }
}
